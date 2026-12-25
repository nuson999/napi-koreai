import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../data/content.dart';
import '../scope.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Asks each exercise once; the ones answered wrong come back at the end.
class ExerciseRun extends StatefulWidget {
  const ExerciseRun({super.key, required this.exercises, required this.onDone});
  final List<Exercise> exercises;
  final VoidCallback onDone;

  @override
  State<ExerciseRun> createState() => _ExerciseRunState();
}

class _ExerciseRunState extends State<ExerciseRun> {
  late final List<Exercise> _queue = [...widget.exercises];
  late final int _total = _queue.length;
  int _round = 0;

  /// Null until the learner answers.
  bool? _right;

  void _answered(bool right) => setState(() => _right = right);

  void _next() {
    setState(() {
      final x = _queue.removeAt(0);
      if (_right == false) _queue.add(x);
      _right = null;
      _round++;
    });
    if (_queue.isEmpty) widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    if (_queue.isEmpty) {
      return PageBody(
        children: [
          const SizedBox(height: 60),
          Text(S.sessionDone, style: text.headlineSmall),
        ],
      );
    }
    final x = _queue.first;
    final key = ValueKey('${x.id}-$_round');
    return Column(
      children: [
        Expanded(
          child: PageBody(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${S.practice} · ${_total - _queue.length + 1}/$_total',
                      style: text.bodyMedium?.copyWith(color: C.muted),
                    ),
                  ),
                  ReportButton(id: x.id, text: _describe(x)),
                ],
              ),
              const SizedBox(height: 12),
              switch (x) {
                ListenExercise() => _Listen(
                  key: key,
                  x: x,
                  onAnswer: _answered,
                ),
                ClozeExercise() => _Cloze(key: key, x: x, onAnswer: _answered),
                OrderExercise() => _Order(key: key, x: x, onAnswer: _answered),
              },
            ],
          ),
        ),
        if (_right != null) _Feedback(x: x, right: _right!, onNext: _next),
      ],
    );
  }

  static String _describe(Exercise x) => switch (x) {
    ListenExercise() => '${x.promptKo} → ${x.answer}',
    ClozeExercise() => '${x.before}___${x.after} → ${x.answer} (${x.hu})',
    OrderExercise() => '${x.tokens.join(' ')} (${x.hu})',
  };
}

class _Feedback extends StatelessWidget {
  const _Feedback({required this.x, required this.right, required this.onNext});
  final Exercise x;
  final bool right;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colour = right ? C.jade : C.brick;
    final x = this.x;
    final detail = switch (x) {
      ListenExercise() =>
        x.optionsKo
            ? (right ? null : S.rightAnswer(x.answer))
            : '${x.promptKo} = ${x.answer}',
      ClozeExercise() => right ? x.why : '${S.rightAnswer(x.answer)}\n${x.why}',
      OrderExercise() => right ? null : S.rightAnswer(x.tokens.join(' ')),
    };
    return Container(
      width: double.infinity,
      color: right ? C.jadeSoft : C.brickSoft,
      child: BottomBar(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 6),
            Semantics(
              liveRegion: true,
              child: Text(
                right ? S.correct : S.notQuite,
                style: text.titleLarge?.copyWith(color: colour),
              ),
            ),
            if (detail != null) Text(glue(detail), style: text.bodyLarge),
            const SizedBox(height: 12),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: colour),
              onPressed: onNext,
              child: const Text(S.next),
            ),
          ],
        ),
      ),
    );
  }
}

/// Answer choices. After a pick the right one turns green, a wrong pick red.
class _Options extends StatefulWidget {
  const _Options({
    required this.options,
    required this.answer,
    required this.korean,
    required this.onAnswer,
  });
  final List<String> options;
  final String answer;
  final bool korean;
  final ValueChanged<bool> onAnswer;

  @override
  State<_Options> createState() => _OptionsState();
}

