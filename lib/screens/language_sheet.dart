import 'package:flutter/material.dart';

import '../data/phrases.dart';
import '../data/ui_text.dart';
import '../services/app_scope.dart';
import '../services/languages.dart';
import '../theme.dart';

Future<void> showLanguageSheet(BuildContext context) =>
    showModalBottomSheet<void>(context: context, isScrollControlled: true, builder: (_) => const LanguageSheet());

/// Pick the patient's language. The nurse side always stays Lithuanian.
class LanguageSheet extends StatefulWidget {
  const LanguageSheet({super.key});

  @override
  State<LanguageSheet> createState() => _LanguageSheetState();
}

class _LanguageSheetState extends State<LanguageSheet> {
  PatientLanguage? _busy;
  double _progress = 0;
  bool _failed = false;

  Future<void> _pick(PatientLanguage language) async {
    final localizer = AppScope.of(context).localizer;
    if (_busy != null) return;
    if (language == localizer.language) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _busy = language;
      _progress = 0;
      _failed = false;
    });
    final ok = await localizer.setLanguage(
      language,
      texts: [...Phrases.allEnglish, ...uiText],
      onProgress: (p) {
        if (mounted) setState(() => _progress = p);
      },
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _busy = null;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final current = AppScope.of(context).localizer.language;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(context.tr('Your language'), style: text.titleLarge),
            const SizedBox(height: Space.xs),
            Text(
              context.tr(
                'The nurse always sees Lithuanian. English and Lithuanian are written by people; '
                'other languages are machine-translated on your phone.',
              ),
              style: text.bodySmall?.copyWith(color: Palette.inkMuted),
            ),
            const SizedBox(height: Space.md),
            for (final language in PatientLanguage.values)
              _LanguageRow(
                language: language,
                selected: language == current,
                busy: language == _busy,
                progress: _progress,
                onTap: () => _pick(language),
              ),
            if (_failed)
              Padding(
                padding: const EdgeInsets.only(top: Space.sm),
                child: Row(
                  children: [
                    const Icon(Icons.wifi_off_rounded, color: Palette.urgent),
                    const SizedBox(width: Space.sm),
                    Expanded(
                      child: Text(
                        context.tr('Couldn\'t download this language. Connect to the internet once and try again.'),
                        style: text.bodyMedium?.copyWith(color: Palette.urgent),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LanguageRow extends StatelessWidget {
  const _LanguageRow({
    required this.language,
    required this.selected,
    required this.busy,
    required this.progress,
    required this.onTap,
  });

  final PatientLanguage language;
  final bool selected;
  final bool busy;
  final double progress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.xs),
      child: Material(
        color: selected ? Palette.primarySoft : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.md),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(language.nativeName, style: text.titleMedium?.copyWith(fontSize: 18)),
                          Text(
                            language.isEnglish ? 'Written by people' : '${language.englishName} · machine translation',
                            style: text.bodySmall?.copyWith(color: Palette.inkMuted),
                          ),
                        ],
                      ),
                    ),
                    if (selected) const Icon(Icons.check_circle_rounded, color: Palette.primary),
                  ],
                ),
                if (busy) ...[
                  const SizedBox(height: Space.sm),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(value: progress == 0 ? null : progress, minHeight: 6),
                  ),
                  const SizedBox(height: Space.xs),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      progress == 0 ? 'Downloading (one time, about 30 MB)…' : 'Translating the app…',
                      style: text.bodySmall?.copyWith(color: Palette.inkMuted),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
