"""Generates assets/audio from the lesson texts.

Usage: python tool/make_audio.py --synth "PYTHON SYNTH.PY" --voice pulip-baram [--only ID ...]

--synth is a text-to-speech command that accepts
  --voice V --speed S --in clips.json --out DIR
and writes <id>.mp3 for each {"id", "text"}. Existing clips are kept unless named
in --only or --all is given.
"""
import argparse, json, pathlib, shlex, shutil, subprocess, sys, tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
AUDIO = ROOT / "assets" / "audio"


def prepare(text):
    """Text and speed for the voice. Without end punctuation the model clips a lone
    word to under a tenth of a second, and beginners need syllables slower still."""
    bare = text.rstrip(".?!")
    if bare == text:
        text += "."
    return text, 0.7 if len(bare) == 1 else 0.85 if " " not in bare else 0.95


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--synth", required=True)
    ap.add_argument("--voice", required=True)
    ap.add_argument("--all", action="store_true", help="regenerate every clip")
    ap.add_argument("--only", nargs="*", default=[])
    a = ap.parse_args()

    with tempfile.TemporaryDirectory() as tmp:
        tmp = pathlib.Path(tmp)
        listing = tmp / "clips.json"
        subprocess.run([sys.executable, ROOT / "tool/check_content.py", "--no-audio", "--clips", listing], check=True)
        groups = {}
        for c in json.loads(listing.read_text(encoding="utf-8")):
            if a.all or c["id"] in a.only or not (AUDIO / f"{c['id']}.mp3").exists():
                text, speed = prepare(c["text"])
                groups.setdefault(speed, []).append({"id": c["id"], "text": text})
        jobs = []
        for speed, clips in groups.items():
            src, out = tmp / f"in-{speed}.json", tmp / f"out-{speed}"
            src.write_text(json.dumps(clips, ensure_ascii=False), encoding="utf-8")
            cmd = shlex.split(a.synth) + ["--voice", a.voice, "--speed", str(speed), "--in", str(src), "--out", str(out)]
            jobs.append((out, subprocess.Popen(cmd, stdout=subprocess.DEVNULL)))
        if any([p.wait() for _, p in jobs]):
            sys.exit("speech generation failed; no clip was changed")
        AUDIO.mkdir(exist_ok=True)
        n = 0
        for out, _ in jobs:
            for f in out.glob("*.mp3"):
                shutil.copyfile(f, AUDIO / f.name)
                n += 1
        print(f"{n} clips written")


if __name__ == "__main__":
    main()
