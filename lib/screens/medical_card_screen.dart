import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../data/medical.dart';
import '../data/phrases.dart';
import '../services/app_scope.dart';
import '../services/records.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Fill in the medical card once; staff read it in Lithuanian.
class EditCardScreen extends StatefulWidget {
  const EditCardScreen({super.key});

  @override
  State<EditCardScreen> createState() => _EditCardScreenState();
}

class _EditCardScreenState extends State<EditCardScreen> {
  late MedicalCard _old;
  late final _name = TextEditingController();
  late final _otherAllergies = TextEditingController();
  late final _otherConditions = TextEditingController();
  late final _medicines = TextEditingController();
  late final _surgery = TextEditingController();
  late final _contactName = TextEditingController();
  late final _contactPhone = TextEditingController();
  String? _blood;
  Set<String> _allergies = {};
  bool _noAllergies = false;
  Set<String> _conditions = {};
  bool _saving = false;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    _old = AppScope.of(context).card.card;
    _name.text = _old.name;
    _otherAllergies.text = _old.otherAllergies.original;
    _otherConditions.text = _old.otherConditions.original;
    _medicines.text = _old.medicines.original;
    _surgery.text = _old.surgery.original;
    _contactName.text = _old.contactName;
    _contactPhone.text = _old.contactPhone;
    _blood = _old.bloodType;
    _allergies = {..._old.allergies};
    _noAllergies = _old.noKnownAllergies;
    _conditions = {..._old.conditions};
  }

  @override
  void dispose() {
    for (final c in [_name, _otherAllergies, _otherConditions, _medicines, _surgery, _contactName, _contactPhone]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Re-translates only what changed.
  Future<FreeText> _translate(String text, FreeText old) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return FreeText.empty;
    if (trimmed == old.original && old.lt.isNotEmpty) return old;
    final localizer = AppScope.of(context).localizer;
    try {
      if (!await localizer.ensureTalkModels()) return FreeText(trimmed, '');
      return FreeText(trimmed, await localizer.toLithuanian(trimmed));
    } catch (_) {
      return FreeText(trimmed, '');
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final store = AppScope.of(context).card;
    final card = MedicalCard(
      name: _name.text.trim(),
      bloodType: _blood,
      allergies: _noAllergies ? const {} : _allergies,
      noKnownAllergies: _noAllergies,
      otherAllergies: _noAllergies ? FreeText.empty : await _translate(_otherAllergies.text, _old.otherAllergies),
      conditions: _conditions,
      otherConditions: await _translate(_otherConditions.text, _old.otherConditions),
      medicines: await _translate(_medicines.text, _old.medicines),
      surgery: await _translate(_surgery.text, _old.surgery),
      contactName: _contactName.text.trim(),
      contactPhone: _contactPhone.text.trim(),
    );
    store.save(card);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('My medical card')), titleTextStyle: text.titleLarge),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.xl),
                children: [
                  Text(
                    context.tr(
                      'Fill in what you know. Staff will see it in Lithuanian. Everything stays on this phone.',
                    ),
                    style: text.bodyMedium?.copyWith(color: Palette.inkMuted),
                  ),
                  const SizedBox(height: Space.lg),
                  _Section(
                    icon: Icons.person_rounded,
                    title: context.tr('About you'),
                    children: [
                      _Field(controller: _name, label: context.tr('Full name'), capitalize: true),
                      const SizedBox(height: Space.md),
                      Text(context.tr('Blood type'), style: text.labelLarge),
                      const SizedBox(height: Space.sm),
                      Wrap(
                        spacing: Space.sm,
                        runSpacing: Space.sm,
                        children: [
                          for (final t in MedicalTerms.bloodTypes)
                            ChoiceChip(
                              label: Text(t.en),
                              selected: _blood == t.id,
                              onSelected: (on) => setState(() => _blood = on ? t.id : null),
                            ),
                          ChoiceChip(
                            label: Text(context.tr('Don\'t know')),
                            selected: _blood == null,
                            onSelected: (_) => setState(() => _blood = null),
                          ),
                        ],
                      ),
                    ],
                  ),
                  _Section(
                    icon: Icons.warning_amber_rounded,
                    color: Palette.urgent,
                    title: context.tr('Allergies'),
                    children: [
                      Wrap(
                        spacing: Space.sm,
                        runSpacing: Space.sm,
                        children: [
                          FilterChip(
                            label: Text(context.tr('No known allergies')),
                            selected: _noAllergies,
                            onSelected: (on) => setState(() {
                              _noAllergies = on;
                              if (on) _allergies = {};
                            }),
                          ),
                          for (final t in MedicalTerms.allergies)
                            FilterChip(
                              label: Text(context.tr(t.en)),
                              selected: _allergies.contains(t.id),
                              onSelected: (on) => setState(() {
                                _noAllergies = false;
                                on ? _allergies.add(t.id) : _allergies.remove(t.id);
                              }),
                            ),
                        ],
                      ),
                      if (!_noAllergies) ...[
                        const SizedBox(height: Space.md),
                        _Field(controller: _otherAllergies, label: context.tr('Other allergies'), machine: true),
                      ],
                    ],
                  ),
                  _Section(
                    icon: Icons.monitor_heart_rounded,
                    title: context.tr('Health conditions'),
                    children: [
                      Wrap(
                        spacing: Space.sm,
                        runSpacing: Space.sm,
                        children: [
                          for (final t in MedicalTerms.conditions)
                            FilterChip(
                              label: Text(context.tr(t.en)),
                              selected: _conditions.contains(t.id),
                              onSelected: (on) => setState(() => on ? _conditions.add(t.id) : _conditions.remove(t.id)),
                            ),
                        ],
                      ),
                      const SizedBox(height: Space.md),
                      _Field(controller: _otherConditions, label: context.tr('Other conditions'), machine: true),
                    ],
                  ),
                  _Section(
                    icon: Icons.medication_rounded,
                    title: context.tr('Medicines and surgery'),
                    children: [
                      _Field(
                        controller: _medicines,
                        label: context.tr('Medicines I take'),
                        hint: context.tr('e.g. Metformin 500 mg twice a day'),
                        machine: true,
                        lines: 2,
                      ),
                      const SizedBox(height: Space.md),
                      _Field(
                        controller: _surgery,
                        label: context.tr('My surgery'),
                        hint: context.tr('e.g. Appendix removed on 10 October'),
                        machine: true,
                        lines: 2,
                      ),
                    ],
                  ),
                  _Section(
                    icon: Icons.contact_phone_rounded,
                    title: context.tr('Emergency contact'),
                    children: [
                      _Field(controller: _contactName, label: context.tr('Name'), capitalize: true),
                      const SizedBox(height: Space.md),
                      _Field(controller: _contactPhone, label: context.tr('Phone'), phone: true),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(Space.lg, Space.md, Space.lg, Space.md),
              decoration: const BoxDecoration(
                color: Palette.surface,
                border: Border(top: BorderSide(color: Palette.outline)),
              ),
              child: FilledButton.icon(
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                icon: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                      )
                    : const Icon(Icons.check_rounded),
                label: Text(context.tr(_saving ? 'Translating…' : 'Save')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.icon, required this.title, required this.children, this.color = Palette.primary});

  final IconData icon;
  final String title;
  final List<Widget> children;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Space.md),
    child: Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: Space.sm),
              Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
            ],
          ),
          const SizedBox(height: Space.md),
          ...children,
        ],
      ),
    ),
  );
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.label,
    this.hint,
    this.machine = false,
    this.capitalize = false,
    this.phone = false,
    this.lines = 1,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final bool machine;
  final bool capitalize;
  final bool phone;
  final int lines;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    minLines: lines,
    maxLines: lines == 1 ? 1 : 4,
    keyboardType: phone ? TextInputType.phone : null,
    textCapitalization: capitalize ? TextCapitalization.words : TextCapitalization.sentences,
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: machine ? context.tr('Will be machine-translated into Lithuanian') : null,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}

