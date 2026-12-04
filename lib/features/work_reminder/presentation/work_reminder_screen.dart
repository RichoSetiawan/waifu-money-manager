import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../bootstrap/providers.dart';
import '../../../platform/alarm/alarm_platform.dart';
import '../../characters/domain/character_models.dart';
import '../domain/work_reminder.dart';
import 'work_alarm_host.dart';

const _dayNames = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
const _dayLong = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
const _monthNames = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', //
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];

/// Settings for the work attendance alarm and this month's record.
class WorkReminderScreen extends ConsumerStatefulWidget {
  const WorkReminderScreen({super.key});

  @override
  ConsumerState<WorkReminderScreen> createState() => _WorkReminderScreenState();
}

class _WorkReminderScreenState extends ConsumerState<WorkReminderScreen> {
  AlarmPermissions? _perms;
  late final AppLifecycleListener _life;

  @override
  void initState() {
    super.initState();
    unawaited(_refreshPerms());
    // Coming back from the system settings: re-check permissions.
    _life = AppLifecycleListener(onResume: () => unawaited(_refreshPerms()));
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  Future<void> _refreshPerms() async {
    try {
      final p = await ref.read(alarmPlatformProvider).permissions();
      if (mounted) setState(() => _perms = p);
    } catch (_) {}
  }

  Future<void> _save(WorkReminderSettings s) => ref.read(workReminderRepositoryProvider).saveSettings(s);

  Future<void> _pickTime(WorkReminderSettings s, WorkAlarmKind kind) async {
    final current = kind == WorkAlarmKind.clockIn ? s.clockIn : s.clockOut;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
      helpText: kind == WorkAlarmKind.clockIn ? 'Jam masuk kantor' : 'Jam pulang kantor',
      builder: (context, child) =>
          MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true), child: child!),
    );
    if (t == null) return;
    final v = ClockTime(t.hour, t.minute);
    await _save(kind == WorkAlarmKind.clockIn ? s.copyWith(clockIn: v) : s.copyWith(clockOut: v));
  }

  Future<void> _test(WorkReminderSettings s, WorkAlarmKind kind) async {
    final platform = ref.read(alarmPlatformProvider);
    final text = await notificationText(ref, s, kind, DateTime.now());
    await platform.test(kind, const Duration(seconds: 5), text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(platform.ringsWhenClosed
          ? 'Alarm uji berbunyi dalam 5 detik. Coba kunci layar atau tutup aplikasinya.'
          : 'Alarm uji berbunyi dalam 5 detik.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(workReminderSettingsProvider);
    final month = ref.watch(attendanceThisMonthProvider).asData?.value ??
        AttendanceMonth(month: AttendanceMonth.keyOf(DateTime.now()));
    final chars = ref.watch(loadedCharactersProvider).asData?.value ?? const <LoadedCharacter>[];
    final platform = ref.watch(alarmPlatformProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Pengingat absen kerja')),
      body: settings.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => const Center(child: Text('Pengaturan tidak dapat dimuat.')),
        data: (s) => ListView(padding: const EdgeInsets.only(bottom: 32), children: [
          SwitchListTile(
            secondary: const Icon(Icons.alarm),
            title: const Text('Aktifkan pengingat'),
            subtitle: Text(platform.ringsWhenClosed
                ? 'Alarm berbunyi terus (atau bergetar saat HP senyap) sampai kamu menekan tombolnya.'
                : 'Di perangkat ini alarm hanya berbunyi selama aplikasi terbuka.'),
            value: s.enabled,
            onChanged: (v) async {
              await _save(s.copyWith(enabled: v));
              if (v && !(_perms?.notifications ?? true)) await platform.requestPermission('notifications');
            },
          ),
          if (s.enabled && _perms != null && !_perms!.all) _PermissionCard(perms: _perms!, platform: platform),
          if (s.enabled) _NextAlarm(settings: s),
          const _Header('Absen masuk'),
          SwitchListTile(
            title: const Text('Alarm absen masuk'),
            value: s.clockInEnabled,
            onChanged: (v) => _save(s.copyWith(clockInEnabled: v)),
          ),
          ListTile(
            enabled: s.clockInEnabled,
            leading: const Icon(Icons.login),
            title: const Text('Jam masuk kantor'),
            trailing: Text(s.clockIn.format(), style: Theme.of(context).textTheme.titleMedium),
            onTap: () => _pickTime(s, WorkAlarmKind.clockIn),
          ),
          ListTile(
            enabled: s.clockInEnabled,
            leading: const Icon(Icons.notifications_active_outlined),
            title: const Text('Alarm berbunyi'),
            subtitle: Text('Pukul ${s.alarmTime(WorkAlarmKind.clockIn).format()}'),
            trailing: DropdownButton<int>(
              value: s.leadMinutes,
              items: [
                for (final m in {...WorkReminderSettings.leadOptions, s.leadMinutes}.toList()..sort())
                  DropdownMenuItem(value: m, child: Text(m == 0 ? 'Tepat waktu' : '$m menit sebelum')),
              ],
              onChanged: s.clockInEnabled ? (v) => _save(s.copyWith(leadMinutes: v)) : null,
            ),
          ),
          const _Header('Absen pulang'),
          SwitchListTile(
            title: const Text('Alarm absen pulang'),
            value: s.clockOutEnabled,
            onChanged: (v) => _save(s.copyWith(clockOutEnabled: v)),
          ),
          ListTile(
            enabled: s.clockOutEnabled,
            leading: const Icon(Icons.logout),
            title: const Text('Jam pulang kantor'),
            trailing: Text(s.clockOut.format(), style: Theme.of(context).textTheme.titleMedium),
            onTap: () => _pickTime(s, WorkAlarmKind.clockOut),
          ),
          ListTile(
            enabled: s.clockOutEnabled,
            leading: const Icon(Icons.notifications_active_outlined),
            title: const Text('Alarm berbunyi'),
            subtitle: Text('Pukul ${s.alarmTime(WorkAlarmKind.clockOut).format()}'),
            trailing: DropdownButton<int>(
              value: s.outDelayMinutes,
              items: [
                for (final m in {...WorkReminderSettings.delayOptions, s.outDelayMinutes}.toList()..sort())
                  DropdownMenuItem(value: m, child: Text(m == 0 ? 'Tepat waktu' : '$m menit sesudah')),
              ],
              onChanged: s.clockOutEnabled ? (v) => _save(s.copyWith(outDelayMinutes: v)) : null,
            ),
          ),
          const _Header('Jadwal & karakter'),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Wrap(spacing: 6, runSpacing: 6, children: [
              for (var d = 1; d <= 7; d++)
                FilterChip(
                  label: Text(_dayNames[d - 1]),
                  selected: s.workdays.contains(d),
                  onSelected: (on) => _save(s.copyWith(workdays: on ? {...s.workdays, d} : ({...s.workdays}..remove(d)))),
                ),
            ]),
          ),
          ListTile(
            leading: const Icon(Icons.timer_outlined),
            title: const Text('Jeda antar dialog'),
            subtitle: const Text('Setelah satu kalimat selesai, karakter menunggu selama ini sebelum makin mendesak.'),
            trailing: DropdownButton<int>(
              value: s.stageSeconds,
              items: [
                for (final v in {...WorkReminderSettings.stageOptions, s.stageSeconds}.toList()..sort())
                  DropdownMenuItem(value: v, child: Text('$v detik')),
              ],
              onChanged: (v) => _save(s.copyWith(stageSeconds: v)),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.face_retouching_natural),
            title: const Text('Karakter pengingat'),
            trailing: DropdownButton<String?>(
              value: chars.any((c) => c.profile.key == s.characterKey) ? s.characterKey : null,
              items: [
                const DropdownMenuItem<String?>(value: null, child: Text('Bergantian')),
                for (final c in chars)
                  DropdownMenuItem<String?>(value: c.profile.key, child: Text(c.profile.displayName)),
              ],
              onChanged: (v) => _save(s.copyWith(characterKey: () => v)),
            ),
          ),
          _Header('Rekap ${_monthLabel(month.month)}'),
          _CounterTile(
            icon: Icons.schedule,
            title: 'Telat',
            value: month.late,
            warn: month.late >= s.lateSpThreshold,
            onChanged: (v) => ref.read(workReminderRepositoryProvider).saveMonth(month.copyWith(late: v)),
          ),
          _CounterTile(
            icon: Icons.event_busy,
            title: 'Tidak masuk',
            value: month.absent,
            warn: month.absent >= s.absentSpThreshold,
            onChanged: (v) => ref.read(workReminderRepositoryProvider).saveMonth(month.copyWith(absent: v)),
          ),
          _RiskBanner(month: month, settings: s),
          ListTile(
            leading: const Icon(Icons.gavel_outlined),
            title: const Text('Batas SP telat'),
            subtitle: const Text('Jumlah telat dalam sebulan yang membuat karakter khawatir soal SP.'),
            trailing: DropdownButton<int>(
              value: s.lateSpThreshold,
              items: [for (var i = 1; i <= 10; i++) DropdownMenuItem(value: i, child: Text('$i kali'))],
              onChanged: (v) => _save(s.copyWith(lateSpThreshold: v)),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.gavel_outlined),
            title: const Text('Batas SP tidak masuk'),
            trailing: DropdownButton<int>(
              value: s.absentSpThreshold,
              items: [for (var i = 1; i <= 10; i++) DropdownMenuItem(value: i, child: Text('$i kali'))],
              onChanged: (v) => _save(s.copyWith(absentSpThreshold: v)),
            ),
          ),
          const _Header('Coba'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.login),
                label: const Text('Uji alarm masuk'),
                onPressed: () => _test(s, WorkAlarmKind.clockIn),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.logout),
                label: const Text('Uji alarm pulang'),
                onPressed: () => _test(s, WorkAlarmKind.clockOut),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  static String _monthLabel(String key) {
    final parts = key.split('-');
    final m = int.tryParse(parts.last) ?? 1;
    return '${_monthNames[(m - 1).clamp(0, 11)]} ${parts.first}';
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
        child: Text(text,
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w700)),
      );
}

class _NextAlarm extends StatelessWidget {
  const _NextAlarm({required this.settings});
  final WorkReminderSettings settings;

  @override
  Widget build(BuildContext context) {
    final next = settings.nextAlarm(DateTime.now());
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      color: scheme.secondaryContainer,
      child: ListTile(
        leading: const Icon(Icons.alarm_on),
        title: Text(next == null
            ? 'Tidak ada alarm terjadwal'
            : 'Alarm berikutnya: ${_dayLong[next.$1.weekday - 1]} ${ClockTime(next.$1.hour, next.$1.minute).format()}'),
        subtitle: next == null ? const Text('Pilih minimal satu hari kerja.') : Text(next.$2.label),
      ),
    );
  }
}

class _PermissionCard extends StatelessWidget {
  const _PermissionCard({required this.perms, required this.platform});
  final AlarmPermissions perms;
  final AlarmPlatform platform;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget row(String title, String why, String which) => ListTile(
          dense: true,
          title: Text(title),
          subtitle: Text(why),
          trailing: FilledButton.tonal(onPressed: () => platform.requestPermission(which), child: const Text('Izinkan')),
        );
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      color: scheme.errorContainer,
      child: Column(children: [
        ListTile(
          leading: Icon(Icons.warning_amber, color: scheme.onErrorContainer),
          title: Text('Izin alarm belum lengkap', style: TextStyle(color: scheme.onErrorContainer)),
        ),
        if (!perms.notifications) row('Notifikasi', 'Agar alarm bisa berbunyi saat aplikasi tertutup.', 'notifications'),
        if (!perms.fullScreen) row('Tampil layar penuh', 'Agar karakter muncul di layar kunci.', 'full_screen'),
        if (!perms.exactAlarm) row('Alarm tepat waktu', 'Tanpa ini alarm bisa terlambat beberapa menit.', 'exact_alarm'),
      ]),
    );
  }
}

