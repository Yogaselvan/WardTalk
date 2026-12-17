import 'package:flutter/material.dart';

import '../services/app_scope.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'language_sheet.dart';

/// Three short steps shown on first launch.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  final _pages = PageController();
  int _page = 0;

  static const _steps = [
    (
      Icons.pan_tool_alt_rounded,
      Palette.primary,
      Palette.primarySoft,
      'Tap what you need',
      'Pain, water, the toilet, help to move — big buttons, no typing.',
    ),
    (
      Icons.visibility_rounded,
      Color(0xFFC2410C),
      Color(0xFFFFEDE3),
      'Show your nurse',
      'The phone shows it in big Lithuanian text and says it aloud.',
    ),
    (
      Icons.forum_rounded,
      Palette.nurse,
      Palette.nurseSoft,
      'The nurse taps a reply',
      'You see the answer in your language. Nobody waits for a translator.',
    ),
  ];

  void _next() {
    if (_page == _steps.length - 1) {
      widget.onDone();
      return;
    }
    _pages.nextPage(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final size = MediaQuery.sizeOf(context);
    final wide = size.width > size.height && size.width >= 560;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.lg,
                Space.md,
                Space.sm,
                0,
              ),
              child: Row(
                children: [
                  const LtFlag(width: 26),
                  const SizedBox(width: Space.sm),
                  Text(
                    'WardTalk',
                    style: text.titleLarge?.copyWith(
                      color: Palette.primaryDark,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: widget.onDone,
                    child: Text(context.tr('Skip')),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pages,
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  for (final (icon, color, soft, title, body) in _steps)
                    Center(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.symmetric(
                          horizontal: Space.xxl,
                          vertical: wide ? Space.md : Space.xxl,
                        ),
                        child: wide
                            // Sideways: picture on the left, words on the right.
                            ? Row(
                                children: [
                                  Container(
                                    width: 120,
                                    height: 120,
                                    decoration: BoxDecoration(
                                      color: soft,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(icon, size: 60, color: color),
                                  ),
                                  const SizedBox(width: Space.xxl),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          context.tr(title),
                                          style: text.headlineSmall?.copyWith(
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                        const SizedBox(height: Space.sm),
                                        Text(
                                          context.tr(body),
                                          style: text.titleMedium?.copyWith(
                                            color: Palette.inkMuted,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              )
                            : Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 180,
                                    height: 180,
                                    decoration: BoxDecoration(
                                      color: soft,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(icon, size: 88, color: color),
                                  ),
                                  const SizedBox(height: 40),
                                  Text(
                                    context.tr(title),
                                    textAlign: TextAlign.center,
                                    style: text.headlineMedium?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: Space.md),
                                  Text(
                                    context.tr(body),
                                    textAlign: TextAlign.center,
                                    style: text.titleMedium?.copyWith(
                                      color: Palette.inkMuted,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                ],
              ),
            ),
            if (wide)
              // Sideways: dots, language and Next share one row.
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Space.lg,
                  0,
                  Space.lg,
                  Space.md,
                ),
                child: Row(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < _steps.length; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            width: i == _page ? 28 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: i == _page
                                  ? Palette.primary
                                  : Palette.outline,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                      ],
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () => showLanguageSheet(context),
                      icon: const Icon(Icons.language_rounded),
                      label: Text(
                        '${AppScope.of(context).localizer.language.nativeName} · ${context.tr('Change language')}',
                      ),
                    ),
                    const SizedBox(width: Space.sm),
                    FilledButton(
                      onPressed: _next,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(160, 52),
                      ),
                      child: Text(
                        context.tr(
                          _page == _steps.length - 1 ? 'Start' : 'Next',
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _steps.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == _page ? 28 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _page ? Palette.primary : Palette.outline,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: Space.md),
              // Choosing a language first, so the rest is readable.
              TextButton.icon(
                onPressed: () => showLanguageSheet(context),
                icon: const Icon(Icons.language_rounded),
                label: Text(
                  '${AppScope.of(context).localizer.language.nativeName} · ${context.tr('Change language')}',
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Space.lg,
                  0,
                  Space.lg,
                  Space.lg,
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _next,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(60),
                    ),
                    child: Text(
                      context.tr(_page == _steps.length - 1 ? 'Start' : 'Next'),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
