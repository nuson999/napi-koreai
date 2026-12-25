# Napi Koreai

Offline Android app that teaches Korean to Hungarian speakers. Flutter; the web target exists only for
previewing screens during development.

## Map

| Path | What |
|---|---|
| `assets/content/` | Lessons as JSON; `index.json` lists units, those without `file` show as "Hamarosan" |
| `assets/audio/` | One generated clip per item id, `<id>.mp3` |
| `lib/strings.dart` | Every interface text (Hungarian) |
| `lib/srs/study.dart` | Deck, daily limits, FSRS, lesson progress |
| `lib/data/store.dart` | Local database and backup format |
| `tool/make_audio.py` | Generates the missing clips with a local text-to-speech tool |
| `tool/check_content.py` | Content rules; run it after every content change |

## Rules

- **Copyright:** follow only the level of Sejong Korean 1A–4B. Never copy or paraphrase its texts, unit
  list or word lists. Pick words from the NIKL learner list, grade A for level 1A; mark any other word
  with `"extra": true`.
- **Ids are permanent.** Learners' progress is stored by item id. Never rename or reuse one.
- **The application id and signing key never change**, or installed apps can't update.
- Hungarian text needs a second, independent review before release. Until a native speaker has read it,
  the notice in the settings stays.
- Hungarian address is informal (tegezés). Korean is 해요체; 합니다체 is only mentioned.
- Respelling Korean in Hungarian letters is allowed in the Hangul unit only.
- No accounts, no server, no analytics, no ads. The app has no internet permission; keep it so.
- The display helper `glue()` inserts invisible characters. Never compare or store its result.
- Release APKs are built by GitHub Actions only.

## Audio

- Every spoken text has one clip, made by `tool/make_audio.py`; the owner's text-to-speech setup is
  outside the repo. The voice is synthetic and its model licence is in `assets/licenses/`.
- Never use a voice cloned from, or of unclear relation to, a real person.
- Speech recognition can't judge single syllables. A Korean speaker has to listen to those.

## Checks

`python tool/check_content.py`, `flutter analyze`, `flutter test`, `dart format lib test`.
