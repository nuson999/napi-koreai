/// Every Hungarian text the app itself shows. Lesson texts live in assets/content.
/// The app has one interface language, so plain constants are enough.
abstract final class S {
  static const appName = 'Napi Koreai';

  // Tabs
  static const tabToday = 'Ma';
  static const tabLessons = 'Leckék';
  static const tabSettings = 'Beállítások';

  // Today
  static const reviewTitle = 'Ismétlés';
  static const startReview = 'Ismétlés indítása';
  static String cardsWaiting(int n) => '$n kártya vár rád';
  static String cardsSplit(int due, int fresh) => '$due ismétlés, $fresh új';
  static const nothingDue = 'Mára kész vagy';
  static const nothingDueBody =
      'A következő kártyák akkor jönnek, amikor már majdnem elfelejtenéd őket.';
  static const noCards = 'Még nincsenek kártyáid';
  static const noCardsBody =
      'Fejezz be egy leckét, és a szavai kártyaként kerülnek az ismétlésbe.';
  static const thisWeek = 'Ezen a héten';
  static String studyDays(int n) =>
      n == 0 ? 'Ezen a héten még nem tanultál' : '$n napon tanultál';
  static const weekdays = ['H', 'K', 'Sze', 'Cs', 'P', 'Szo', 'V'];
  static const nextLesson = 'Következő lecke';
  static const openLesson = 'Lecke megnyitása';
  static const continueLesson = 'Lecke folytatása';
  static const allDone =
      'Minden elérhető leckét befejeztél. Az új leckék frissítéssel érkeznek.';

  // Lessons
  static const comingSoon = 'Hamarosan';
  static const done = 'Kész';
  static const inProgress = 'Folyamatban';
  static const start = 'Kezdés';
  static const next = 'Tovább';
  static const back = 'Vissza';
  static const knowHangul = 'Már ismerem a hangult';
  static const words = 'Szavak';
  static const wordsHint = 'Koppints egy szóra, és hallgasd meg.';
  static const grammar = 'Nyelvtan';
  static const compare = 'Magyar szemmel';
  static const examples = 'Példák';
  static const dialog = 'Párbeszéd';
  static const playAll = 'Párbeszéd lejátszása';
  static const stop = 'Leállítás';
  static const showTranslation = 'Fordítás';
  static const notes = 'Megjegyzések';
  static const practice = 'Gyakorlás';
  static const listenPrompt = 'Mit jelent, amit hallasz?';
  static const listenPromptKo = 'Melyiket hallod?';
  static const clozePrompt = 'Egészítsd ki!';
  static const orderPrompt = 'Rakd sorrendbe!';
  static const check = 'Ellenőrzés';
  static const correct = 'Helyes!';
  static const notQuite = 'Nem egészen.';
  static String rightAnswer(String a) => 'A helyes válasz: $a';
  static const lessonDone = 'Lecke kész!';
  static String cardsAdded(int n) =>
      '$n új kártya került az ismétlésbe. Naponta csak néhány jelenik meg belőlük.';
  static const alreadyAdded = 'A lecke kártyái már szerepelnek az ismétlésben.';
  static const finish = 'Befejezés';
  static const play = 'Meghallgatás';

  // Review
  static const showAnswer = 'Válasz mutatása';
  static const again = 'Nem tudtam';
  static const good = 'Tudtam';
  static const hard = 'Nehéz';
  static const good4 = 'Jó';
  static const easy = 'Könnyű';
  static const sayKorean = 'Hogy mondjuk koreaiul?';
  static const whatMeans = 'Mit jelent?';
  static const whatSound = 'Hogyan ejtjük?';
  static const typeKorean = 'Írd be koreaiul';
  static String youTyped(String t) => 'Ezt írtad: $t';
  static const sessionDone = 'Szép munka!';
  static String sessionCount(int n) => '$n választ adtál.';
  static const newCard = 'Új';
  static const close = 'Bezárás';

