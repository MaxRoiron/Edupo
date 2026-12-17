import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'theme/app_theme.dart';
import 'theme/civic_theme.dart';
import 'widgets/civic_components.dart';
import 'screens/home_screen.dart';
import 'screens/programs_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/structure_screen.dart';
import 'game/screens/game_home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Draw behind the Android system bars; each screen tints them through
  // its SystemUiOverlayStyle.
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(const EdupoApp());
}

class EdupoApp extends StatefulWidget {
  const EdupoApp({super.key});
  @override
  State<EdupoApp> createState() => _EdupoAppState();
}

class _EdupoAppState extends State<EdupoApp> {
  static const _gameTab = 4;
  int _currentIndex = 0;
  late final List<Widget?> _pages = [_buildPage(0), null, null, null, null];

  void _selectPage(int index) {
    if (index == _currentIndex) return;
    HapticFeedback.selectionClick();
    setState(() {
      _currentIndex = index;
      _pages[index] ??= _buildPage(index);
    });
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Édupo',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.lightTheme,
    home: AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        // Jeu tab only: its navy desk draws under the floating pill, and
        // Flutter adds the bar height to MediaQuery.padding.bottom so the
        // game keeps its content above it. Other tabs share the shell's
        // paper colour, so no band shows there and they stay unchanged.
        extendBody: _currentIndex == _gameTab,
        backgroundColor: Civic.paper,
        body: IndexedStack(
          index: _currentIndex,
          children: List.generate(
            _pages.length,
            (index) => TickerMode(
              enabled: index == _currentIndex,
              child: _pages[index] ?? const SizedBox.shrink(),
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(40),
                    boxShadow: [
                      BoxShadow(
                        color: Civic.ink.withValues(alpha: .12),
                        blurRadius: 28,
                        offset: const Offset(0, 10),
                      ),
                      BoxShadow(
                        color: Civic.blue.withValues(alpha: .07),
                        blurRadius: 12,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(40),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                      child: Material(
                        color: Colors.white.withValues(alpha: .88),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(40),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: .95),
                              width: 1.5,
                            ),
                          ),
                          padding: const EdgeInsets.all(6),
                          child: Row(
                            children: [
                              _nav(
                                0,
                                Icons.home_rounded,
                                Icons.home_outlined,
                                'Lois',
                              ),
                              _nav(
                                1,
                                Icons.grid_view_rounded,
                                Icons.grid_view_outlined,
                                'Partis',
                              ),
                              _nav(
                                2,
                                Icons.account_balance_rounded,
                                Icons.account_balance_outlined,
                                'Structure',
                              ),
                              _nav(
                                3,
                                Icons.person_rounded,
                                Icons.person_outline_rounded,
                                'Compte',
                              ),
                              _nav(
                                _gameTab,
                                Icons.sports_esports_rounded,
                                Icons.sports_esports_outlined,
                                'Jeu',
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _nav(int index, IconData selectedIcon, IconData icon, String label) {
    final selected = _currentIndex == index;
    return Expanded(
      child: Semantics(
        label: label,
        button: true,
        selected: selected,
        child: Tooltip(
          message: label,
          excludeFromSemantics: true,
          child: CivicPress(
            radius: 32,
            onTap: () => _selectPage(index),
            child: SizedBox(
              height: 58,
              child: Center(
                child: AnimatedContainer(
                  duration: Civic.duration(context, true),
                  curve: Curves.easeOutCubic,
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: selected
                        ? const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Civic.blue, Color(0xFF6480FF)],
                          )
                        : null,
                    boxShadow: selected
                        ? [
                            BoxShadow(
                              color: Civic.blue.withValues(alpha: .24),
                              blurRadius: 13,
                              offset: const Offset(0, 5),
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: Civic.duration(context),
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: ScaleTransition(scale: animation, child: child),
                      ),
                      child: Icon(
                        selected ? selectedIcon : icon,
                        key: ValueKey(selected),
                        color: selected ? Colors.white : Civic.ink,
                        size: 26,
                        semanticLabel: null,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPage(int index) => switch (index) {
    0 => HomeScreen(onOpenAccount: () => _selectPage(3)),
    1 => const ProgramsScreen(),
    2 => const StructureScreen(),
    3 => const ProfileScreen(embedded: true),
    _gameTab => const GameHomeScreen(),
    _ => const HomeScreen(),
  };
}