class _OptionsState extends State<_Options> {
  late final _options = [...widget.options]..shuffle(Random());
  String? _picked;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final o in _options)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  vertical: 14,
                  horizontal: 16,
                ),
                foregroundColor: C.ink,
                disabledForegroundColor: C.ink,
                backgroundColor: _picked == null
                    ? C.card
                    : o == widget.answer
                    ? C.jadeSoft
                    : o == _picked
                    ? C.brickSoft
                    : C.card,
                side: BorderSide(
                  color: _picked == null
                      ? C.line
                      : o == widget.answer
                      ? C.jade
                      : o == _picked
                      ? C.brick
                      : C.line,
                ),
              ),
              onPressed: _picked != null
                  ? null
                  : () {
                      setState(() => _picked = o);
                      widget.onAnswer(o == widget.answer);
                    },
              child: widget.korean
                  ? Ko(o, size: 24)
                  : Text(o, textAlign: TextAlign.center),
            ),
          ),
        ),
    ],
  );
}

class _Listen extends StatefulWidget {
  const _Listen({super.key, required this.x, required this.onAnswer});
  final ListenExercise x;
  final ValueChanged<bool> onAnswer;

  @override
  State<_Listen> createState() => _ListenState();
}

class _ListenState extends State<_Listen> {
  @override
  void initState() {
    super.initState();
    Scope.read(context).audio.play(widget.x.audio);
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        widget.x.optionsKo ? S.listenPromptKo : S.listenPrompt,
        style: Theme.of(context).textTheme.titleLarge,
      ),
      const SizedBox(height: 24),
      PlayButton(widget.x.audio, large: true),
      const SizedBox(height: 28),
      _Options(
        options: widget.x.options,
        answer: widget.x.answer,
        korean: widget.x.optionsKo,
        onAnswer: widget.onAnswer,
      ),
    ],
  );
}

class _Cloze extends StatefulWidget {
  const _Cloze({super.key, required this.x, required this.onAnswer});
  final ClozeExercise x;
  final ValueChanged<bool> onAnswer;

  @override
  State<_Cloze> createState() => _ClozeState();
}

class _ClozeState extends State<_Cloze> {
  bool _done = false;

  @override
  Widget build(BuildContext context) {
    final x = widget.x;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(S.clozePrompt, style: text.titleLarge),
        const SizedBox(height: 20),
        // No spaces around the gap: whether the missing part is written
        // together with the word before it is part of the lesson.
        Ko('${x.before}${_done ? x.answer : '＿＿'}${x.after}', size: 26),
        const SizedBox(height: 6),
        Text(x.hu, style: text.bodyLarge?.copyWith(color: C.muted)),
        const SizedBox(height: 28),
        _Options(
          options: x.options,
          answer: x.answer,
          korean: true,
          onAnswer: (r) {
            setState(() => _done = true);
            widget.onAnswer(r);
          },
        ),
      ],
    );
  }
}

class _Order extends StatefulWidget {
  const _Order({super.key, required this.x, required this.onAnswer});
  final OrderExercise x;
  final ValueChanged<bool> onAnswer;

  @override
  State<_Order> createState() => _OrderState();
}

class _OrderState extends State<_Order> {
  late final List<int> _pool;
  final List<int> _picked = [];
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _pool = List.generate(widget.x.tokens.length, (i) => i);
    // Never hand out the finished sentence.
    do {
      _pool.shuffle();
    } while (_text(_pool) == _text([..._pool]..sort()));
  }

  String _text(List<int> order) =>
      order.map((i) => widget.x.tokens[i]).join(' ');

  void _check() {
    final right = _text(_picked) == widget.x.tokens.join(' ');
    setState(() => _done = true);
    if (widget.x.audio != null) Scope.read(context).audio.play(widget.x.audio!);
    widget.onAnswer(right);
  }

  Widget _chip(int i, {required bool picked}) => ActionChip(
    label: Ko(widget.x.tokens[i]),
    padding: const EdgeInsets.all(8),
    backgroundColor: C.card,
    side: const BorderSide(color: C.line),
    onPressed: _done
        ? null
        : () => setState(() => picked ? _picked.remove(i) : _picked.add(i)),
  );

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(S.orderPrompt, style: text.titleLarge),
        const SizedBox(height: 8),
        Text(widget.x.hu, style: text.bodyLarge),
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: C.ink)),
          ),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [for (final i in _picked) _chip(i, picked: true)],
          ),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final i in _pool)
              if (!_picked.contains(i)) _chip(i, picked: false),
          ],
        ),
        const SizedBox(height: 28),
        if (!_done)
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _picked.length == _pool.length ? _check : null,
              child: const Text(S.check),
            ),
          ),
      ],
    );
  }
}