  // Settings
  static const setReview = 'Ismétlés';
  static const newPerDay = 'Új kártyák naponta';
  static const retention = 'Felidézési cél';
  static const retentionBody =
      'A kártyák ekkora részére szeretnél emlékezni. Magasabb értéknél gyakrabban ismételsz.';
  static const fourButtons = 'Négy válaszgomb';
  static const fourButtonsBody = 'Nem tudtam, Nehéz, Jó, Könnyű';
  static const typing = 'Válasz begépelése';
  static const typingBody =
      'Azoknál a kártyáknál, amelyek magyarról koreaira kérdeznek. Koreai billentyűzet kell hozzá.';
  static const autoplay = 'Hang automatikus lejátszása';
  static const setReminder = 'Emlékeztető';
  static const reminder = 'Napi emlékeztető';
  static const reminderTime = 'Időpont';
  static const reminderDenied =
      'Az értesítések le vannak tiltva. A telefon beállításaiban engedélyezheted őket.';
  static const reminderText = 'Pár perc koreai mára?';
  static const reminderBody = 'Nézd meg, mely kártyák várnak rád.';
  static const setData = 'Adatok';
  static const export = 'Biztonsági mentés készítése';
  static const exportBody = 'A haladásod csak ezen a telefonon van meg.';
  static const import = 'Mentés visszatöltése';
  static const importAsk =
      'Visszatöltöd a mentést? A telefonon lévő haladásod elvész, és a mentés kerül a helyére.';
  static const importOk = 'A mentés visszatöltve.';
  static const importBad =
      'Ez a fájl nem a Napi Koreai mentése, vagy megsérült. A haladásod nem változott.';
  static const exportFailed = 'Nem sikerült elkészíteni a mentést.';
  static const restore = 'Visszatöltés';
  static const cancel = 'Mégse';
  static const setAbout = 'Az alkalmazásról';
  static const aiNotice =
      'A leckék koreai és magyar szövegét mesterséges intelligencia írta és ellenőrizte, magyar anyanyelvi lektor még nem látta. A koreai szöveget gépi hang olvassa fel. Ha valami furcsa, jelezd a zászló ikonnal!';
  static const sources = 'Források';
  static const sourcesBody =
      'A szavak kiválasztásának alapja: 국립국어원 (Koreai Nyelv Nemzeti Intézete), „한국어 학습용 어휘 목록”, 2003, KOGL 1. típus (forrásmegjelöléssel szabadon felhasználható), korean.go.kr. A hangot a PulipTTS szintetikus hangmodell készítette (Apache-2.0). A leckék szövege saját, nem hivatalos tananyag, és nem kapcsolódik a King Sejong Institute-hoz.';
  static const licences = 'Nyílt forráskódú licencek';
  static String version(String v) => 'Verzió: $v';

  // Report
  static const report = 'Hiba jelzése';
  static const reportHint = 'Mi a gond? (nem kötelező)';
  static const reportShare = 'Küldés';
  static String reportBody(
    String id,
    String text,
    String note,
    String version,
  ) =>
      'Napi Koreai – hibajelzés\nAzonosító: $id\nSzöveg: $text\nMegjegyzés: ${note.isEmpty ? '–' : note}\nVerzió: $version';

  static const loadFailed = 'Az alkalmazás nem tudta betölteni az adatait.';
  static const retry = 'Újra';

  /// "10 perc", "3 nap", "2 hónap"
  static String interval(Duration d) {
    if (d.inMinutes < 60) return '${d.inMinutes < 1 ? 1 : d.inMinutes} perc';
    if (d.inHours < 24) return '${d.inHours} óra';
    if (d.inDays < 31) return '${d.inDays} nap';
    if (d.inDays < 365) return '${(d.inDays / 30.4).round()} hónap';
    return '${(d.inDays / 365).toStringAsFixed(1).replaceAll('.', ',').replaceAll(',0', '')} év';
  }
}