/// The card as staff see it: big, Lithuanian first.
class ShowCardScreen extends StatefulWidget {
  const ShowCardScreen({super.key});

  @override
  State<ShowCardScreen> createState() => _ShowCardScreenState();
}

class _ShowCardScreenState extends State<ShowCardScreen> {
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

  String _terms(List<Term> terms, Set<String> ids, {required bool lt}) => [
    for (final t in terms)
      if (ids.contains(t.id)) lt ? t.lt : context.tr(t.en),
  ].join(', ');

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final card = scope.card.card;
    final language = scope.localizer.language;
    final text = Theme.of(context).textTheme;
    final blood = MedicalTerms.find(MedicalTerms.bloodTypes, card.bloodType);
    final speaks = CardLabels.speaks(language.englishName, language.lithuanianName);

    final allergyLt = [
      _terms(MedicalTerms.allergies, card.allergies, lt: true),
      if (!card.otherAllergies.isEmpty) card.otherAllergies.lt,
    ].where((s) => s.isNotEmpty).join(', ');
    final conditionLt = _terms(MedicalTerms.conditions, card.conditions, lt: true);

    return Scaffold(
      backgroundColor: Palette.surface,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.xl),
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: context.tr('Close'),
                  iconSize: 28,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const LtFlag(width: 24),
                      const SizedBox(width: Space.sm),
                      Flexible(
                        child: Text(CardLabels.title.lt, overflow: TextOverflow.ellipsis, style: text.titleLarge),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 48),
              ],
            ),
            const SizedBox(height: Space.md),
            Container(
              padding: const EdgeInsets.all(Space.lg),
              decoration: BoxDecoration(color: Palette.primarySoft, borderRadius: BorderRadius.circular(Radii.card)),
              child: Row(
                children: [
                  const Icon(Icons.translate_rounded, color: Palette.primaryDark, size: 32),
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${CardLabels.noLithuanian.lt} ${speaks.lt}',
                          style: text.titleLarge?.copyWith(color: Palette.primaryDark, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          context.tr('${CardLabels.noLithuanian.en} ${speaks.en}'),
                          style: text.bodyMedium?.copyWith(color: Palette.inkMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Space.lg),
            if (card.name.isNotEmpty) _CardRow(label: CardLabels.name, value: card.name, big: true),
            _CardRow(label: CardLabels.blood, value: blood?.lt ?? CardLabels.notGiven.lt, sub: blood?.en),
            _CardRow(
              label: CardLabels.allergies,
              alert: card.hasAllergies,
              value: card.noKnownAllergies
                  ? CardLabels.noAllergies.lt
                  : allergyLt.isEmpty
                  ? CardLabels.notGiven.lt
                  : allergyLt,
              sub: card.hasAllergies
                  ? [
                      _terms(MedicalTerms.allergies, card.allergies, lt: false),
                      card.otherAllergies.original,
                    ].where((s) => s.isNotEmpty).join(', ')
                  : null,
              machine: !card.otherAllergies.isEmpty,
            ),
            _CardRow(
              label: CardLabels.conditions,
              value: [conditionLt, card.otherConditions.lt].where((s) => s.isNotEmpty).join(', '),
              sub: [
                _terms(MedicalTerms.conditions, card.conditions, lt: false),
                card.otherConditions.original,
              ].where((s) => s.isNotEmpty).join(', '),
              machine: !card.otherConditions.isEmpty,
            ),
            _FreeRow(label: CardLabels.medicines, value: card.medicines),
            _FreeRow(label: CardLabels.surgery, value: card.surgery),
            if (card.contactName.isNotEmpty || card.contactPhone.isNotEmpty)
              _CardRow(
                label: CardLabels.contact,
                value: [card.contactName, card.contactPhone].where((s) => s.isNotEmpty).join('\n'),
                big: true,
              ),
          ],
        ),
      ),
    );
  }
}

