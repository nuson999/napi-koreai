import 'package:material_ui/material_ui.dart';

import '../data/content.dart';
import '../scope.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'lesson.dart';
import 'review.dart';
import 'settings.dart';

void openLesson(BuildContext context, Unit unit) => Navigator.push(
  context,
  MaterialPageRoute<void>(builder: (_) => LessonScreen(unit: unit)),
);

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: switch (_tab) {
        0 => const _Today(),
        1 => const _Lessons(),
        _ => const SettingsTab(),
      },
    ),
    bottomNavigationBar: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Divider(),
        NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.today_outlined),
              selectedIcon: Icon(Icons.today_rounded),
              label: S.tabToday,
            ),
            NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book_rounded),
              label: S.tabLessons,
            ),
            NavigationDestination(
              icon: Icon(Icons.tune_rounded),
              label: S.tabSettings,
            ),
          ],
        ),
      ],
    ),
  );
}

class _Today extends StatelessWidget {
  const _Today();

  @override
  Widget build(BuildContext context) {
    final study = Scope.of(context).study;
    final text = Theme.of(context).textTheme;
    final n = study.counts;
    final next = study.nextUnit;
    return PageBody(
      children: [
        Text(S.appName, style: text.headlineSmall),
        const SizedBox(height: 20),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!study.hasCards) ...[
                Text(S.noCards, style: text.titleLarge),
                const SizedBox(height: 6),
                Text(
                  S.noCardsBody,
                  style: text.bodyMedium?.copyWith(color: C.muted),
                ),
              ] else if (study.nextCard() == null) ...[
                Text(S.nothingDue, style: text.titleLarge),
                const SizedBox(height: 6),
                Text(
                  S.nothingDueBody,
                  style: text.bodyMedium?.copyWith(color: C.muted),
                ),
              ] else ...[
                Text(S.cardsWaiting(n.due + n.fresh), style: text.titleLarge),
                const SizedBox(height: 6),
                Text(
                  S.cardsSplit(n.due, n.fresh),
                  style: text.bodyMedium?.copyWith(color: C.muted),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const ReviewScreen(),
                      ),
                    ),
                    child: const Text(S.startReview),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 28),
        Text(S.nextLesson, style: text.titleMedium),
        const SizedBox(height: 10),
        if (next == null)
          Text(S.allDone, style: text.bodyMedium?.copyWith(color: C.muted))
        else
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Ko(next.titleKo, size: 30),
                Text(next.titleHu, style: text.bodyLarge),
                const SizedBox(height: 14),
                OutlinedButton(
                  onPressed: () => openLesson(context, next),
                  child: Text(
                    study.stepOf(next.id) > 0 ? S.continueLesson : S.openLesson,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 28),
        Text(S.thisWeek, style: text.titleMedium),
        const SizedBox(height: 12),
        _Week(days: study.week, today: study.weekdayIndex),
      ],
    );
  }
}

class _Week extends StatelessWidget {
  const _Week({required this.days, required this.today});
  final List<bool> days;
  final int today;

  @override
  Widget build(BuildContext context) => Semantics(
    label: S.studyDays(days.where((d) => d).length),
    excludeSemantics: true,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var i = 0; i < 7; i++)
          Column(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: days[i] ? C.jade : C.card,
                  border: Border.all(
                    color: days[i] || i == today ? C.jade : C.line,
                    width: i == today ? 2 : 1,
                  ),
                ),
                child: days[i]
                    ? const Icon(
                        Icons.check_rounded,
                        size: 18,
                        color: Colors.white,
                      )
                    : null,
              ),
              const SizedBox(height: 6),
              Text(
                S.weekdays[i],
                style: TextStyle(
                  fontSize: 13,
                  color: i == today ? C.ink : C.muted,
                  fontWeight: i == today ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ],
          ),
      ],
    ),
  );
}

class _Lessons extends StatelessWidget {
  const _Lessons();

  @override
  Widget build(BuildContext context) {
    final study = Scope.of(context).study;
    final text = Theme.of(context).textTheme;
    return PageBody(
      children: [
        for (final level in study.course.levels) ...[
          Text(level.titleHu, style: text.headlineSmall),
          Text(
            level.descriptionHu,
            style: text.bodyMedium?.copyWith(color: C.muted),
          ),
          const SizedBox(height: 14),
          for (final ref in level.units) _UnitRow(ref),
        ],
      ],
    );
  }
}

class _UnitRow extends StatelessWidget {
  const _UnitRow(this.unit);
  final UnitRef unit;

  @override
  Widget build(BuildContext context) {
    final study = Scope.of(context).study;
    final open = unit.unit != null;
    final done = study.isDone(unit.id);
    final status = !open
        ? S.comingSoon
        : done
        ? S.done
        : study.stepOf(unit.id) > 0
        ? S.inProgress
        : null;
    return InkWell(
      onTap: open ? () => openLesson(context, unit.unit!) : null,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: C.line)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Ko(unit.titleKo, color: open ? C.ink : C.muted),
                  Text(
                    unit.titleHu,
                    style: TextStyle(
                      fontSize: 15,
                      color: open ? C.ink : C.muted,
                    ),
                  ),
                ],
              ),
            ),
            if (status != null)
              Text(
                status,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: done || open ? C.jade : C.muted,
                ),
              ),
            if (done)
              const Padding(
                padding: EdgeInsets.only(left: 6),
                child: Icon(
                  Icons.check_circle_rounded,
                  color: C.jade,
                  size: 20,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
