"""Checks the lesson content. Exit code 1 on any problem.

Usage: python tool/check_content.py [--no-audio] [--words words.txt] [--clips clips.json]

--clips writes the list a text-to-speech tool needs: [{"id", "text"}, ...]
"""
import argparse, json, pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
CONTENT = ROOT / "assets" / "content"
AUDIO = ROOT / "assets" / "audio"
HANGUL = re.compile(r"[\uac00-\ud7a3\u3131-\u318e]")
# õ/û are the classic wrong-codepage forms of ő/ű; anything else odd is a typo.
BAD_HU = re.compile(r"[õûÕÛ]")
errors = []


def err(where, msg):
    errors.append(f"{where}: {msg}")


def final(ch):
    """True when a Hangul syllable ends in a consonant."""
    return (ord(ch) - 0xAC00) % 28 != 0


def spoken(unit):
    """Every item that needs a clip, as {"id", "text"}."""
    out = []
    def add(i, t): out.append({"id": i, "text": t})
    for g in unit.get("groups", []):
        for l in g["letters"]:
            add(l["id"], l["say"])
    for w in unit.get("reading", {}).get("words", []):
        add(w["id"], w["ko"])
    for w in unit.get("vocab", []):
        add(w["id"], w["ko"])
    for g in unit.get("grammar", []):
        for e in g["examples"]:
            add(e["id"], e["ko"])
    for l in unit.get("dialog", {}).get("lines", []):
        add(l["id"], l["ko"])
    return out


def walk(node, path=""):
    if isinstance(node, dict):
        for k, v in node.items():
            yield from walk(v, f"{path}.{k}")
    elif isinstance(node, list):
        for i, v in enumerate(node):
            yield from walk(v, f"{path}[{i}]")
    elif isinstance(node, str):
        yield path, node


def ids(node):
    if isinstance(node, dict):
        if "id" in node:
            yield node["id"]
        for v in node.values():
            yield from ids(v)
    elif isinstance(node, list):
        for v in node:
            yield from ids(v)


def check_particles(where, text):
    """Catches 학생예요 / 가수이에요 / 저은 style slips in fixed forms."""
    for m in re.finditer(r"([\uac00-\ud7a3])(이에요|예요)", text):
        before, form = m.groups()
        if before in "이아":  # the form itself, or 아니에요
            continue
        if form == "이에요" and not final(before):
            err(where, f"'{text}': vowel before 이에요")
        if form == "예요" and final(before):
            err(where, f"'{text}': consonant before 예요")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--no-audio", action="store_true")
    ap.add_argument("--words", help="UTF-8 copy of the NIKL learner word list")
    ap.add_argument("--clips", help="write the texts to record to this file")
    a = ap.parse_args()

    index = json.loads((CONTENT / "index.json").read_text(encoding="utf-8"))
    listed = {u["file"] for lv in index["levels"] for u in lv["units"] if "file" in u}
    present = {p.name for p in CONTENT.glob("*.json")} - {"index.json"}
    if listed != present:
        err("index.json", f"files differ from folder: {sorted(listed ^ present)}")

    grade = {}
    if a.words:
        for line in pathlib.Path(a.words).read_text(encoding="utf-8").splitlines():
            c = line.split("\t")
            if len(c) >= 5:
                w = re.sub(r"\d+$", "", c[1].strip())
                grade[w] = min(grade.get(w, "Z"), c[4].strip() or "Z")

    seen, clips = set(), []
    for name in sorted(present):
        u = json.loads((CONTENT / name).read_text(encoding="utf-8"))
        for i in ids(u):
            if i in seen:
                err(name, f"duplicate id {i}")
            seen.add(i)
        for path, s in walk(u):
            if s != s.strip() and not path.endswith((".before", ".after")):
                err(name + path, "leading or trailing space")
            if "  " in s:
                err(name + path, "double space")
            if BAD_HU.search(s):
                err(name + path, f"wrong Hungarian letter in '{s}'")
            if not s and not path.endswith((".before", ".after")):
                err(name + path, "empty text")
            if "noteHu" not in path and "bodyHu" not in path:
                check_particles(name + path, s)
        mine = spoken(u)
        clips += mine
        have = {c["id"] for c in mine}
        for w in u.get("vocab", []):
            if not HANGUL.search(w["ko"]) or HANGUL.search(w["hu"]):
                err(name, f"{w['id']}: ko/hu look swapped")
            if grade and not w.get("extra"):
                key = w.get("listWord", w["ko"])
                if grade.get(key) != "A":
                    err(name, f"{w['id']}: {key} is not an A-grade word ({grade.get(key)}); set extra")
        for x in u["exercises"]:
            w = f"{name} {x['id']}"
            if x["type"] in ("listen", "cloze"):
                if x["options"].count(x["answer"]) != 1:
                    err(w, "answer must be in options exactly once")
                if len(set(x["options"])) != len(x["options"]):
                    err(w, "repeated option")
            elif x["type"] == "order":
                if len(x["tokens"]) < 3:
                    err(w, "order needs at least 3 tokens")
            else:
                err(w, f"unknown type {x['type']}")
            if x["type"] == "listen" or "audio" in x:
                if x.get("audio") not in have:
                    err(w, f"audio {x.get('audio')} not in this unit")
            text = {c["id"]: c["text"] for c in mine}.get(x.get("audio"))
            if x["type"] == "listen" and text != x["promptKo"]:
                err(w, "promptKo differs from the clip text")
            if x["type"] == "order" and text and " ".join(x["tokens"]) != text:
                err(w, "tokens differ from the clip text")
            if x["type"] == "cloze":
                check_particles(w, x["before"] + x["answer"] + x["after"])

    if a.clips:
        pathlib.Path(a.clips).write_text(
            json.dumps(clips, ensure_ascii=False, indent=1), encoding="utf-8")

    if not a.no_audio:
        want, got = {c["id"] for c in clips}, {p.stem for p in AUDIO.glob("*.mp3")}
        if want - got:
            err("audio", f"missing clips: {sorted(want - got)}")
        if got - want:
            err("audio", f"unused clips: {sorted(got - want)}")

    for e in errors:
        print("ERROR", e)
    print(f"{len(present)} units, {len(clips)} clips, {len(errors)} problems")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