class _FreeRow extends StatelessWidget {
  const _FreeRow({required this.label, required this.value});

  final Phrase label;
  final FreeText value;

  @override
  Widget build(BuildContext context) {
    if (value.isEmpty) return const SizedBox.shrink();
    return _CardRow(
      label: label,
      value: value.lt.isEmpty ? value.original : value.lt,
      sub: value.lt.isEmpty ? null : value.original,
      machine: value.lt.isNotEmpty,
    );
  }
}

class _CardRow extends StatelessWidget {
  const _CardRow({
    required this.label,
    required this.value,
    this.sub,
    this.alert = false,
    this.machine = false,
    this.big = false,
  });

  final Phrase label;
  final String value;
  final String? sub;
  final bool alert;
  final bool machine;
  final bool big;

  @override
  Widget build(BuildContext context) {
    if (value.trim().isEmpty) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(bottom: Space.md),
      padding: const EdgeInsets.all(Space.lg),
      decoration: BoxDecoration(
        color: alert ? Palette.urgentSoft : Palette.background,
        borderRadius: BorderRadius.circular(Radii.tile),
        border: alert ? Border.all(color: Palette.urgent, width: 2) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (alert) ...[
                const Icon(Icons.warning_rounded, color: Palette.urgent, size: 20),
                const SizedBox(width: Space.xs),
              ],
              Expanded(
                child: Text(
                  '${label.lt.toUpperCase()} · ${context.tr(label.en)}',
                  style: text.labelMedium?.copyWith(
                    color: alert ? Palette.urgent : Palette.inkMuted,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              if (machine) MachineTag(CardLabels.machine.lt),
            ],
          ),
          const SizedBox(height: Space.sm),
          Text(
            value,
            style: (big ? text.headlineSmall : text.titleLarge)?.copyWith(
              color: alert ? Palette.urgent : Palette.ink,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (sub != null && sub!.isNotEmpty) ...[
            const SizedBox(height: Space.xs),
            Text(sub!, style: text.bodyMedium?.copyWith(color: Palette.inkMuted)),
          ],
        ],
      ),
    );
  }
}
