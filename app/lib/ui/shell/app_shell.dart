import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_theme.dart';
import '../controls/controls_view.dart';
import '../core/widgets/dotted_paper.dart';
import '../greenhouse/greenhouse_view.dart';
import '../history/history_view.dart';
import '../history/history_view_model.dart';
import '../settings/settings_view.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  static const _historyIndex = 2;

  static const _destinations = [
    NavigationDestination(
      icon: Icon(Icons.eco_outlined),
      selectedIcon: Icon(Icons.eco),
      label: 'Estufa',
    ),
    NavigationDestination(
      icon: Icon(Icons.tune_outlined),
      selectedIcon: Icon(Icons.tune),
      label: 'Controles',
    ),
    NavigationDestination(
      icon: Icon(Icons.insert_chart_outlined),
      selectedIcon: Icon(Icons.insert_chart),
      label: 'Histórico',
    ),
    NavigationDestination(
      icon: Icon(Icons.settings_outlined),
      selectedIcon: Icon(Icons.settings),
      label: 'Ajustes',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack mantém o estado de cada aba ao trocar
      body: DottedPaper(
        color: AppColors.paper,
        dotColor: AppColors.paperDot,
        child: IndexedStack(
          index: _selectedIndex,
          children: const [
            GreenhouseView(),
            ControlsView(),
            HistoryView(),
            SettingsView(),
          ],
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.navigationBorder)),
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) {
            setState(() => _selectedIndex = index);
            if (index == _historyIndex) {
              context.read<HistoryViewModel>().loadIfStale();
            }
          },
          destinations: _destinations,
        ),
      ),
    );
  }
}
