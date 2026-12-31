import 'package:flutter/material.dart';

import '../view_models/settings_view_model.dart';

class SettingsView extends StatefulWidget {
  const SettingsView({super.key, required this.viewModel});

  final SettingsViewModel viewModel;

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.refreshPermissionStatus();
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _pickTime() async {
    final current = widget.viewModel.settings;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: current.reminderHour,
        minute: current.reminderMinute,
      ),
      helpText: 'Pilih Jam Pengingat Harian',
      cancelText: 'Batal',
      confirmText: 'Simpan',
    );
    if (picked == null) return;
    await widget.viewModel.setReminderTime(picked);
    _showMessage(
      'Pengingat diatur ke pukul ${widget.viewModel.reminderTimeLabel}.',
    );
  }

  Future<void> _pickCustomAudio() async {
    try {
      final name = await widget.viewModel.pickAndUseCustomSound();
      if (name != null) {
        _showMessage('Suara notifikasi diganti ke "$name".');
      }
    } catch (e) {
      _showMessage('Gagal memilih file audio: $e');
    }
  }

  Future<void> _confirmClearAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus semua catatan?'),
        content: const Text(
          'Semua tanggal yang sudah ditandai dan streak akan dihapus permanen dari perangkat ini.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await widget.viewModel.clearAllLogs();
    _showMessage('Semua catatan berhasil dihapus.');
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final s = vm.settings;
        final colorScheme = Theme.of(context).colorScheme;
        final isCustom = s.hasValidCustomSound;

        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Text(
                'Pengaturan',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Atur tema, jadwal pengingat, dan suara notifikasi.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),

              // Theme section
              const _SectionLabel('Tampilan'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tema Aplikasi',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<ThemeMode>(
                          segments: const [
                            ButtonSegment(
                              value: ThemeMode.system,
                              label: Text('Sistem'),
                              icon: Icon(Icons.brightness_auto_rounded),
                            ),
                            ButtonSegment(
                              value: ThemeMode.light,
                              label: Text('Terang'),
                              icon: Icon(Icons.light_mode_rounded),
                            ),
                            ButtonSegment(
                              value: ThemeMode.dark,
                              label: Text('Gelap'),
                              icon: Icon(Icons.dark_mode_rounded),
                            ),
                          ],
                          selected: {s.themeMode},
                          onSelectionChanged: (selection) {
                            vm.setThemeMode(selection.first);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Reminder section
              const _SectionLabel('Pengingat Harian'),
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 4,
                      ),
                      title: const Text(
                        'Aktifkan Pengingat',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text(
                        'Muncul sebagai pop-up & di layar kunci. Otomatis dilewati bila hari ini sudah ditandai.',
                      ),
                      value: s.reminderEnabled,
                      onChanged: (value) async {
                        final warning = await vm.setReminderEnabled(value);
                        if (warning != null) {
                          _showMessage(warning);
                        } else if (value) {
                          _showMessage(
                            'Pengingat harian aktif pukul ${vm.reminderTimeLabel}.',
                          );
                        } else {
                          _showMessage('Pengingat harian dinonaktifkan.');
                        }
                      },
                    ),
                    const Divider(height: 1, indent: 18, endIndent: 18),
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 4,
                      ),
                      leading: const Icon(Icons.schedule_rounded),
                      title: const Text(
                        'Jam Pengingat',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        s.reminderEnabled
                            ? 'Setiap hari pukul ${vm.reminderTimeLabel}'
                            : 'Tersimpan pukul ${vm.reminderTimeLabel} (belum aktif)',
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          vm.reminderTimeLabel,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: colorScheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                      onTap: _pickTime,
                    ),
                    if (s.reminderEnabled &&
                        (!vm.notificationsAllowed ||
                            !vm.exactAlarmAllowed)) ...[
                      const Divider(height: 1, indent: 18, endIndent: 18),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
                        child: Row(
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              color: colorScheme.error,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                !vm.notificationsAllowed
                                    ? 'Izin notifikasi mati. Aktifkan agar pengingat muncul.'
                                    : 'Izin alarm tepat waktu belum aktif.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: colorScheme.error,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: vm.openNotificationSettings,
                              child: const Text('Buka'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Sound section
              const _SectionLabel('Suara Notifikasi'),
              Card(
                child: Column(
                  children: [
                    _SoundOptionTile(
                      icon: Icons.music_note_rounded,
                      title: 'Suara bawaan aplikasi',
                      subtitle: 'Nada lembut bawaan (default)',
                      selected: !isCustom,
                      onTap: () async {
                        await vm.useDefaultSound();
                        _showMessage('Menggunakan suara bawaan aplikasi.');
                      },
                      onPreview: () async {
                        try {
                          await vm.previewDefaultSound();
                        } catch (_) {
                          _showMessage('Tidak dapat memutar pratinjau suara.');
                        }
                      },
                    ),
                    const Divider(height: 1, indent: 18, endIndent: 18),
                    _SoundOptionTile(
                      icon: Icons.audio_file_rounded,
                      title: 'Pilih audio dari HP',
                      subtitle: s.customSoundName ?? 'Belum ada audio dipilih',
                      selected: isCustom,
                      onTap: vm.isBusy ? null : _pickCustomAudio,
                      onPreview: s.customSoundUri == null
                          ? null
                          : () async {
                              try {
                                await vm.previewCustomSound();
                              } catch (_) {
                                _showMessage(
                                  'Tidak dapat memutar file audio ini.',
                                );
                              }
                            },
                    ),
                    const Divider(height: 1, indent: 18, endIndent: 18),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: vm.isBusy ? null : _pickCustomAudio,
                              icon: vm.isBusy
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.folder_open_rounded),
                              label: Text(
                                s.customSoundUri == null
                                    ? 'Pilih File Audio'
                                    : 'Ganti File Audio',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton.tonalIcon(
                              onPressed: () async {
                                final error = await vm.sendTestNotification();
                                if (error != null) {
                                  _showMessage(error);
                                } else {
                                  _showMessage('Tes notifikasi dikirim.');
                                }
                              },
                              icon: const Icon(
                                Icons.notifications_active_outlined,
                              ),
                              label: const Text('Tes Notif'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Android reliability helpers
              const _SectionLabel('Keandalan & Data Offline'),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 2,
                      ),
                      leading: const Icon(Icons.notifications_outlined),
                      title: const Text('Pengaturan Notifikasi Sistem'),
                      subtitle: const Text(
                        'Atur pop-up, layar kunci, atau prioritas channel',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: vm.openNotificationSettings,
                    ),
                    const Divider(height: 1, indent: 18, endIndent: 18),
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 2,
                      ),
                      leading: const Icon(Icons.battery_saver_rounded),
                      title: const Text('Optimasi Baterai'),
                      subtitle: const Text(
                        'Nonaktifkan pembatasan bila pengingat sering terlambat',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: vm.openBatterySettings,
                    ),
                    const Divider(height: 1, indent: 18, endIndent: 18),
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 2,
                      ),
                      leading: Icon(
                        Icons.offline_pin_rounded,
                        color: colorScheme.primary,
                      ),
                      title: const Text('Penyimpanan Full Offline'),
                      subtitle: const Text(
                        'Seluruh data streak tersimpan lokal di database SQLite perangkat ini.',
                      ),
                    ),
                    const Divider(height: 1, indent: 18, endIndent: 18),
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 2,
                      ),
                      leading: Icon(
                        Icons.delete_outline_rounded,
                        color: colorScheme.error,
                      ),
                      title: Text(
                        'Hapus Semua Catatan',
                        style: TextStyle(color: colorScheme.error),
                      ),
                      onTap: _confirmClearAll,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.7,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _SoundOptionTile extends StatelessWidget {
  const _SoundOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    required this.onPreview,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onPreview;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
      leading: Icon(
        selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off,
        color: selected ? colorScheme.primary : colorScheme.onSurfaceVariant,
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      subtitle: Text(
        subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (onPreview != null)
            IconButton(
              tooltip: 'Dengar pratinjau',
              onPressed: onPreview,
              icon: Icon(Icons.play_circle_outline_rounded, color: colorScheme.primary),
            ),
          Icon(icon, size: 18, color: colorScheme.onSurfaceVariant),
          const SizedBox(width: 8),
        ],
      ),
      onTap: onTap,
    );
  }
}
