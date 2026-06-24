import 'package:flutter/material.dart';

import '../../core/constants/app_config.dart';
import '../../core/services/sync_service.dart';
import '../home/home_view.dart';
import '../results/results_view.dart';
import '../settings/settings_view.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => MainShellState();
}

class MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _currentIndex = 0;
  final _resultsKey = GlobalKey<ResultsViewState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (AppConfig.cloudSyncEnabled) {
      SyncService.instance.syncPendingMeasurements();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && AppConfig.cloudSyncEnabled) {
      SyncService.instance.syncPendingMeasurements();
    }
  }

  void switchToTab(int index) {
    setState(() => _currentIndex = index);
  }

  void refreshResults() {
    _resultsKey.currentState?.refresh();
    setState(() => _currentIndex = 1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          HomeView(onMeasurementSaved: refreshResults),
          ResultsView(key: _resultsKey),
          const SettingsView(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.camera_alt_outlined),
            label: '测量',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart_outlined),
            label: '结果',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings_outlined),
            label: '设置',
          ),
        ],
      ),
    );
  }
}
