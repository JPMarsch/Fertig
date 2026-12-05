import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'screens/goals_screen.dart';
import 'screens/history_screen.dart';
import 'screens/plan_screen.dart';
import 'screens/week_screen.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState();
  await state.load();
  runApp(FertigApp(state: state));
}

class FertigApp extends StatelessWidget {
  const FertigApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    ThemeData theme(Brightness b) => ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E7D5B), brightness: b),
          useMaterial3: true,
        );
    return ChangeNotifierProvider.value(
      value: state,
      child: MaterialApp(
        title: 'Fertig',
        debugShowCheckedModeBanner: false,
        theme: theme(Brightness.light),
        darkTheme: theme(Brightness.dark),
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
  int _index = 0;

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
      WeekScreen(onOpenPlanning: () => setState(() => _index = 2)),
      const GoalsScreen(),
      const PlanScreen(),
      const HistoryScreen(),
    ];
    return Scaffold(
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.today), label: 'Woche'),
          NavigationDestination(icon: Icon(Icons.flag_outlined), label: 'Ziele'),
          NavigationDestination(icon: Icon(Icons.edit_calendar), label: 'Planen'),
          NavigationDestination(icon: Icon(Icons.insights), label: 'Verlauf'),
        ],
      ),
    );
  }
}
