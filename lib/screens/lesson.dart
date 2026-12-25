import 'package:material_ui/material_ui.dart';

import '../data/content.dart';
import '../scope.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'exercises.dart';

/// Walks through one unit step by step and puts its words into the deck.
class LessonScreen extends StatefulWidget {
  const LessonScreen({super.key, required this.unit});
  final Unit unit;

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  late int _step;
  bool _practiceDone = false;
  int? _added;

  Unit get unit => widget.unit;

  late final List<Widget Function()> _steps = [
    () => _Goal(unit: unit),
    for (final g in unit.groups) () => _Letters(group: g),
    if (unit.reading.isNotEmpty) () => _Reading(unit: unit),
    if (unit.vocab.isNotEmpty) () => _Vocab(items: unit.vocab),
    for (final g in unit.grammar) () => _Grammar(point: g),
    if (unit.dialogue != null) () => _DialogueView(dialogue: unit.dialogue!),
    () => ExerciseRun(
      exercises: unit.exercises,
      onDone: () => setState(() => _practiceDone = true),
    ),
  ];

  bool get _onPractice => _step == _steps.length - 1;

  @override
  void initState() {
    super.initState();
    _step = Scope.read(context).study
        .stepOf(unit.id)
        .clamp(0, _steps.length - 1);
  }

  void _go(int step) {
    final scope = Scope.read(context);
    scope.audio.stop();
    setState(() {
      _step = step;
      _practiceDone = false;
    });
    scope.study.saveStep(unit.id, step);
  }

  Future<void> _finish({bool addCards = true}) async {
    final scope = Scope.read(context);
    scope.audio.stop();
    final n = await scope.study.finishUnit(unit, addCards: addCards);
    if (!mounted) return;
    if (addCards) {
      setState(() => _added = n);
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_added != null) return _Finished(added: _added!);
    return Scaffold(
      appBar: AppBar(
        title: Text(unit.titleHu),
        actions: [
          // Practice hides the bottom bar, but the words must stay in reach.
          if (_onPractice && !_practiceDone)
            TextButton(
              onPressed: () => _go(_step - 1),
              child: const Text(S.back),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: (_step + 1) / _steps.length,
            backgroundColor: C.line,
            minHeight: 4,
          ),
        ),
      ),
      // The key gives every step its own state and scroll position.
      body: KeyedSubtree(key: ValueKey(_step), child: _steps[_step]()),
      bottomNavigationBar: _onPractice && !_practiceDone
          ? null
          : BottomBar(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      if (_step > 0) ...[
                        OutlinedButton(
                          onPressed: () => _go(_step - 1),
                          child: const Text(S.back),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: FilledButton(
                          onPressed: _onPractice
                              ? _finish
                              : () => _go(_step + 1),
                          child: Text(
                            _onPractice
                                ? S.finish
                                : _step == 0
                                ? S.start
                                : S.next,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (unit.isHangul && _step == 0) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => _finish(addCards: false),
                      child: const Text(S.knowHangul),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

class _Goal extends StatelessWidget {
  const _Goal({required this.unit});
  final Unit unit;

  @override
  Widget build(BuildContext context) => PageBody(
    children: [
      const SizedBox(height: 40),
      Ko(unit.titleKo, size: 56, weight: FontWeight.w700),
      const SizedBox(height: 4),
      Text(unit.titleHu, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 20),
      Text(unit.goal, style: Theme.of(context).textTheme.bodyLarge),
    ],
  );
}

List<Widget> _paragraphs(BuildContext context, List<String> lines) => [
  for (final l in lines)
    Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(glue(l), style: Theme.of(context).textTheme.bodyLarge),
    ),
];

class _Letters extends StatelessWidget {
  const _Letters({required this.group});
  final LetterGroup group;

  @override
  Widget build(BuildContext context) => PageBody(
    children: [
      Text(group.titleHu, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 12),
      ..._paragraphs(context, group.intro),
      for (final l in group.letters)
        _Row(
          id: l.id,
          leading: SizedBox(
            width: 64,
            child: Ko(l.ko, size: 40, weight: FontWeight.w700),
          ),
          title: Text(l.hu, style: Theme.of(context).textTheme.titleMedium),
          note: l.note,
          report: '${l.ko} – ${l.hu} – ${l.note}',
        ),
    ],
  );
}

class _Reading extends StatefulWidget {
  const _Reading({required this.unit});
  final Unit unit;

  @override
  State<_Reading> createState() => _ReadingState();
}

class _ReadingState extends State<_Reading> {
  final _open = <String>{};

  @override
  Widget build(BuildContext context) => PageBody(
    children: [
      Text(
        widget.unit.readingTitle!,
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const SizedBox(height: 12),
      ..._paragraphs(context, [widget.unit.readingIntro!]),
      for (final w in widget.unit.reading)
        _Row(
          id: w.id,
          onTap: () => setState(() => _open.add(w.id)),
          title: Ko(w.ko, size: 28),
          note: _open.contains(w.id) ? '${w.read} · ${w.hu}' : null,
          report: '${w.ko} – ${w.read} – ${w.hu}',
        ),
    ],
  );
}

class _Vocab extends StatelessWidget {
  const _Vocab({required this.items});
  final List<Item> items;

  @override
  Widget build(BuildContext context) => PageBody(
    children: [
      Text(S.words, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 4),
      Text(
        S.wordsHint,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: C.muted),
      ),
      const SizedBox(height: 8),
      for (final w in items)
        _Row(
          id: w.id,
          title: Ko(w.ko, size: 24),
          subtitle: w.hu,
          note: w.note,
          report: '${w.ko} – ${w.hu}${w.note == null ? '' : ' – ${w.note}'}',
        ),
    ],
  );
}

/// One line that plays its clip when tapped.
class _Row extends StatelessWidget {
  const _Row({
    required this.id,
    required this.title,
    required this.report,
    this.leading,
    this.subtitle,
    this.note,
    this.onTap,
  });
  final String id, report;
  final Widget title;
  final Widget? leading;
  final String? subtitle, note;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () {
      Scope.read(context).audio.play(id);
      onTap?.call();
    },
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: C.line)),
      ),
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 12)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                title,
                if (subtitle != null)
                  Text(subtitle!, style: Theme.of(context).textTheme.bodyLarge),
                if (note != null)
                  Text(
                    glue(note!),
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: C.muted),
                  ),
              ],
            ),
          ),
          const Icon(Icons.volume_up_rounded, color: C.jade, size: 20),
          ReportButton(id: id, text: report),
        ],
      ),
    ),
  );
}

