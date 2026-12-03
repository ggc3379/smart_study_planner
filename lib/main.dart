import 'package:flutter/material.dart';
import 'models.dart';
import 'screens.dart';
import 'store.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SmartGroupPlannerApp());
}

class SmartGroupPlannerApp extends StatefulWidget {
  const SmartGroupPlannerApp({super.key});

  @override
  State<SmartGroupPlannerApp> createState() => _SmartGroupPlannerAppState();
}

class _SmartGroupPlannerAppState extends State<SmartGroupPlannerApp> {
  late final GroupPlannerStore store = GroupPlannerStore();

  @override
  void dispose() {
    store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: '스마트 그룹플래너',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: appPrimary),
      scaffoldBackgroundColor: appBg,
      appBarTheme: const AppBarTheme(backgroundColor: appBg, elevation: 0),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFDDE2EF)),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: appPrimary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
          padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 14),
        ),
      ),
    ),
    home: PlannerShell(store: store),
  );
}

class PlannerShell extends StatefulWidget {
  const PlannerShell({super.key, required this.store});
  final GroupPlannerStore store;

  @override
  State<PlannerShell> createState() => _PlannerShellState();
}

class _PlannerShellState extends State<PlannerShell> {
  int pageIndex = 0;

  Widget _page() {
    switch (pageIndex) {
      case 0: return HomeScreen(store: widget.store, goTo: _goTo);
      case 1: return PersonalScheduleScreen(store: widget.store);
      case 2: return GroupScreen(store: widget.store, goTo: _goTo);
      default: return RecommendScreen(store: widget.store);
    }
  }

  void _goTo(int page) => setState(() => pageIndex = page);

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    final wide = constraints.maxWidth >= 860;
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, child) => Scaffold(
        bottomNavigationBar: wide ? null : NavigationBar(
          height: 72,
          selectedIndex: pageIndex,
          onDestinationSelected: _goTo,
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: '홈'),
            NavigationDestination(icon: Icon(Icons.event_note_outlined), selectedIcon: Icon(Icons.event_note_rounded), label: '내 일정'),
            NavigationDestination(icon: Icon(Icons.groups_outlined), selectedIcon: Icon(Icons.groups_rounded), label: '그룹'),
            NavigationDestination(icon: Icon(Icons.auto_awesome_outlined), selectedIcon: Icon(Icons.auto_awesome_rounded), label: '추천'),
          ],
        ),
        body: SafeArea(child: Row(children: [
          if (wide) ...[
            NavigationRail(
              backgroundColor: Colors.white,
              extended: constraints.maxWidth >= 1130,
              selectedIndex: pageIndex,
              labelType: constraints.maxWidth >= 1130 ? NavigationRailLabelType.none : NavigationRailLabelType.all,
              onDestinationSelected: _goTo,
              leading: const Padding(
                padding: EdgeInsets.symmetric(vertical: 22),
                child: Icon(Icons.hub_rounded, color: appPrimary, size: 29),
              ),
              destinations: const [
                NavigationRailDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: Text('홈')),
                NavigationRailDestination(icon: Icon(Icons.event_note_outlined), selectedIcon: Icon(Icons.event_note_rounded), label: Text('내 일정')),
                NavigationRailDestination(icon: Icon(Icons.groups_outlined), selectedIcon: Icon(Icons.groups_rounded), label: Text('그룹')),
                NavigationRailDestination(icon: Icon(Icons.auto_awesome_outlined), selectedIcon: Icon(Icons.auto_awesome_rounded), label: Text('시간 추천')),
              ],
            ),
            const VerticalDivider(width: 1),
          ],
          Expanded(child: Center(child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1050),
            child: _page(),
          ))),
        ])),
      ),
    );
  });
}
