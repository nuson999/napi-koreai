# Napi Koreai

헝가리어 사용자를 위한 한국어 학습 안드로이드 앱입니다. 광고와 로그인이 없고 인터넷 없이 쓸 수 있습니다.

*Napi Koreai („napi koreai”) egy ingyenes, reklámmentes, offline koreai nyelvtanuló alkalmazás magyaroknak.*

- 짧은 레슨(어휘, 문법, 대화, 연습)을 마치면 단어가 복습 카드가 됩니다.
- 복습 시점은 [FSRS](https://github.com/open-spaced-repetition/free-spaced-repetition-scheduler)가 정합니다.
- 문법은 헝가리어와 비교해 설명합니다.
- 학습 기록은 휴대폰에만 저장되며, 백업 파일로 옮길 수 있습니다.

지금은 한글 단원과 1A 전체(10단원, 단어 300개)가 들어 있습니다. 헝가리어 문장은 AI가 쓰고 검수했으며, 원어민 검수는 아직 받지 않았습니다.

## 설치

[Releases](../../releases)에서 `napi-koreai-*.apk`를 받아 설치합니다. 안드로이드가 이 출처의 앱 설치를 허용할지 물어봅니다.

## 개발

Flutter 버전은 [build.yml](.github/workflows/build.yml)의 `FLUTTER_VERSION`과 맞춥니다.

```
flutter pub get
python tool/check_content.py
flutter analyze
flutter test
```

`main`에 올리면 GitHub Actions가 검사하고 서명된 APK를 만듭니다. `pubspec.yaml`의 버전과 같은 태그(예: `v0.1.0`)를 올리면 Releases에도 게시됩니다.

## 출처와 라이선스

- 코드: MIT. `assets/content`와 `assets/audio`의 레슨 콘텐츠는 권리를 유보합니다. 자세한 내용은 [LICENSE](LICENSE)에 있습니다.
- 어휘 선정: 국립국어원 「한국어 학습용 어휘 목록」(2003), 공공누리 제1유형, <https://www.korean.go.kr>.
- 음성: [PulipTTS](https://github.com/heavyrain39/PulipTTS)(Apache-2.0)로 만든 합성 음성입니다. 실존 인물의 목소리가 아닙니다.
- 세종학당재단의 공식 자료가 아니며, 교재의 본문이나 단원 구성을 가져오지 않았습니다.
