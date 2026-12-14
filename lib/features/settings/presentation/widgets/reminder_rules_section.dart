import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/providers/app_providers.dart';

/// Displays and manages global reminder offset rules.
class ReminderRulesSection extends ConsumerWidget {
  const ReminderRulesSection({super.key});

  Future<void> _toggleRule(WidgetRef ref, int ruleId, bool enabled) async {
    await ref.read(appDatabaseProvider).reminderDao.toggleRule(ruleId, enabled);
    await ref
        .read(notificationServiceProvider)
        .rescheduleAllUpcomingNotifications();
  }

  Future<void> _deleteRule(WidgetRef ref, int ruleId) async {
    await ref.read(appDatabaseProvider).reminderDao.deleteRule(ruleId);
    await ref
        .read(notificationServiceProvider)
        .rescheduleAllUpcomingNotifications();
  }

  Future<void> _showAddRuleDialog(BuildContext context, WidgetRef ref) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _AddReminderRuleDialog(
        onSave: (offsetMinutes, label) async {
          await ref
              .read(appDatabaseProvider)
              .reminderDao
              .addRule(offsetMinutes, label);
          await ref
              .read(notificationServiceProvider)
              .rescheduleAllUpcomingNotifications();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final rulesAsync = ref.watch(reminderRulesProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 8, bottom: 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Pengingat',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              FilledButton.icon(
                onPressed: () => _showAddRuleDialog(context, ref),
                style: FilledButton.styleFrom(
                  backgroundColor: colors.primary,
                  foregroundColor: colors.onPrimary,
                  shape: const StadiumBorder(),
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Tambah'),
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
            child: rulesAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (_, _) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Text(
                  'Gagal memuat pengingat',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.error,
                  ),
                ),
              ),
              data: (rules) {
                if (rules.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'Belum ada pengingat',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  );
                }
                return Column(
                  children: [
                    for (var i = 0; i < rules.length; i++) ...[
                      _ReminderRuleRow(
                        rule: rules[i],
                        onToggle: (enabled) =>
                            _toggleRule(ref, rules[i].id, enabled),
                        onDelete: () => _deleteRule(ref, rules[i].id),
                      ),
                      if (i < rules.length - 1) const Divider(),
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _ReminderRuleRow extends StatelessWidget {
  const _ReminderRuleRow({
    required this.rule,
    required this.onToggle,
    required this.onDelete,
  });

  final ReminderRule rule;
  final ValueChanged<bool> onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: rule.isEnabled
                  ? colors.primaryContainer
                  : colors.surfaceContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              rule.isEnabled
                  ? Icons.notifications_active_outlined
                  : Icons.notifications_off_outlined,
              size: 18,
              color: rule.isEnabled
                  ? colors.primary
                  : colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              rule.label,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Switch(
            value: rule.isEnabled,
            onChanged: onToggle,
          ),
          IconButton(
            onPressed: onDelete,
            tooltip: 'Hapus pengingat',
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
    );
  }
}

enum _ReminderUnit {
  minutes('Menit', 1),
  hours('Jam', 60),
  days('Hari', 1440);

  const _ReminderUnit(this.label, this.multiplier);

  final String label;
  final int multiplier;
}

class _AddReminderRuleDialog extends StatefulWidget {
  const _AddReminderRuleDialog({required this.onSave});

  final Future<void> Function(int offsetMinutes, String label) onSave;

  @override
  State<_AddReminderRuleDialog> createState() => _AddReminderRuleDialogState();
}

class _AddReminderRuleDialogState extends State<_AddReminderRuleDialog> {
  final TextEditingController _amountController = TextEditingController();
  _ReminderUnit _unit = _ReminderUnit.days;
  String? _errorText;
  bool _isSaving = false;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final amount = int.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) {
      setState(() {
        _errorText = 'Masukkan angka lebih dari 0';
      });
      return;
    }

    setState(() {
      _errorText = null;
      _isSaving = true;
    });

    final offsetMinutes = amount * _unit.multiplier;
    final label = 'H-$amount ${_unit.label}';
    try {
      await widget.onSave(offsetMinutes, label);
      if (!mounted) return;
      Navigator.of(context).pop();
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tambah pengingat'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _amountController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: 'Sebelum tenggat',
              hintText: 'Contoh: 2',
              errorText: _errorText,
            ),
            autofocus: true,
          ),
          const SizedBox(height: 16),
          SegmentedButton<_ReminderUnit>(
            showSelectedIcon: false,
            segments: [
              for (final unit in _ReminderUnit.values)
                ButtonSegment<_ReminderUnit>(
                  value: unit,
                  label: Text(unit.label),
                ),
            ],
            selected: {_unit},
            onSelectionChanged: (selected) {
              if (selected.isEmpty) return;
              setState(() {
                _unit = selected.first;
              });
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _submit,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
