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
    final colors = theme.colorScheme;
    final semantics = context.kalaColors;
    final items = [
      _PermissionEntry(
        title: 'Notifikasi',
        icon: Icons.notifications_outlined,
        granted: _statuses[PermissionHealthCard.notificationKey] ?? false,
        permission: Permission.notification,
      ),
      _PermissionEntry(
        title: 'Alarm tepat waktu',
        icon: Icons.alarm_outlined,
        granted: _statuses[PermissionHealthCard.exactAlarmKey] ?? false,
        permission: Permission.scheduleExactAlarm,
      ),
      _PermissionEntry(
        title: 'Bebas optimasi baterai',
        icon: Icons.battery_saver_outlined,
        granted: _statuses[PermissionHealthCard.batteryOptimizationKey] ?? false,
        permission: Permission.ignoreBatteryOptimizations,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 8, bottom: 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Izin perangkat',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton(
                onPressed: _openSystemSettings,
                child: const Text('Pengaturan'),
              ),
            ],
          ),
        ),
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: _isLoading
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(child: CircularProgressIndicator()),
                  )
                : Column(
                    children: [
                      for (var i = 0; i < items.length; i++) ...[
                        _PermissionRow(
                          entry: items[i],
                          semantics: semantics,
                          onRequest: () =>
                              _requestPermission(items[i].permission),
                        ),
                        if (i < items.length - 1) const Divider(),
                      ],
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

class _PermissionEntry {
  const _PermissionEntry({
    required this.title,
    required this.icon,
    required this.granted,
    required this.permission,
  });

  final String title;
  final IconData icon;
  final bool granted;
  final Permission permission;
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.entry,
    required this.semantics,
    required this.onRequest,
  });

  final _PermissionEntry entry;
  final KalaSemanticColors semantics;
  final VoidCallback onRequest;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final statusColor = entry.granted ? semantics.success : semantics.upcoming;
    final statusSurface =
        entry.granted ? semantics.successSurface : semantics.upcomingSurface;
    final pillBackground =
        entry.granted ? semantics.darkSurface : semantics.upcomingSurface;
    final pillForeground = entry.granted ? Colors.white : semantics.upcoming;
    final statusIcon = entry.granted
        ? Icons.check_circle_outline
        : Icons.warning_amber_rounded;
    final statusText = entry.granted ? 'Aktif' : 'Perlu izin';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: statusSurface,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  entry.icon,
                  size: 20,
                  color: statusColor,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  entry.title,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: ShapeDecoration(
                  color: pillBackground,
                  shape: const StadiumBorder(),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, size: 14, color: pillForeground),
                    const SizedBox(width: 4),
                    Text(
                      statusText,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: pillForeground,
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
              child: FilledButton(
                onPressed: onRequest,
                style: FilledButton.styleFrom(
                  backgroundColor: colors.primary,
                  foregroundColor: colors.onPrimary,
                  shape: const StadiumBorder(),
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 8,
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
