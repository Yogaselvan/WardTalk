import 'package:flutter/material.dart';

import '../services/app_scope.dart';
import '../services/languages.dart';
import '../services/records.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Photograph a Lithuanian document (discharge letter, prescription…) and
/// read it in your language.
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  String? _status;
  String? _error;

  Future<void> _scan({required bool camera}) async {
    final scope = AppScope.of(context);
    final localizer = scope.localizer;
    final tr = localizer.tr;
    setState(() {
      _error = null;
      _status = tr('Reading the text…');
    });
    try {
      final text = await scope.scanner.scan(camera: camera);
      if (text == null) {
        setState(() => _status = null);
        return;
      }
      if (text.isEmpty) {
        setState(() {
          _status = null;
          _error = tr('No text found. Try again with more light, and hold the phone flat above the page.');
        });
        return;
      }
      setState(() => _status = tr('Downloading translation (one time)…'));
      if (!await localizer.ensureTalkModels()) {
        setState(() {
          _status = null;
          _error = tr('Translation needs a one-time download. Connect to the internet and try again.');
        });
        return;
      }
      setState(() => _status = tr('Translating…'));
      final target = localizer.language.code;
      final paragraphs = text.split('\n\n');
      final translated = <String>[];
      for (final p in paragraphs) {
        translated.add(await localizer.translator.translate(p, from: lithuanianCode, to: target));
      }
      final document = ScannedDocument(DateTime.now(), text, translated.join('\n\n'), target);
      scope.documents.add(document);
      if (!mounted) return;
      setState(() => _status = null);
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => DocumentScreen(document: document)));
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _status = null;
        _error = tr('Something went wrong. Please try again.');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final busy = _status != null;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Scan a document')), titleTextStyle: text.titleLarge),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.xl),
          children: [
            Panel(
              color: Palette.primarySoft,
              child: Row(
                children: [
                  const Icon(Icons.description_rounded, color: Palette.primaryDark, size: 40),
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: Text(
                      context.tr(
                        'Discharge letters, prescriptions, instructions — take a photo and read them in your language.',
                      ),
                      style: text.bodyLarge?.copyWith(color: Palette.primaryDark),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Space.lg),
            for (final (icon, tip) in [
              (Icons.wb_sunny_rounded, 'Good light, no shadows'),
              (Icons.crop_free_rounded, 'Whole page in the photo, phone held flat'),
              (Icons.text_fields_rounded, 'Printed text works best'),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: Space.sm),
                child: Row(
                  children: [
                    Icon(icon, color: Palette.inkMuted, size: 22),
                    const SizedBox(width: Space.md),
                    Expanded(child: Text(context.tr(tip), style: text.bodyLarge)),
                  ],
                ),
              ),
            const SizedBox(height: Space.lg),
            if (busy)
              Panel(
                child: Row(
                  children: [
                    const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3)),
                    const SizedBox(width: Space.lg),
                    Expanded(child: Text(_status!, style: text.titleMedium)),
                  ],
                ),
              )
            else ...[
              FilledButton.icon(
                onPressed: () => _scan(camera: true),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(64)),
                icon: const Icon(Icons.photo_camera_rounded),
                label: Text(context.tr('Take a photo')),
              ),
              const SizedBox(height: Space.md),
              OutlinedButton.icon(
                onPressed: () => _scan(camera: false),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                icon: const Icon(Icons.photo_library_rounded),
                label: Text(context.tr('Choose from gallery')),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: Space.lg),
              Panel(
                color: Palette.urgentSoft,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.error_outline_rounded, color: Palette.urgent),
                    const SizedBox(width: Space.md),
                    Expanded(
                      child: Text(_error!, style: text.bodyLarge?.copyWith(color: Palette.urgent)),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A scanned document: translation first, the Lithuanian original a tap away.
class DocumentScreen extends StatefulWidget {
  const DocumentScreen({super.key, required this.document});

  final ScannedDocument document;

  @override
  State<DocumentScreen> createState() => _DocumentScreenState();
}

class _DocumentScreenState extends State<DocumentScreen> {
  bool _original = false;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final doc = widget.document;
    final language = PatientLanguage.fromCode(doc.languageCode);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('Document')),
        titleTextStyle: text.titleLarge,
        actions: [
          IconButton(
            tooltip: context.tr('Delete'),
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () async {
              final yes = await confirmDelete(context);
              if (!yes || !context.mounted) return;
              AppScope.of(context).documents.remove(doc);
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.xl),
          children: [
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                  value: false,
                  label: Text(language.nativeName),
                  icon: const Icon(Icons.translate_rounded),
                ),
                const ButtonSegment(value: true, label: Text('Lietuviškai'), icon: LtFlag(width: 18)),
              ],
              selected: {_original},
              onSelectionChanged: (s) => setState(() => _original = s.first),
            ),
            const SizedBox(height: Space.md),
            if (!_original)
              Panel(
                color: const Color(0xFFFFF4E5),
                padding: const EdgeInsets.all(Space.md),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.auto_awesome_rounded, color: Color(0xFF9A4A06), size: 20),
                    const SizedBox(width: Space.sm),
                    Expanded(
                      child: Text(
                        context.tr(
                          'Machine translation. Check doses, dates and instructions with your doctor or nurse.',
                        ),
                        style: text.bodyMedium?.copyWith(color: const Color(0xFF7A3A04)),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: Space.md),
            Panel(
              child: SelectableText(
                _original ? doc.original : doc.translated,
                style: text.bodyLarge?.copyWith(fontSize: 18, height: 1.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// All saved scans, newest first.
class DocumentsScreen extends StatelessWidget {
  const DocumentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context).documents;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Saved documents')), titleTextStyle: text.titleLarge),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ScanScreen())),
        icon: const Icon(Icons.document_scanner_rounded),
        label: Text(context.tr('Scan')),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          if (store.documents.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(Space.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const IconBadge(
                      Icons.folder_open_rounded,
                      color: Palette.primary,
                      background: Palette.primarySoft,
                      size: 88,
                    ),
                    const SizedBox(height: Space.lg),
                    Text(context.tr('No documents yet'), style: text.titleLarge),
                    const SizedBox(height: Space.sm),
                    Text(
                      context.tr('Scanned letters and prescriptions are saved here, on this phone only.'),
                      textAlign: TextAlign.center,
                      style: text.bodyMedium?.copyWith(color: Palette.inkMuted),
                    ),
                  ],
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, 96),
            itemCount: store.documents.length,
            separatorBuilder: (_, _) => const SizedBox(height: Space.sm),
            itemBuilder: (context, i) {
              final doc = store.documents[i];
              final date = MaterialLocalizations.of(context).formatMediumDate(doc.time);
              return ActionRow(
                icon: Icons.description_rounded,
                title: doc.title.isEmpty ? context.tr('Document') : doc.title,
                subtitle: '$date · ${TimeOfDay.fromDateTime(doc.time).format(context)}',
                onTap: () =>
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => DocumentScreen(document: doc))),
              );
            },
          );
        },
      ),
    );
  }
}

Future<bool> confirmDelete(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('Delete?')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.tr('Cancel'))),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Palette.urgent),
            child: Text(context.tr('Delete')),
          ),
        ],
      ),
    ) ??
    false;