class _CounterTile extends StatelessWidget {
  const _CounterTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.warn,
    required this.onChanged,
  });
  final IconData icon;
  final String title;
  final int value;
  final bool warn;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: Icon(icon, color: warn ? scheme.error : null),
      title: Text(title),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(
          tooltip: 'Kurangi',
          icon: const Icon(Icons.remove_circle_outline),
          onPressed: value > 0 ? () => onChanged(value - 1) : null,
        ),
        SizedBox(
          width: 32,
          child: Text('$value',
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(color: warn ? scheme.error : null, fontWeight: FontWeight.w700)),
        ),
        IconButton(
          tooltip: 'Tambah',
          icon: const Icon(Icons.add_circle_outline),
          onPressed: value < 31 ? () => onChanged(value + 1) : null,
        ),
      ]),
    );
  }
}

class _RiskBanner extends StatelessWidget {
  const _RiskBanner({required this.month, required this.settings});
  final AttendanceMonth month;
  final WorkReminderSettings settings;

  @override
  Widget build(BuildContext context) {
    final risk = month.riskWith(settings);
    final scheme = Theme.of(context).colorScheme;
    final String text;
    if (risk.sp) {
      text = [
        if (risk.lateSp) 'Telat sudah ${month.late}× (batas ${settings.lateSpThreshold}).',
        if (risk.absentSp) 'Tidak masuk sudah ${month.absent}× (batas ${settings.absentSpThreshold}).',
        'Karakter akan jauh lebih khawatir soal SP.',
      ].join(' ');
    } else if (risk.any) {
      text = 'Karakter akan menyinggung catatan bulan ini saat mengingatkan.';
    } else {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
      child: Text(text, style: TextStyle(color: risk.sp ? scheme.error : scheme.onSurfaceVariant)),
    );
  }
}
