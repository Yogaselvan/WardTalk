import 'package:flutter/material.dart';

import '../data/medical.dart';
import '../services/app_scope.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'history_tab.dart';
import 'language_sheet.dart';
import 'medical_card_screen.dart';
import 'night_screen.dart';
import 'scan_screen.dart';

/// The patient's own things: medical card, documents, history, settings.
class MeTab extends StatelessWidget {
  const MeTab({super.key});

  void _push(BuildContext context, Widget page) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.only(bottom: Space.xl),
      children: [
        TabHeader(context.tr('Me'), subtitle: context.tr('Everything here stays on this phone')),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.lg),
          child: ListenableBuilder(
            listenable: scope.card,
            builder: (context, _) => _CardPreview(
              onShow: () => _push(context, const ShowCardScreen()),
              onEdit: () => _push(context, const EditCardScreen()),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.lg, Space.xl, Space.lg, 0),
          child: SectionTitle(context.tr('Tools')),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.lg),
          child: Column(
            children: [
              ActionRow(
                icon: Icons.document_scanner_rounded,
                title: context.tr('Scan a document'),
                subtitle: context.tr('Read Lithuanian letters and prescriptions'),
                onTap: () => _push(context, const ScanScreen()),
              ),
              const SizedBox(height: Space.sm),
              ListenableBuilder(
                listenable: scope.documents,
                builder: (context, _) => ActionRow(
                  icon: Icons.folder_rounded,
                  title: context.tr('Saved documents'),
                  subtitle: scope.documents.documents.isEmpty
                      ? context.tr('None yet')
                      : '${scope.documents.documents.length} ${context.tr('saved')}',
                  onTap: () => _push(context, const DocumentsScreen()),
                ),
              ),
              const SizedBox(height: Space.sm),
              ActionRow(
                icon: Icons.dark_mode_rounded,
                color: const Color(0xFF7A5200),
                soft: const Color(0xFFFFF1D6),
                title: context.tr('Night mode'),
                subtitle: context.tr('Dark screen and a “Please come” signal'),
                onTap: () => _push(context, const NightScreen()),
              ),
              const SizedBox(height: Space.sm),
              ActionRow(
                icon: Icons.forum_rounded,
                color: Palette.nurse,
                soft: Palette.nurseSoft,
                title: context.tr('History'),
                subtitle: context.tr('Everything you and your nurse said'),
                onTap: () => _push(
                  context,
                  Scaffold(
                    appBar: AppBar(),
                    body: const SafeArea(top: false, child: HistoryTab()),
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.lg, Space.xl, Space.lg, 0),
          child: SectionTitle(context.tr('Settings')),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ActionRow(
                icon: Icons.language_rounded,
                title: context.tr('Language'),
                subtitle: scope.localizer.language.nativeName,
                onTap: () => showLanguageSheet(context),
              ),
              const SizedBox(height: Space.sm),
              ListenableBuilder(
                listenable: scope.speech,
                builder: (context, _) => Panel(
                  padding: const EdgeInsets.fromLTRB(Space.lg, Space.xs, Space.sm, Space.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: scope.speech.enabled,
                        onChanged: scope.speech.setEnabled,
                        title: Text(
                          context.tr('Speak aloud in Lithuanian'),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(context.tr('The phone reads the message to the nurse')),
                      ),
                      _VoiceStatus(available: scope.speech.lithuanianAvailable),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: Space.xl),
              Row(
                children: [
                  const LtFlag(),
                  const SizedBox(width: Space.sm),
                  Text('WardTalk', style: text.titleMedium),
                ],
              ),
              const SizedBox(height: Space.xs),
              Text(
                context.tr(
                  'Ready-made phrases for talking with hospital nurses in Lithuanian. Works offline and keeps '
                  'everything on your phone. It does not replace an interpreter or medical advice.',
                ),
                style: text.bodySmall?.copyWith(color: Palette.inkMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CardPreview extends StatelessWidget {
  const _CardPreview({required this.onShow, required this.onEdit});

  final VoidCallback onShow;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final card = AppScope.of(context).card.card;
    final text = Theme.of(context).textTheme;
    final blood = MedicalTerms.find(MedicalTerms.bloodTypes, card.bloodType);
    final allergies = [
      for (final t in MedicalTerms.allergies)
        if (card.allergies.contains(t.id)) context.tr(t.en),
      if (!card.otherAllergies.isEmpty) card.otherAllergies.original,
    ];

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.card),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Palette.primary, Palette.primaryDark],
        ),
        boxShadow: const [BoxShadow(color: Color(0x330E7490), blurRadius: 20, offset: Offset(0, 8))],
      ),
      padding: const EdgeInsets.all(Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.badge_rounded, color: Colors.white),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Text(
                  context.tr('My medical card'),
                  style: const TextStyle(color: Color(0xE6FFFFFF), fontWeight: FontWeight.w700),
                ),
              ),
              const LtFlag(width: 20),
            ],
          ),
          const SizedBox(height: Space.md),
          if (card.isEmpty) ...[
            Text(
              context.tr('Add allergies, medicines and an emergency contact'),
              style: text.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: Space.xs),
            Text(
              context.tr('Staff can read it in Lithuanian in seconds.'),
              style: const TextStyle(color: Color(0xE6FFFFFF)),
            ),
            const SizedBox(height: Space.lg),
            FilledButton.icon(
              onPressed: onEdit,
              style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Palette.primaryDark),
              icon: const Icon(Icons.add_rounded),
              label: Text(context.tr('Create my card')),
            ),
          ] else ...[
            Text(
              card.name.isEmpty ? context.tr('Medical card') : card.name,
              style: text.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: Space.sm),
            Wrap(
              spacing: Space.sm,
              runSpacing: Space.sm,
              children: [
                if (blood != null) _Chip(icon: Icons.bloodtype_rounded, label: blood.en),
                if (card.noKnownAllergies) _Chip(icon: Icons.check_rounded, label: context.tr('No known allergies')),
                if (allergies.isNotEmpty) _Chip(icon: Icons.warning_rounded, label: allergies.join(', '), alert: true),
              ],
            ),
            const SizedBox(height: Space.lg),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onShow,
                    style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Palette.primaryDark),
                    icon: const Icon(Icons.visibility_rounded),
                    label: Text(context.tr('Show to staff')),
                  ),
                ),
                const SizedBox(width: Space.sm),
                OutlinedButton(
                  onPressed: onEdit,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Color(0x99FFFFFF)),
                    minimumSize: const Size(56, 56),
                  ),
                  child: Text(context.tr('Edit')),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.label, this.alert = false});

  final IconData icon;
  final String label;
  final bool alert;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: alert ? Palette.urgentSoft : Colors.white.withValues(alpha: 0.18),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: alert ? Palette.urgent : Colors.white),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: alert ? Palette.urgent : Colors.white),
          ),
        ),
      ],
    ),
  );
}

class _VoiceStatus extends StatelessWidget {
  const _VoiceStatus({required this.available});

  final bool? available;

  @override
  Widget build(BuildContext context) {
    final missing = available == false;
    return Container(
      padding: const EdgeInsets.all(Space.md),
      margin: const EdgeInsets.only(right: Space.sm),
      decoration: BoxDecoration(
        color: missing ? const Color(0xFFFFF4E5) : Palette.nurseSoft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            missing ? Icons.warning_amber_rounded : Icons.record_voice_over_rounded,
            color: missing ? const Color(0xFFB45309) : Palette.nurse,
          ),
          const SizedBox(width: Space.md),
          Expanded(
            child: Text(
              context.tr(
                available == null
                    ? 'Checking for a Lithuanian voice…'
                    : available!
                    ? 'Lithuanian voice is ready.'
                    : 'No Lithuanian voice on this phone. Messages are still shown on screen. '
                          'To add one: Settings › Accessibility › Text-to-speech › install Lithuanian.',
              ),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
