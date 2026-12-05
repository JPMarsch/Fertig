import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'demo.dart';
import 'screens/goals_screen.dart';
import 'screens/history_screen.dart';
import 'screens/priority_screen.dart';
import 'screens/week_screen.dart';
import 'state/app_state.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState();
  await state.load();
  if (const bool.fromEnvironment('DEMO')) seedDemo(state);
  runApp(FertigApp(state: state));
}

class FertigApp extends StatelessWidget {
  const FertigApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: state,
      child: MaterialApp(
        title: 'Fertig',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        home: const HomeShell(),
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _index = const int.fromEnvironment('TAB');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Beim Zurückkehren in die App neu zeichnen, damit ein Wochenwechsel
  // (Montag) sofort sichtbar wird und der Plan gesperrt ist.
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      WeekScreen(
        onOpenPriorities: () => setState(() => _index = 2),
        onOpenGoals: () => setState(() => _index = 1),
      ),
      const GoalsScreen(),
      const PriorityScreen(),
      const HistoryScreen(),
    ];
    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: KeyedSubtree(key: ValueKey(_index), child: pages[_index]),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.today_outlined), selectedIcon: Icon(Icons.today_rounded), label: 'Woche'),
          NavigationDestination(icon: Icon(Icons.flag_outlined), selectedIcon: Icon(Icons.flag_rounded), label: 'Ziele'),
          NavigationDestination(icon: Icon(Icons.swipe_outlined), selectedIcon: Icon(Icons.swipe_rounded), label: 'Prio'),
          NavigationDestination(icon: Icon(Icons.insights_outlined), selectedIcon: Icon(Icons.insights_rounded), label: 'Verlauf'),
        ],
      ),
    );
  }
}
