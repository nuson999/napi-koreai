import 'package:material_ui/material_ui.dart';
import 'package:fsrs/fsrs.dart' show Rating;

import '../data/content.dart';
import '../scope.dart';
import '../srs/study_card.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Spaces and punctuation don't count when a typed answer is compared.
bool sameKorean(String typed, String answer) {
  String bare(String s) => s.replaceAll(RegExp(r'[\s.,!?~]'), '');
  return bare(typed) == bare(answer);
}

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key});

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  StudyCard? _card;
  bool _shown = false, _saving = false;
  int _answers = 0;
  final _typed = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  void _load() {
    final scope = Scope.read(context);
    _card = scope.study.nextCard();
    _shown = false;
    _typed.clear();
    final c = _card;
    // Letters are asked by sight, so the sound would give the answer away.
    if (c != null &&
        c.direction == Direction.recognise &&
        !c.item.isLetter &&
        scope.study.settings.autoplay) {
      scope.audio.play(c.item.id);
    }
  }

  void _show() {
    final scope = Scope.read(context);
    setState(() => _shown = true);
    final c = _card!;
    if (scope.study.settings.autoplay &&
        (c.direction == Direction.recall || c.item.isLetter)) {
      scope.audio.play(c.item.id);
    }
  }

  Future<void> _answer(Rating r) async {
    if (_saving) return;
    _saving = true;
    try {
      await Scope.read(context).study.answer(_card!, r);
    } finally {
      _saving = false;
    }
    if (!mounted) return;
    setState(() {
      _answers++;
      _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final study = Scope.of(context).study;
    final text = Theme.of(context).textTheme;
    final c = _card;
    if (c == null) {
      return Scaffold(
        appBar: AppBar(),
        body: PageBody(
          children: [
            const SizedBox(height: 60),
            Text(S.sessionDone, style: text.headlineSmall),
            const SizedBox(height: 12),
            Text(
              '${S.sessionCount(_answers)} ${S.nothingDueBody}',
              style: text.bodyLarge,
            ),
          ],
        ),
        bottomNavigationBar: BottomBar(
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(S.close),
            ),
          ),
        ),
      );
    }
    final n = study.counts;
    final recall = c.direction == Direction.recall;
    final typing = recall && study.settings.typing;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          S.cardsSplit(n.due, n.fresh),
          style: text.bodyMedium?.copyWith(color: C.muted),
        ),
        actions: [
          ReportButton(id: c.id, text: '${c.item.ko} – ${c.item.hu}'),
          const SizedBox(width: 8),
        ],
      ),
      body: PageBody(
        key: ValueKey('${c.id}-$_answers'),
        children: [
          SizedBox(height: typing ? 8 : 48),
          Text(
            recall
                ? S.sayKorean
                : c.item.isLetter
                ? S.whatSound
                : S.whatMeans,
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(color: C.muted),
          ),
          const SizedBox(height: 16),
          recall ? _hungarian(c.item, large: true) : _korean(c.item),
          if (typing && !_shown) ...[
            const SizedBox(height: 28),
            TextField(
              controller: _typed,
              autofocus: true,
              autocorrect: false,
              enableSuggestions: false,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 24),
              decoration: const InputDecoration(
                hintText: S.typeKorean,
                border: OutlineInputBorder(),
              ),
              onSubmitted: (_) => _show(),
            ),
          ],
          if (_shown) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Divider(),
            ),
            recall ? _korean(c.item) : _hungarian(c.item),
            if (typing && _typed.text.trim().isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                S.youTyped(_typed.text.trim()),
                textAlign: TextAlign.center,
                style: text.titleMedium?.copyWith(
                  color: sameKorean(_typed.text, c.item.ko) ? C.jade : C.brick,
                ),
              ),
            ],
            if (c.item.note != null) ...[
              const SizedBox(height: 14),
              Text(
                glue(c.item.note!),
                textAlign: TextAlign.center,
                style: text.bodyMedium?.copyWith(color: C.muted),
              ),
            ],
          ],
        ],
      ),
      bottomNavigationBar: BottomBar(
        child: _shown
            ? _Ratings(card: c, onRate: _answer)
            : SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _show,
                  child: const Text(S.showAnswer),
                ),
              ),
      ),
    );
  }

  Widget _korean(Item i) => Column(
    children: [
      Ko(
        i.ko,
        size: i.isLetter ? 88 : 44,
        weight: FontWeight.w700,
        align: TextAlign.center,
      ),
      if (!i.isLetter || _shown) PlayButton(i.id),
    ],
  );

  Widget _hungarian(Item i, {bool large = false}) => Text(
    i.hu,
    textAlign: TextAlign.center,
    style: TextStyle(
      fontSize: large ? 28 : 24,
      fontWeight: FontWeight.w600,
      height: 1.3,
    ),
  );
}

class _Ratings extends StatelessWidget {
  const _Ratings({required this.card, required this.onRate});
  final StudyCard card;
  final ValueChanged<Rating> onRate;

  @override
  Widget build(BuildContext context) {
    final study = Scope.of(context).study;
    final when = study.intervals(card);
    final four = study.settings.fourButtons;

    Widget button(Rating r, String label) {
      final again = r == Rating.again;
      final main = r == Rating.good;
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 60),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              backgroundColor: again
                  ? C.brickSoft
                  : main
                  ? C.jade
                  : C.jadeSoft,
              foregroundColor: again
                  ? C.brick
                  : main
                  ? Colors.white
                  : C.jade,
            ),
            onPressed: () => onRate(r),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(child: Text(label)),
                FittedBox(
                  child: Text(
                    S.interval(when[r]!),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        button(Rating.again, S.again),
        if (four) button(Rating.hard, S.hard),
        button(Rating.good, four ? S.good4 : S.good),
        if (four) button(Rating.easy, S.easy),
      ],
    );
  }
}
