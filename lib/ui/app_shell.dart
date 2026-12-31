import 'package:flutter/material.dart';

import '../data/repositories/daily_log_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/services/audio_picker_service.dart';
import '../data/services/notification_service.dart';
import 'core/utils/date_key.dart';
import 'features/checkin/view_models/checkin_view_model.dart';
import 'features/checkin/views/checkin_view.dart';
import 'features/dashboard/view_models/dashboard_view_model.dart';
import 'features/dashboard/views/dashboard_view.dart';
import 'features/settings/view_models/settings_view_model.dart';
import 'features/settings/views/notification_settings_view.dart';
import 'features/settings/views/settings_view.dart';

/// Root 3-tab navigation shell (`Dashboard`, `Catat`, `Pengaturan`).
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.logRepository,
    required this.settingsRepository,
    required this.notificationService,
    required this.audioService,
    this.tabRequestNotifier,
  });

  final DailyLogRepository logRepository;
  final SettingsRepository settingsRepository;
  final NotificationService notificationService;
  final AudioPickerService audioService;
  final ValueNotifier<int>? tabRequestNotifier;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  int _currentIndex = 0;
  late String _lastKnownToday;

  late final DashboardViewModel _dashboardVm;
  late final CheckinViewModel _checkinVm;
  late final SettingsViewModel _settingsVm;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lastKnownToday = DateKey.today();

    _dashboardVm = DashboardViewModel(
      logRepository: widget.logRepository,
      settingsRepository: widget.settingsRepository,
      notificationService: widget.notificationService,
    );
    _checkinVm = CheckinViewModel(
      logRepository: widget.logRepository,
      settingsRepository: widget.settingsRepository,
      notificationService: widget.notificationService,
    );
    _settingsVm = SettingsViewModel(
      settingsRepository: widget.settingsRepository,
      logRepository: widget.logRepository,
      notificationService: widget.notificationService,
      audioService: widget.audioService,
    );

    widget.tabRequestNotifier?.addListener(_handleExternalTabRequest);
  }

  void _handleExternalTabRequest() {
    final target = widget.tabRequestNotifier?.value;
    if (target == null || target == _currentIndex) return;
    if (!mounted) return;
    setState(() {
      _currentIndex = target.clamp(0, 2);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final today = DateKey.today();
      if (today != _lastKnownToday) {
        _lastKnownToday = today;
        widget.logRepository.notifyDayChanged();
      }
      _settingsVm.refreshPermissionStatus();
      widget.notificationService.syncSchedule(
        widget.settingsRepository.settings,
        todayPassed: widget.logRepository.isPassed(today),
      );
    }
  }

  void _selectTab(int index) {
    if (index != 2) {
      widget.audioService.stopPreview();
    }
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  void dispose() {
    widget.tabRequestNotifier?.removeListener(_handleExternalTabRequest);
    WidgetsBinding.instance.removeObserver(this);
    _dashboardVm.dispose();
    _checkinVm.dispose();
    _settingsVm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          DashboardView(
            viewModel: _dashboardVm,
            onOpenCheckin: () => _selectTab(1),
            onOpenSettings: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      NotificationSettingsView(viewModel: _settingsVm),
                ),
              );
            },
          ),
          CheckinView(viewModel: _checkinVm),
          SettingsView(viewModel: _settingsVm),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _selectTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: 'Catat',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Pengaturan',
          ),
        ],
      ),
    );
  }
}
