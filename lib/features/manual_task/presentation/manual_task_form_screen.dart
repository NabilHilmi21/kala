import 'package:drift/drift.dart' as drift;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/countdown_formatter.dart';

/// Form screen for creating or editing a manual task stored locally in Drift.
class ManualTaskFormScreen extends ConsumerStatefulWidget {
  const ManualTaskFormScreen({super.key, this.existingTask});

  final Task? existingTask;

  @override
  ConsumerState<ManualTaskFormScreen> createState() =>
      _ManualTaskFormScreenState();
}

class _ManualTaskFormScreenState extends ConsumerState<ManualTaskFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _courseController;
  late final TextEditingController _notesController;

  late DateTime _selectedDateWib;
  late TimeOfDay _selectedTimeWib;
  bool _isSaving = false;

  bool get _isEditing => widget.existingTask != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingTask;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _courseController =
        TextEditingController(text: existing?.courseName ?? '');
    _notesController = TextEditingController(text: existing?.description ?? '');

    final existingDeadline = existing?.deadline ?? existing?.localTargetDeadline;
    if (existingDeadline != null) {
      final wib = existingDeadline.toUtc().add(const Duration(hours: 7));
      _selectedDateWib = DateTime.utc(wib.year, wib.month, wib.day);
      _selectedTimeWib = TimeOfDay(hour: wib.hour, minute: wib.minute);
    } else {
      final nowWib = DateTime.now().toUtc().add(const Duration(hours: 7));
      _selectedDateWib = DateTime.utc(
        nowWib.year,
        nowWib.month,
        nowWib.day + 1,
      );
      _selectedTimeWib = const TimeOfDay(hour: 23, minute: 59);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _courseController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  DateTime get _selectedDeadlineUtc {
    return DateTime.utc(
      _selectedDateWib.year,
      _selectedDateWib.month,
      _selectedDateWib.day,
      _selectedTimeWib.hour,
      _selectedTimeWib.minute,
    ).subtract(const Duration(hours: 7));
  }

  Future<void> _pickDate() async {
    final initial = DateTime(
      _selectedDateWib.year,
      _selectedDateWib.month,
      _selectedDateWib.day,
    );
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: 'Pilih tanggal tenggat',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedDateWib = DateTime.utc(picked.year, picked.month, picked.day);
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTimeWib,
      helpText: 'Pilih jam tenggat (WIB)',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedTimeWib = picked;
    });
  }

  Future<void> _save() async {
    if (_isSaving) return;
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    setState(() => _isSaving = true);
    try {
      final db = ref.read(appDatabaseProvider);
      final notifications = ref.read(notificationServiceProvider);
      final nowUtc = DateTime.now().toUtc();
      final title = _titleController.text.trim();
      final rawCourse = _courseController.text.trim();
      final courseName = rawCourse.isEmpty ? 'Umum' : rawCourse;
      final rawNotes = _notesController.text.trim();
      final notes = rawNotes.isEmpty ? null : rawNotes;
      final deadlineUtc = _selectedDeadlineUtc;

      final Task savedTask;
      final existing = widget.existingTask;
      if (existing == null) {
        savedTask = await db.taskDao.insertTask(
          TasksCompanion.insert(
            title: title,
            courseName: courseName,
            moduleType: 'custom',
            description: drift.Value(notes),
            deadline: drift.Value(deadlineUtc),
            source: 'MANUAL',
            isGraded: const drift.Value(false),
            createdAt: nowUtc,
            updatedAt: nowUtc,
          ),
        );
      } else {
        savedTask = await db.taskDao.updateTaskById(
          existing.id,
          TasksCompanion(
            title: drift.Value(title),
            courseName: drift.Value(courseName),
            moduleType: const drift.Value('custom'),
            description: drift.Value(notes),
            deadline: drift.Value(deadlineUtc),
            source: const drift.Value('MANUAL'),
            isGraded: const drift.Value(false),
            updatedAt: drift.Value(nowUtc),
          ),
        );
      }

      await notifications.scheduleNotificationsForTask(savedTask);

      if (!mounted) return;
      Navigator.of(context).pop(savedTask);
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final semantics = context.kalaColors;
    final coursesAsync = ref.watch(visibleCoursesProvider);
    final dateLabel = DateFormat('dd MMM yyyy').format(_selectedDateWib);
    final hourStr = _selectedTimeWib.hour.toString().padLeft(2, '0');
    final minuteStr = _selectedTimeWib.minute.toString().padLeft(2, '0');
    final timeLabel = '$hourStr:$minuteStr WIB';

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Ubah Tugas Manual' : 'Tambah Tugas Manual'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              Text(
                'Judul',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _titleController,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'Contoh: Laporan Praktikum Modul 5',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Judul tugas wajib diisi';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              Text(
                'Mata Kuliah',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _courseController,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  hintText: 'Ketik atau pilih mata kuliah',
                ),
              ),
              coursesAsync.when(
                data: (courses) {
                  if (courses.isEmpty) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: courses.map((course) {
                        return ActionChip(
                          label: Text(
                            course.fullname,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onPressed: () {
                            _courseController.text = course.fullname;
                          },
                        );
                      }).toList(),
                    ),
                  );
                },
                loading: () => const SizedBox.shrink(),
                error: (_, _) => const SizedBox.shrink(),
              ),
              const SizedBox(height: 16),
              Text(
                'Tanggal & Jam Tenggat',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: _PickerTile(
                      icon: Icons.calendar_today_outlined,
                      label: 'Tanggal',
                      value: dateLabel,
                      borderColor: semantics.border,
                      onTap: _pickDate,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: _PickerTile(
                      icon: Icons.schedule_outlined,
                      label: 'Jam',
                      value: timeLabel,
                      borderColor: semantics.border,
                      onTap: _pickTime,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Jadwal aktif: ${CountdownFormatter.formatWibDateTime(_selectedDeadlineUtc)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Catatan',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _notesController,
                maxLines: 4,
                minLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'Catatan tambahan atau daftar poin (opsional)',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _isSaving ? null : _save,
                  icon: _isSaving
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: colors.onPrimary,
                          ),
                        )
                      : const Icon(Icons.check),
                  label: Text(
                    _isEditing ? 'Simpan Perubahan' : 'Simpan Tugas',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.borderColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Material(
      color: colors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: borderColor),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Icon(icon, size: 18, color: colors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
