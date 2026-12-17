import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../data/medical.dart';
import '../services/app_scope.dart';
import '../services/records.dart';
import '../theme.dart';
import '../widgets/answers.dart';
import '../widgets/common.dart';

/// Recovery diary: how pain changes, medicine taken, and reminders.
class DiaryTab extends StatefulWidget {
  const DiaryTab({super.key});

  @override
  State<DiaryTab> createState() => _DiaryTabState();
}

class _DiaryTabState extends State<DiaryTab> {
  bool _week = false;

  String _time(DateTime t) => TimeOfDay.fromDateTime(t).format(context);

  Future<void> _logPain() async {
    final level = await showModalBottomSheet<int>(context: context, builder: (_) => const _PainSheet());
    if (level != null && mounted) AppScope.of(context).diary.logPain(level);
  }

  Future<void> _logDose() async {
    final name = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _DoseSheet(known: AppScope.of(context).diary.knownMedicines),
    );
    if (name != null && name.trim().isNotEmpty && mounted) AppScope.of(context).diary.logDose(name.trim());
  }

  Future<void> _addReminder() async {
    final scope = AppScope.of(context);
    final result = await showModalBottomSheet<(String, TimeOfDay)>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ReminderSheet(known: scope.diary.knownMedicines),
    );
    if (result == null || !mounted) return;
    final granted = await scope.diary.scheduler.requestPermission();
    if (!mounted) return;
    await scope.diary.addReminder(
      result.$1,
      result.$2.hour,
      result.$2.minute,
      title: context.tr('Time for your medicine'),
    );
    if (!granted && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('Notifications are off. Turn them on in phone settings to get reminders.'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final diary = AppScope.of(context).diary;
    final text = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: diary,
      builder: (context, _) {
        final window = _week ? const Duration(days: 7) : const Duration(hours: 24);
        final entries = diary.painSince(window);
        final today = [
          for (final e in diary.pain.where((e) => _isToday(e.time))) (e.time, e as Object),
          for (final d in diary.doses.where((d) => _isToday(d.time))) (d.time, d as Object),
        ]..sort((a, b) => b.$1.compareTo(a.$1));
        return ListView(
          padding: const EdgeInsets.only(bottom: Space.xl),
          children: [
            TabHeader(
              context.tr('Recovery diary'),
              subtitle: context.tr('Pain and medicine, saved on this phone'),
              trailing: IconButton(
                tooltip: context.tr('Show to doctor'),
                onPressed: () =>
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DiarySummaryScreen())),
                icon: const Icon(Icons.co_present_rounded, color: Palette.primary),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.lg),
              child: Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(context.tr('Pain'), style: text.titleMedium)),
                        SegmentedButton<bool>(
                          showSelectedIcon: false,
                          style: const ButtonStyle(visualDensity: VisualDensity.compact),
                          segments: [
                            ButtonSegment(value: false, label: Text(context.tr('24 h'))),
                            ButtonSegment(value: true, label: Text(context.tr('7 days'))),
                          ],
                          selected: {_week},
                          onSelectionChanged: (s) => setState(() => _week = s.first),
                        ),
                      ],
                    ),
                    const SizedBox(height: Space.md),
                    SizedBox(
                      height: 170,
                      child: entries.isEmpty
                          ? Center(
                              child: Text(
                                context.tr(
                                  'No pain logged yet. Tap “Log pain” — or it’s added when you tell the nurse.',
                                ),
                                textAlign: TextAlign.center,
                                style: text.bodyMedium?.copyWith(color: Palette.inkMuted),
                              ),
                            )
                          : Semantics(
                              label: context.tr('Pain chart'),
                              child: CustomPaint(
                                painter: PainChartPainter(entries, window: window, labelStyle: text.labelSmall!),
                                size: Size.infinite,
                              ),
                            ),
                    ),
                    if (entries.isNotEmpty) ...[
                      const SizedBox(height: Space.md),
                      Row(
                        children: [
                          _Stat(label: context.tr('Latest'), level: entries.last.level),
                          _Stat(
                            label: context.tr('Average'),
                            level: (entries.map((e) => e.level).reduce((a, b) => a + b) / entries.length).round(),
                          ),
                          _Stat(label: context.tr('Worst'), level: entries.map((e) => e.level).reduce(math.max)),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: Space.md),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.lg),
              child: Row(
                children: [
                  Expanded(
                    child: _BigAction(
                      icon: Icons.healing_rounded,
                      label: context.tr('Log pain'),
                      color: const Color(0xFFC2410C),
                      onTap: _logPain,
                    ),
                  ),
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: _BigAction(
                      icon: Icons.medication_rounded,
                      label: context.tr('Took medicine'),
                      color: const Color(0xFF047857),
                      onTap: _logDose,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.lg, Space.xl, Space.lg, 0),
              child: SectionTitle(
                context.tr('Medicine reminders'),
                subtitle: context.tr('A notification every day at this time'),
                trailing: TextButton.icon(
                  onPressed: _addReminder,
                  icon: const Icon(Icons.add_alarm_rounded),
                  label: Text(context.tr('Add')),
                ),
              ),
            ),
            if (diary.reminders.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.lg),
                child: ActionRow(
                  icon: Icons.alarm_add_rounded,
                  title: context.tr('Add reminder'),
                  subtitle: context.tr('e.g. Paracetamol at 8:00'),
                  onTap: _addReminder,
                ),
              ),
            for (final r in diary.reminders)
              Padding(
                padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.sm),
                child: _ReminderRow(reminder: r),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.lg, Space.xl, Space.lg, 0),
              child: SectionTitle(context.tr('Today')),
            ),
            if (today.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.lg),
                child: Text(
                  context.tr('Nothing logged today.'),
                  style: text.bodyMedium?.copyWith(color: Palette.inkMuted),
                ),
              ),
            for (final (time, entry) in today)
              Dismissible(
                key: ObjectKey(entry),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: AlignmentDirectional.centerEnd,
                  padding: const EdgeInsets.symmetric(horizontal: Space.xl),
                  color: Palette.urgentSoft,
                  child: const Icon(Icons.delete_outline_rounded, color: Palette.urgent),
                ),
                onDismissed: (_) => entry is PainEntry ? diary.removePain(entry) : diary.removeDose(entry as DoseEntry),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: Space.lg),
                  leading: entry is PainEntry
                      ? CircleAvatar(
                          backgroundColor: painColor(entry.level),
                          child: Text(
                            '${entry.level}',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                          ),
                        )
                      : const CircleAvatar(
                          backgroundColor: Color(0xFFDCF5EC),
                          child: Icon(Icons.medication_rounded, color: Color(0xFF047857)),
                        ),
                  title: Text(
                    entry is PainEntry
                        ? '${context.tr('Pain')} ${entry.level}/10${entry.area == null ? '' : ' · ${context.tr(entry.area!)}'}'
                        : (entry as DoseEntry).medicine,
                    style: text.titleMedium,
                  ),
                  trailing: Text(_time(time), style: text.bodyMedium?.copyWith(color: Palette.inkMuted)),
                ),
              ),
          ],
        );
      },
    );
  }

  static bool _isToday(DateTime t) {
    final now = DateTime.now();
    return t.year == now.year && t.month == now.month && t.day == now.day;
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.level});

  final String label;
  final int level;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Text(
          '$level',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: painColor(level)),
        ),
        Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Palette.inkMuted)),
      ],
    ),
  );
}