class _Grammar extends StatelessWidget {
  const _Grammar({required this.point});
  final GrammarPoint point;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return PageBody(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Ko(point.titleKo, size: 34, weight: FontWeight.w700),
            ),
            ReportButton(
              id: point.id,
              text: '${point.titleKo} – ${point.titleHu}',
            ),
          ],
        ),
        Text(point.titleHu, style: text.titleLarge),
        const SizedBox(height: 16),
        ..._paragraphs(context, point.body),
        const SizedBox(height: 6),
        Panel(
          padding: 0,
          child: Column(
            children: [
              for (final (i, r) in point.table.indexed) ...[
                if (i > 0) const Divider(),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Side by side; a long form drops below its label.
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 12,
                          children: [
                            Text(
                              r.when,
                              style: text.bodyMedium?.copyWith(color: C.muted),
                            ),
                            Ko(r.form, size: 22, color: C.jade),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Ko(r.example, size: 18, weight: FontWeight.w500),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Panel(
          color: C.jadeSoft,
          border: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(S.compare, style: text.titleMedium?.copyWith(color: C.jade)),
              const SizedBox(height: 6),
              Text(glue(point.compare), style: text.bodyLarge),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text(S.examples, style: text.titleMedium),
        for (final e in point.examples)
          _Row(
            id: e.id,
            title: Ko(e.ko),
            subtitle: e.hu,
            report: '${e.ko} – ${e.hu}',
          ),
      ],
    );
  }
}

class _DialogueView extends StatefulWidget {
  const _DialogueView({required this.dialogue});
  final Dialogue dialogue;

  @override
  State<_DialogueView> createState() => _DialogueViewState();
}

class _DialogueViewState extends State<_DialogueView> {
  bool _translate = true;
  int? _playing;

  Dialogue get d => widget.dialogue;

  void _toggleAll() {
    final audio = Scope.read(context).audio;
    if (_playing != null) {
      audio.stop();
      setState(() => _playing = null);
      return;
    }
    audio.playAll([for (final l in d.lines) l.id], (i) {
      if (mounted) setState(() => _playing = i);
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return PageBody(
      children: [
        Text(d.titleHu, style: text.headlineSmall),
        const SizedBox(height: 8),
        Text(d.setting, style: text.bodyLarge),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: _toggleAll,
              icon: Icon(
                _playing == null
                    ? Icons.play_arrow_rounded
                    : Icons.stop_rounded,
              ),
              label: Text(_playing == null ? S.playAll : S.stop),
            ),
            FilterChip(
              label: const Text(S.showTranslation),
              selected: _translate,
              onSelected: (v) => setState(() => _translate = v),
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (final (i, l) in d.lines.indexed)
          InkWell(
            onTap: () {
              setState(() => _playing = null);
              Scope.read(context).audio.play(l.id);
            },
            child: Container(
              color: _playing == i ? C.jadeSoft : null,
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 52,
                    child: Ko(l.speaker!, size: 15, color: C.jade),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Ko(l.ko),
                        if (_translate)
                          Text(
                            l.hu,
                            style: text.bodyMedium?.copyWith(color: C.muted),
                          ),
                      ],
                    ),
                  ),
                  ReportButton(id: l.id, text: '${l.ko} – ${l.hu}'),
                ],
              ),
            ),
          ),
        const SizedBox(height: 20),
        Text(S.notes, style: text.titleMedium),
        const SizedBox(height: 8),
        ..._paragraphs(context, d.notes),
      ],
    );
  }
}

class _Finished extends StatelessWidget {
  const _Finished({required this.added});
  final int added;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: PageBody(
        children: [
          const SizedBox(height: 80),
          Text(S.lessonDone, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 12),
          Text(
            added > 0 ? S.cardsAdded(added) : S.alreadyAdded,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ],
      ),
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
