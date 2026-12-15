import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'stats_screen.dart';
import 'progress_screen.dart';
import '../ads/ad_service.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;

  final List<Widget> _screens = const [
    HomeScreen(),
    StatsScreen(),
    ProgressScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          if (index == _selectedIndex) return;
          setState(() => _selectedIndex = index);
          // Moving to Stats or Progress is a natural pause between tasks.
          // AdService enforces a long cooldown, so this is occasional.
          if (index != 0) AdService.maybeShowInterstitial();
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.checklist), label: 'Habits'),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Stats'),
          NavigationDestination(icon: Icon(Icons.table_chart), label: 'Progress'),
        ],
      ),
    );
  }
}