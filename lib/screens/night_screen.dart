import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../data/medical.dart';
import '../data/phrases.dart';
import '../services/app_scope.dart';
import '../services/conversation.dart';
import '../theme.dart';
import 'pain_screen.dart';
import 'show_screen.dart';

/// Dark colours that won't dazzle you or wake the ward at night.
abstract final class NightPalette {
  static const background = Color(0xFF071A21);
  static const surface = Color(0xFF0F2A33);
  static const outline = Color(0xFF1E3D47);
  static const ink = Color(0xFFE3EEF2);
  static const inkMuted = Color(0xFF9FB6BF);
  static const amber = Color(0xFFF5B342);
}

/// A dark, simplified screen with only what you need at night.
class NightScreen extends StatelessWidget {
  const NightScreen({super.key});

  Need _need(String id) => Phrases.needs.firstWhere((n) => n.id == id);

  void _show(BuildContext context, Phrase phrase, Need need) =>
      Navigator.of(context)
          .push(conversationRoute(ShowScreen(phrase: phrase, replies: ShowScreen.repliesFor(need.replies))));

  @override
  Widget build(BuildContext context) {
    final toilet = _need('toilet');
    final water = _need('water');
    final sick = _need('sick');
    final sleep = _need('sleep');
    final tiles = [
      (
        Icons.healing_rounded,
        'Pain',
        () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PainScreen())),
      ),
      (
        toilet.icon,
        'Bedpan',
        () => _show(
          context,
          toilet.options.firstWhere((o) => o.lt.contains('basono'), orElse: () => toilet.options.first),
          toilet,
        ),
      ),
      (water.icon, water.label, () => _show(context, water.options.first, water)),
      (sick.icon, sick.label, () => _show(context, sick.options.first, sick)),
      (sleep.icon, sleep.label, () => _show(context, sleep.options.first, sleep)),
      (
        Icons.emergency_rounded,
        'Call a doctor now',
        () => _show(context, Phrases.urgent.options.first, Phrases.urgent),
      ),
    ];
    return Theme(
      data: ThemeData(
        brightness: Brightness.dark,
        colorSchemeSeed: Palette.primary,
        useMaterial3: true,
        // Light status-bar icons on the dark background.
        appBarTheme: const AppBarTheme(systemOverlayStyle: SystemUiOverlayStyle.light),
      ),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: NightPalette.background,
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(Space.sm, Space.sm, Space.lg, 0),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: context.tr('Close'),
                        iconSize: 28,
                        color: NightPalette.inkMuted,
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                      const SizedBox(width: Space.xs),
                      const Icon(Icons.dark_mode_rounded, color: NightPalette.amber),
                      const SizedBox(width: Space.sm),
                      Expanded(
                        child: Text(
                          context.tr('Night mode'),
                          style: const TextStyle(color: NightPalette.ink, fontSize: 20, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  // Two columns upright, three when the phone is turned.
                  child: GridView.extent(
                    padding: const EdgeInsets.all(Space.lg),
                    maxCrossAxisExtent: 260,
                    mainAxisSpacing: Space.md,
                    crossAxisSpacing: Space.md,
                    childAspectRatio: 1.25,
                    children: [
                      for (final (icon, label, onTap) in tiles)
                        _NightTile(
                          icon: icon,
                          label: context.tr(label),
                          onTap: onTap,
                          urgent: icon == Icons.emergency_rounded,
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.lg),
                  child: _PleaseComeButton(
                    onTap: () =>
                        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PleaseComeScreen())),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NightTile extends StatelessWidget {
  const _NightTile({required this.icon, required this.label, required this.onTap, this.urgent = false});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool urgent;

  @override
  Widget build(BuildContext context) => Material(
    color: urgent ? const Color(0xFF4A1519) : NightPalette.surface,
    borderRadius: BorderRadius.circular(Radii.tile),
    child: InkWell(
      borderRadius: BorderRadius.circular(Radii.tile),
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: urgent ? const Color(0xFFFF9A9A) : NightPalette.ink, size: 34),
            const Spacer(),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: NightPalette.ink, fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    ),
  );
}

class _PleaseComeButton extends StatelessWidget {
  const _PleaseComeButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: NightPalette.amber,
    borderRadius: BorderRadius.circular(Radii.tile),
    child: InkWell(
      borderRadius: BorderRadius.circular(Radii.tile),
      onTap: () {
        HapticFeedback.heavyImpact();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.lg),
        child: Row(
          children: [
            const Icon(Icons.notifications_active_rounded, color: NightPalette.background, size: 34),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('Please come'),
                    style: const TextStyle(color: NightPalette.background, fontSize: 22, fontWeight: FontWeight.w900),
                  ),
                  Text(
                    context.tr('Flashes the screen so a nurse at the door can see it'),
                    style: const TextStyle(color: Color(0xCC071A21), fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The whole screen pulses slowly (well under 3 flashes a second) with a
/// huge "Please come" in Lithuanian, so a nurse passing the door sees it.
class PleaseComeScreen extends StatefulWidget {
  const PleaseComeScreen({super.key});

  @override
  State<PleaseComeScreen> createState() => _PleaseComeScreenState();
}

class _PleaseComeScreenState extends State<PleaseComeScreen> with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  Timer? _buzz;
  int _buzzes = 0;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable().catchError((_) {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final scope = AppScope.of(context);
      scope.conversation.add(Speaker.patient, NightPhrases.pleaseCome);
      scope.speech.speakLithuanian(NightPhrases.pleaseCome.lt);
      final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (!reduceMotion) _pulse.repeat(reverse: true);
    });
    // A gentle buzz now and then, for 30 seconds.
    _buzz = Timer.periodic(const Duration(milliseconds: 1500), (t) {
      HapticFeedback.heavyImpact();
      if (++_buzzes >= 20) t.cancel();
    });
  }

  @override
  void dispose() {
    _buzz?.cancel();
    _pulse.dispose();
    WakelockPlus.disable().catchError((_) {});
    super.dispose();
  }

  void _nurseHere() {
    AppScope.of(context).speech.stop();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _pulse,
    builder: (context, _) {
      final t = Curves.easeInOut.transform(_pulse.value);
      final background = Color.lerp(NightPalette.amber, Colors.white, t)!;
      return Scaffold(
        backgroundColor: background,
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.all(MediaQuery.sizeOf(context).height < 500 ? Space.lg : Space.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Scales down to fit, upright or sideways.
                Expanded(
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.notifications_active_rounded, size: 96, color: NightPalette.background),
                          const SizedBox(height: Space.xl),
                          Text(
                            NightPhrases.pleaseCome.lt.replaceAll('.', ''),
                            style: const TextStyle(
                              fontSize: 64,
                              fontWeight: FontWeight.w900,
                              color: NightPalette.background,
                              height: 1.05,
                            ),
                          ),
                          const SizedBox(height: Space.md),
                          Text(
                            context.tr('Please come'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Color(0xCC071A21)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: Space.md),
                FilledButton.icon(
                  onPressed: _nurseHere,
                  style: FilledButton.styleFrom(
                    backgroundColor: NightPalette.background,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(64),
                  ),
                  icon: const Icon(Icons.check_rounded),
                  label: Text('${NightPhrases.nurseHere.lt} · ${context.tr(NightPhrases.nurseHere.en)}'),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
