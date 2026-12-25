import 'package:material_ui/material_ui.dart';

import '../scope.dart';
import '../strings.dart';
import '../theme.dart';

final _insideKoreanWord = RegExp(r'(?<=[\uac00-\ud7a3])(?=[\uac00-\ud7a3])');

/// Keeps Korean words whole at line ends. Flutter may break between any two
/// syllables; an invisible word joiner forbids that. For display only: never
/// compare or store the result.
String glue(String text) => text.replaceAll(_insideKoreanWord, '\u2060');

/// Korean text. The locale makes Android pick Korean letter shapes and line breaks.
class Ko extends StatelessWidget {
  const Ko(
    this.text, {
    super.key,
    this.size = 20,
    this.weight = FontWeight.w600,
    this.color,
    this.align,
  });
  final String text;
  final double size;
  final FontWeight weight;
  final Color? color;
  final TextAlign? align;

  @override
  Widget build(BuildContext context) => Text(
    glue(text),
    semanticsLabel: text,
    locale: const Locale('ko', 'KR'),
    textAlign: align,
    style: TextStyle(
      fontSize: size,
      fontWeight: weight,
      height: 1.35,
      color: color ?? C.ink,
    ),
  );
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.color = C.card,
    this.padding = 18,
    this.border = true,
  });
  final Widget child;
  final Color color;
  final double padding;
  final bool border;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: EdgeInsets.all(padding),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(16),
      border: border ? Border.all(color: C.line) : null,
    ),
    child: child,
  );
}

/// Page body with a readable width on tablets.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children, this.controller});
  final List<Widget> children;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) => ListView(
    controller: controller,
    padding: EdgeInsets.symmetric(
      vertical: 16,
      horizontal: ((MediaQuery.sizeOf(context).width - 640) / 2).clamp(
        20,
        double.infinity,
      ),
    ),
    children: children,
  );
}

class PlayButton extends StatelessWidget {
  const PlayButton(this.id, {super.key, this.large = false});
  final String id;
  final bool large;

  @override
  Widget build(BuildContext context) {
    void play() => Scope.read(context).audio.play(id);
    return large
        ? IconButton.filled(
            onPressed: play,
            tooltip: S.play,
            iconSize: 36,
            padding: const EdgeInsets.all(20),
            icon: const Icon(Icons.volume_up_rounded),
          )
        : IconButton(
            onPressed: play,
            tooltip: S.play,
            color: C.jade,
            icon: const Icon(Icons.volume_up_rounded),
          );
  }
}

/// Opens a small form and hands the text to a messenger or mail app.
class ReportButton extends StatelessWidget {
  const ReportButton({super.key, required this.id, required this.text});
  final String id, text;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: S.report,
    color: C.muted,
    icon: const Icon(Icons.outlined_flag_rounded),
    onPressed: () => showDialog<void>(
      context: context,
      builder: (_) =>
          _ReportDialog(id: id, text: text, scope: Scope.read(context)),
    ),
  );
}

class _ReportDialog extends StatefulWidget {
  const _ReportDialog({
    required this.id,
    required this.text,
    required this.scope,
  });
  final String id, text;
  final Scope scope;

  @override
  State<_ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends State<_ReportDialog> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text(S.report),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.text, maxLines: 4, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 16),
          TextField(
            controller: _note,
            autofocus: true,
            minLines: 2,
            maxLines: 5,
            decoration: const InputDecoration(
              hintText: S.reportHint,
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text(S.cancel),
      ),
      FilledButton(
        onPressed: () {
          final note = _note.text;
          Navigator.pop(context);
          widget.scope.sharing.report(
            id: widget.id,
            text: widget.text,
            note: note,
          );
        },
        child: const Text(S.reportShare),
      ),
    ],
  );
}

/// Buttons fixed to the bottom of a screen, clear of the system bar.
class BottomBar extends StatelessWidget {
  const BottomBar({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: child,
        ),
      ),
    ),
  );
}
