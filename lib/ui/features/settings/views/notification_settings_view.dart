import 'package:flutter/material.dart';

import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/wheel_time_picker_sheet.dart';
import '../view_models/settings_view_model.dart';

/// Dedicated screen for daily reminder schedule, sound selection, and system checks.
class NotificationSettingsView extends StatefulWidget {
  const NotificationSettingsView({super.key, required this.viewModel});

  final SettingsViewModel viewModel;

  @override
  State<NotificationSettingsView> createState() =>
      _NotificationSettingsViewState();
}

class _NotificationSettingsViewState extends State<NotificationSettingsView>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.viewModel.refreshPermissionStatus();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.viewModel.refreshPermissionStatus();
    }
  }

  @override
  void dispose() {
    widget.viewModel.stopPreview();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _pickTime() async {
    final s = widget.viewModel.settings;
    final picked = await showWheelTimePicker(
      context,
      initialTime: TimeOfDay(hour: s.reminderHour, minute: s.reminderMinute),
    );
    if (picked == null || !mounted) return;
    await widget.viewModel.setReminderTime(picked);
    if (!mounted) return;
    AppToast.show(
      context,
      'Pengingat diatur ${widget.viewModel.reminderTimeLabel}',
    );
  }

  Future<void> _pickCustomAudio() async {
    try {
      final name = await widget.viewModel.pickAndUseCustomSound();
      if (name != null && mounted) {
        AppToast.show(context, 'Suara diganti ke $name');
      }
    } catch (_) {
      if (mounted) {
        AppToast.show(context, 'Gagal memilih file audio');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    return Scaffold(
      appBar: AppBar(title: const Text('Notifikasi')),
      body: ListenableBuilder(
        listenable: vm,
        builder: (context, _) {
          final s = vm.settings;
          final cs = Theme.of(context).colorScheme;
          final isCustom = s.hasValidCustomSound;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  // Schedule card
                  const _Label('Jadwal'),
                  Card(
                    child: Column(
                      children: [
                        SwitchListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 2,
                          ),
                          title: const Text(
                            'Pengingat harian',
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                          subtitle: const Text(
                            'Dilewati bila hari ini sudah ditandai',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          value: s.reminderEnabled,
                          onChanged: (enabled) async {
                            final warning = await vm.setReminderEnabled(
                              enabled,
                            );
                            if (!context.mounted) return;
                            AppToast.show(
                              context,
                              warning ??
                                  (enabled
                                      ? 'Pengingat aktif pukul ${vm.reminderTimeLabel}'
                                      : 'Pengingat dimatikan'),
                            );
                          },
                        ),
                        const Divider(indent: 16, endIndent: 16),
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 2,
                          ),
                          leading: const Icon(Icons.schedule_rounded),
                          title: const Text(
                            'Jam',
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: cs.primaryContainer,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              vm.reminderTimeLabel,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: cs.onPrimaryContainer,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                          onTap: _pickTime,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Sound card
                  const _Label('Suara'),
                  Card(
                    child: Column(
                      children: [
                        _SoundRow(
                          title: 'Bawaan aplikasi',
                          subtitle: 'Nada lembut default',
                          selected: !isCustom,
                          onTap: () async {
                            await vm.useDefaultSound();
                            if (!context.mounted) return;
                            AppToast.show(context, 'Suara bawaan dipilih');
                          },
                          onPreview: () async {
                            try {
                              await vm.previewDefaultSound();
                            } catch (_) {
                              if (context.mounted) {
                                AppToast.show(context, 'Gagal memutar suara');
                              }
                            }
                          },
                        ),
                        const Divider(indent: 16, endIndent: 16),
                        _SoundRow(
                          title: 'Audio dari HP',
                          subtitle: s.customSoundName ?? 'Belum dipilih',
                          selected: isCustom,
                          onTap: vm.isBusy ? null : _pickCustomAudio,
                          onPreview: s.customSoundUri == null
                              ? null
                              : () async {
                                  try {
                                    await vm.previewCustomSound();
                                  } catch (_) {
                                    if (context.mounted) {
                                      AppToast.show(
                                        context,
                                        'Gagal memutar audio',
                                      );
                                    }
                                  }
                                },
                        ),
                        const Divider(indent: 16, endIndent: 16),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                          child: Column(
                            children: [
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  onPressed: vm.isBusy
                                      ? null
                                      : _pickCustomAudio,
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 11,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  icon: vm.isBusy
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.folder_open_rounded,
                                          size: 18,
                                        ),
                                  label: Text(
                                    s.customSoundUri == null
                                        ? 'Pilih audio'
                                        : 'Ganti audio',
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton.tonalIcon(
                                  onPressed: () async {
                                    final err = await vm.sendTestNotification();
                                    if (!context.mounted) return;
                                    AppToast.show(
                                      context,
                                      err ?? 'Tes notifikasi dikirim',
                                    );
                                  },
                                  style: FilledButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 11,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.notifications_active_outlined,
                                    size: 18,
                                  ),
                                  label: const Text('Tes notifikasi'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // System permissions & battery
                  const _Label('Sistem'),
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                          ),
                          leading: Icon(
                            vm.notificationsAllowed
                                ? Icons.check_circle_outline_rounded
                                : Icons.error_outline_rounded,
                            color: vm.notificationsAllowed
                                ? cs.primary
                                : cs.error,
                          ),
                          title: const Text('Izin notifikasi'),
                          trailing: Text(
                            vm.notificationsAllowed ? 'Aktif' : 'Mati',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: vm.notificationsAllowed
                                  ? cs.primary
                                  : cs.error,
                            ),
                          ),
                          onTap: vm.openNotificationSettings,
                        ),
                        const Divider(indent: 16, endIndent: 16),
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                          ),
                          leading: Icon(
                            vm.batteryUnrestricted
                                ? Icons.battery_charging_full_rounded
                                : Icons.battery_saver_rounded,
                            color: vm.batteryUnrestricted
                                ? cs.primary
                                : cs.onSurfaceVariant,
                          ),
                          title: const Text('Optimasi baterai'),
                          subtitle: Text(
                            vm.batteryUnrestricted
                                ? 'Tidak dibatasi'
                                : 'Dibatasi (bisa tunda notif)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: cs.onSurfaceVariant,
                          ),
                          onTap: vm.openBatterySettings,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 6, bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _SoundRow extends StatelessWidget {
  const _SoundRow({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    required this.onPreview,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onPreview;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(14, 2, 8, 2),
      leading: Icon(
        selected
            ? Icons.radio_button_checked_rounded
            : Icons.radio_button_off_rounded,
        color: selected ? cs.primary : cs.onSurfaceVariant,
      ),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
      subtitle: Text(
        subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: onPreview != null
          ? IconButton(
              tooltip: 'Putar',
              onPressed: onPreview,
              icon: Icon(
                Icons.play_circle_outline_rounded,
                color: cs.primary,
              ),
            )
          : null,
      onTap: onTap,
    );
  }
}