class _BigAction extends StatelessWidget {
  const _BigAction({required this.icon, required this.label, required this.color, required this.onTap});

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    semanticLabel: label,
    color: color,
    radius: Radii.button,
    padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.lg),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: Colors.white),
        const SizedBox(width: Space.sm),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    ),
  );
}

class _ReminderRow extends StatelessWidget {
  const _ReminderRow({required this.reminder});

  final Reminder reminder;

  @override
  Widget build(BuildContext context) {
    final diary = AppScope.of(context).diary;
    final text = Theme.of(context).textTheme;
    final time = TimeOfDay(hour: reminder.hour, minute: reminder.minute).format(context);
    return Panel(
      padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.xs, Space.sm),
      child: Row(
        children: [
          Icon(Icons.alarm_rounded, color: reminder.on ? Palette.primary : Palette.inkMuted),
          const SizedBox(width: Space.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  time,
                  style: text.titleLarge?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: reminder.on ? Palette.ink : Palette.inkMuted,
                  ),
                ),
                Text(reminder.medicine, style: text.bodyMedium?.copyWith(color: Palette.inkMuted)),
              ],
            ),
          ),
          Switch(
            value: reminder.on,
            onChanged: (on) => diary.setReminderOn(reminder, on, title: context.tr('Time for your medicine')),
          ),
          IconButton(
            tooltip: context.tr('Delete'),
            onPressed: () => diary.removeReminder(reminder),
            icon: const Icon(Icons.delete_outline_rounded, color: Palette.inkMuted),
          ),
        ],
      ),
    );
  }
}

