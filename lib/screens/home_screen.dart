import 'package:flutter/material.dart';

import '../services/app_scope.dart';
import '../theme.dart';
import 'diary_tab.dart';
import 'me_tab.dart';
import 'need_tab.dart';
import 'night_screen.dart';
import 'nurse_tab.dart';
import 'talk_tab.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  List<(IconData, IconData, String)> _destinations(BuildContext context) => [
    (
      Icons.pan_tool_alt_outlined,
      Icons.pan_tool_alt_rounded,
      context.tr('I need'),
    ),
    (Icons.mic_none_rounded, Icons.mic_rounded, context.tr('Talk')),
    (
      Icons.medical_services_outlined,
      Icons.medical_services_rounded,
      context.tr('Nurse'),
    ),
    (Icons.show_chart_rounded, Icons.insights_rounded, context.tr('Diary')),
    (Icons.person_outline_rounded, Icons.person_rounded, context.tr('Me')),
  ];

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    // Phone turned sideways: the tabs move to a side rail to save height.
    final wide = size.width > size.height && size.width >= 560;
    final body = AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      child: KeyedSubtree(
        key: ValueKey(_tab),
        child: switch (_tab) {
          0 => NeedTab(
            onNight: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const NightScreen())),
          ),
          1 => const TalkTab(),
          2 => const NurseTab(),
          3 => const DiaryTab(),
          _ => const MeTab(),
        },
      ),
    );
    final destinations = _destinations(context);
    if (wide) {
      return Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              NavigationRail(
                selectedIndex: _tab,
                onDestinationSelected: (i) => setState(() => _tab = i),
                labelType: NavigationRailLabelType.all,
                backgroundColor: Palette.surface,
                indicatorColor: Palette.primarySoft,
                indicatorShape: const StadiumBorder(),
                groupAlignment: 0,
                minWidth: 76,
                selectedIconTheme: const IconThemeData(
                  color: Palette.primaryDark,
                  size: 24,
                ),
                unselectedIconTheme: const IconThemeData(
                  color: Palette.inkMuted,
                  size: 24,
                ),
                selectedLabelTextStyle: const TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Palette.primaryDark,
                ),
                unselectedLabelTextStyle: const TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Palette.inkMuted,
                ),
                destinations: [
                  for (final (icon, selected, label) in destinations)
                    NavigationRailDestination(
                      icon: Icon(icon),
                      selectedIcon: Icon(selected),
                      label: Text(label),
                    ),
                ],
              ),
              Expanded(child: body),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      body: SafeArea(bottom: false, child: body),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          for (final (icon, selected, label) in destinations)
            NavigationDestination(
              icon: Icon(icon),
              selectedIcon: Icon(selected),
              label: label,
            ),
        ],
      ),
    );
  }
}
