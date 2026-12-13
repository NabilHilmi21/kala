import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/theme/app_theme.dart';

/// Displays runtime permission health for notifications, exact alarms, and battery.
class PermissionHealthCard extends StatefulWidget {
  const PermissionHealthCard({
    super.key,
    this.statusLoader,
  });

  static const String notificationKey = 'notification';
  static const String exactAlarmKey = 'scheduleExactAlarm';
  static const String batteryOptimizationKey = 'ignoreBatteryOptimizations';

  final Future<Map<String, bool>> Function()? statusLoader;

  @override
  State<PermissionHealthCard> createState() => _PermissionHealthCardState();
}

class _PermissionHealthCardState extends State<PermissionHealthCard>
    with WidgetsBindingObserver {
  Map<String, bool> _statuses = const {
    PermissionHealthCard.notificationKey: false,
    PermissionHealthCard.exactAlarmKey: false,
    PermissionHealthCard.batteryOptimizationKey: false,
  };
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadStatuses();
  }

  @override
  void didUpdateWidget(covariant PermissionHealthCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.statusLoader != oldWidget.statusLoader) {
      _loadStatuses();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadStatuses();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _loadStatuses() async {
    final loader = widget.statusLoader ?? _defaultStatusLoader;
    final next = await loader();
    if (!mounted) return;
    setState(() {
      _statuses = next;
      _isLoading = false;
    });
  }

  static Future<Map<String, bool>> _defaultStatusLoader() async {
    final entries = await Future.wait([
      _isGrantedSafely(Permission.notification),
      _isGrantedSafely(Permission.scheduleExactAlarm),
      _isGrantedSafely(Permission.ignoreBatteryOptimizations),
    ]);
    return {
      PermissionHealthCard.notificationKey: entries[0],
      PermissionHealthCard.exactAlarmKey: entries[1],
      PermissionHealthCard.batteryOptimizationKey: entries[2],
    };
  }

  static Future<bool> _isGrantedSafely(Permission permission) async {
    try {
      final status = await permission.status;
      return status.isGranted;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } on UnsupportedError {
      return false;
    }
  }

  Future<void> _requestPermission(Permission permission) async {
    try {
      final status = await permission.request();
      if (status.isPermanentlyDenied || status.isRestricted) {
        await openAppSettings();
      }
    } on MissingPluginException {
      await _openSystemSettings();
    } on PlatformException {
      await _openSystemSettings();
    } on UnsupportedError {
      return;
    }
    await _loadStatuses();
  }

  Future<void> _openSystemSettings() async {
    try {
      await openAppSettings();
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    } on UnsupportedError {
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.kalaColors;
    final items = [
      _PermissionEntry(
        title: 'Izin Notifikasi',
        description: 'Menampilkan pengingat sebelum tenggat.',
        icon: Icons.notifications_outlined,
        granted: _statuses[PermissionHealthCard.notificationKey] ?? false,
        permission: Permission.notification,
      ),
      _PermissionEntry(
        title: 'Izin Alarm Akurat',
        description: 'Menjadwalkan alarm pada menit yang tepat.',
        icon: Icons.alarm_outlined,
        granted: _statuses[PermissionHealthCard.exactAlarmKey] ?? false,
        permission: Permission.scheduleExactAlarm,
      ),
      _PermissionEntry(
        title: 'Bebas Optimasi Baterai',
        description: 'Menjaga sinkronisasi latar belakang tetap aktif.',
        icon: Icons.battery_saver_outlined,
        granted: _statuses[PermissionHealthCard.batteryOptimizationKey] ?? false,
        permission: Permission.ignoreBatteryOptimizations,
      ),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Status Izin Perangkat',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: _openSystemSettings,
                  icon: const Icon(Icons.settings_outlined, size: 18),
                  label: const Text('Pengaturan'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Divider(),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              for (var i = 0; i < items.length; i++) ...[
                _PermissionRow(
                  entry: items[i],
                  colors: colors,
                  onRequest: () => _requestPermission(items[i].permission),
                ),
                if (i < items.length - 1) const Divider(),
              ],
          ],
        ),
      ),
    );
  }
}

class _PermissionEntry {
  const _PermissionEntry({
    required this.title,
    required this.description,
    required this.icon,
    required this.granted,
    required this.permission,
  });

  final String title;
  final String description;
  final IconData icon;
  final bool granted;
  final Permission permission;
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.entry,
    required this.colors,
    required this.onRequest,
  });

  final _PermissionEntry entry;
  final KalaSemanticColors colors;
  final VoidCallback onRequest;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColor = entry.granted ? colors.success : colors.upcoming;
    final statusSurface =
        entry.granted ? colors.successSurface : colors.upcomingSurface;
    final statusIcon = entry.granted
        ? Icons.check_circle_outline
        : Icons.warning_amber_rounded;
    final statusText = entry.granted ? 'Aktif' : 'Perlu Izin';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                entry.icon,
                size: 20,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.title,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      entry.description,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusSurface,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, size: 14, color: statusColor),
                    const SizedBox(width: 4),
                    Text(
                      statusText,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (!entry.granted) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton(
                onPressed: onRequest,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                ),
                child: const Text('Aktifkan'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