class _PainSheet extends StatefulWidget {
  const _PainSheet();

  @override
  State<_PainSheet> createState() => _PainSheetState();
}

class _PainSheetState extends State<_PainSheet> {
  int? _level;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.tr('How strong is the pain?'), style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: Space.lg),
          PainScale(selected: _level, onSelect: (n) => setState(() => _level = n)),
          const SizedBox(height: Space.lg),
          FilledButton(
            onPressed: _level == null ? null : () => Navigator.pop(context, _level),
            child: Text(context.tr('Save')),
          ),
        ],
      ),
    ),
  );
}

class _DoseSheet extends StatefulWidget {
  const _DoseSheet({required this.known});

  final List<String> known;

  @override
  State<_DoseSheet> createState() => _DoseSheetState();
}

class _DoseSheetState extends State<_DoseSheet> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(context.tr('Which medicine?'), style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: Space.md),
            if (widget.known.isNotEmpty) ...[
              Wrap(
                spacing: Space.sm,
                runSpacing: Space.sm,
                children: [
                  for (final name in widget.known.take(6))
                    ActionChip(
                      avatar: const Icon(Icons.medication_rounded, size: 18),
                      label: Text(name),
                      onPressed: () => Navigator.pop(context, name),
                    ),
                ],
              ),
              const SizedBox(height: Space.md),
            ],
            TextField(
              controller: _name,
              autofocus: widget.known.isEmpty,
              textCapitalization: TextCapitalization.sentences,
              onSubmitted: (v) => Navigator.pop(context, v),
              decoration: InputDecoration(
                labelText: context.tr('Medicine name'),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: Space.md),
            FilledButton(onPressed: () => Navigator.pop(context, _name.text), child: Text(context.tr('Save'))),
          ],
        ),
      ),
    ),
  );
}

class _ReminderSheet extends StatefulWidget {
  const _ReminderSheet({required this.known});

  final List<String> known;

  @override
  State<_ReminderSheet> createState() => _ReminderSheetState();
}

class _ReminderSheetState extends State<_ReminderSheet> {
  final _name = TextEditingController();
  TimeOfDay _time = const TimeOfDay(hour: 8, minute: 0);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(context.tr('Add reminder'), style: text.titleLarge),
              const SizedBox(height: Space.md),
              TextField(
                controller: _name,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: context.tr('Medicine name'),
                  hintText: context.tr('e.g. Paracetamol 500 mg'),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              if (widget.known.isNotEmpty) ...[
                const SizedBox(height: Space.sm),
                Wrap(
                  spacing: Space.sm,
                  children: [
                    for (final name in widget.known.take(4))
                      ActionChip(label: Text(name), onPressed: () => setState(() => _name.text = name)),
                  ],
                ),
              ],
              const SizedBox(height: Space.md),
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showTimePicker(context: context, initialTime: _time);
                  if (picked != null) setState(() => _time = picked);
                },
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(64)),
                icon: const Icon(Icons.schedule_rounded),
                label: Text(_time.format(context), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              ),
              const SizedBox(height: Space.md),
              FilledButton(
                onPressed: () {
                  final name = _name.text.trim();
                  if (name.isEmpty) return;
                  Navigator.pop(context, (name, _time));
                },
                child: Text(context.tr('Save')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pain over time: dots coloured by level, joined by a line.
class PainChartPainter extends CustomPainter {
  PainChartPainter(this.entries, {required this.window, required this.labelStyle});

  final List<PainEntry> entries;
  final Duration window;
  final TextStyle labelStyle;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 22.0;
    const bottom = 18.0;
    final chart = Rect.fromLTRB(left, 6, size.width - 6, size.height - bottom);
    final now = DateTime.now();
    final start = now.subtract(window);

    double x(DateTime t) =>
        chart.left + chart.width * (t.difference(start).inSeconds / window.inSeconds).clamp(0.0, 1.0);
    double y(int level) => chart.bottom - chart.height * level / 10;

    final grid = Paint()
      ..color = Palette.outline
      ..strokeWidth = 1;
    for (final level in [0, 5, 10]) {
      canvas.drawLine(Offset(chart.left, y(level)), Offset(chart.right, y(level)), grid);
      _label(canvas, '$level', Offset(0, y(level) - 7));
    }
    // Time labels: start, middle, now.
    final days = window.inDays >= 2;
    for (final f in [0.0, 0.5, 1.0]) {
      final t = start.add(window * f);
      final label = days ? '${t.day}.${t.month.toString().padLeft(2, '0')}' : '${t.hour.toString().padLeft(2, '0')}:00';
      final px = chart.left + chart.width * f;
      _label(
        canvas,
        label,
        Offset(
          px -
              (f == 0
                  ? 0
                  : f == 1
                  ? 34
                  : 16),
          chart.bottom + 3,
        ),
      );
    }

    final points = [for (final e in entries) Offset(x(e.time), y(e.level))];
    if (points.length > 1) {
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (final p in points.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = Palette.primary.withValues(alpha: 0.5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeJoin = StrokeJoin.round,
      );
    }
    for (final (i, p) in points.indexed) {
      canvas.drawCircle(p, 7, Paint()..color = Colors.white);
      canvas.drawCircle(p, 5.5, Paint()..color = painColor(entries[i].level));
    }
  }

  void _label(Canvas canvas, String text, Offset at) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: labelStyle.copyWith(color: Palette.inkMuted),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, at);
  }

  @override
  bool shouldRepaint(PainChartPainter old) => old.entries != entries || old.window != window;
}

/// The last 24 hours in Lithuanian, for the doctor's round.
class DiarySummaryScreen extends StatefulWidget {
  const DiarySummaryScreen({super.key});

  @override
  State<DiarySummaryScreen> createState() => _DiarySummaryScreenState();
}

class _DiarySummaryScreenState extends State<DiarySummaryScreen> {
  @override
  void initState() {
    super.initState();
    WakelockPlus.enable().catchError((_) {});
  }

  @override
  void dispose() {
    WakelockPlus.disable().catchError((_) {});
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final diary = AppScope.of(context).diary;
    final text = Theme.of(context).textTheme;
    final pain = diary.painSince(const Duration(hours: 24));
    final since = DateTime.now().subtract(const Duration(hours: 24));
    final doses = diary.doses.where((d) => d.time.isAfter(since)).toList();
    String hhmm(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

    final lines = pain.isEmpty
        ? [DiaryLabels.noEntries]
        : [
            DiaryLabels.latest(pain.last.level, hhmm(pain.last.time)),
            DiaryLabels.average((pain.map((e) => e.level).reduce((a, b) => a + b) / pain.length).round()),
            DiaryLabels.worst(pain.map((e) => e.level).reduce(math.max)),
          ];

    return Scaffold(
      backgroundColor: Palette.surface,
      appBar: AppBar(backgroundColor: Palette.surface),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.xl),
          children: [
            Row(
              children: [
                const LangTag.lt(),
                const SizedBox(width: Space.sm),
                Expanded(
                  child: Text(
                    context.tr('Show this to your doctor'),
                    textAlign: TextAlign.end,
                    style: text.labelMedium?.copyWith(color: Palette.inkMuted),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.md),
            Text(DiaryLabels.title.lt, style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
            Text(context.tr(DiaryLabels.title.en), style: text.bodyMedium?.copyWith(color: Palette.inkMuted)),
            const SizedBox(height: Space.lg),
            if (pain.isNotEmpty)
              SizedBox(
                height: 160,
                child: CustomPaint(
                  painter: PainChartPainter(pain, window: const Duration(hours: 24), labelStyle: text.labelSmall!),
                  size: Size.infinite,
                ),
              ),
            const SizedBox(height: Space.lg),
            for (final line in lines)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(line.lt, style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                    Text(context.tr(line.en), style: text.bodyMedium?.copyWith(color: Palette.inkMuted)),
                  ],
                ),
              ),
            if (doses.isNotEmpty) ...[
              const Divider(height: Space.xl),
              Text(DiaryLabels.medicines.lt, style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
              Text(context.tr(DiaryLabels.medicines.en), style: text.bodyMedium?.copyWith(color: Palette.inkMuted)),
              const SizedBox(height: Space.sm),
              for (final d in doses)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.xs),
                  child: Text('${hhmm(d.time)}  ${d.medicine}', style: text.titleMedium),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
