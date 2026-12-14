import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/services/lms_data_source.dart';
import '../../../core/services/secure_storage_service.dart';
import '../../../core/theme/app_theme.dart';

/// Bottom sheet for connecting via CeLOE exported `.ics` calendar feed URL.
class IcalSetupSheet extends ConsumerStatefulWidget {
  const IcalSetupSheet({super.key});

  @override
  ConsumerState<IcalSetupSheet> createState() => _IcalSetupSheetState();
}

class _IcalSetupSheetState extends ConsumerState<IcalSetupSheet> {
  final _formKey = GlobalKey<FormState>();
  final _urlController = TextEditingController();

  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  String? _validateUrl(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Masukkan URL kalender .ics CeLOE.';
    }
    final uri = Uri.tryParse(trimmed);
    final scheme = uri?.scheme.toLowerCase();
    if (uri == null || uri.host.isEmpty || scheme != 'https') {
      return 'URL wajib diawali https://.';
    }
    return null;
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final url = _urlController.text.trim();
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final storage = ref.read(secureStorageProvider);
    final prevIcalUrl = await storage.getIcalUrl();
    final prevAuthMode = await storage.getAuthMode();
    try {
      await ref.read(icalDataSourceProvider).validateFeedUrl(url);
      await storage.setIcalUrl(url);
      await storage.setAuthMode(SecureStorageService.authModeIcal);
      await ref.read(syncRepositoryProvider).syncNow();
      ref.invalidate(authModeProvider);

      if (mounted) {
        Navigator.of(context).pop<bool>(true);
      }
    } on LmsAuthException catch (e) {
      await _restoreIcalCredentials(storage, prevIcalUrl, prevAuthMode);
      if (mounted) {
        setState(() {
          _errorMessage = e.message;
        });
      }
    } on LmsSyncException catch (e) {
      await _restoreIcalCredentials(storage, prevIcalUrl, prevAuthMode);
      if (mounted) {
        setState(() {
          _errorMessage = e.message;
        });
      }
    } catch (_) {
      await _restoreIcalCredentials(storage, prevIcalUrl, prevAuthMode);
      if (mounted) {
        setState(() {
          _errorMessage =
              'Gagal memvalidasi feed iCal. Periksa URL dan koneksi Anda.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  Future<void> _restoreIcalCredentials(
    SecureStorageService storage,
    String? prevIcalUrl,
    String? prevAuthMode,
  ) async {
    await storage.setIcalUrl(prevIcalUrl);
    await storage.setAuthMode(prevAuthMode);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final kalaColors = context.kalaColors;
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 8, 24, 24 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Kalender (.ics)',
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '1. Buka Calendar > Export calendar\n'
                  '2. Pilih All events\n'
                  '3. Pilih Custom range\n'
                  '4. Salin Get calendar URL',
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: kalaColors.upcomingSurface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 20,
                      color: kalaColors.upcoming,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Mode .ics tidak membaca tugas tanpa tenggat dan bobot nilai.',
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onSurface,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _urlController,
                enabled: !_isSubmitting,
                keyboardType: TextInputType.url,
                autocorrect: false,
                enableSuggestions: false,
                decoration: const InputDecoration(
                  labelText: 'URL kalender (.ics)',
                  hintText:
                      'https://lms.telkomuniversity.ac.id/calendar/export_execute.php?...',
                ),
                validator: _validateUrl,
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: kalaColors.criticalSurface,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        size: 20,
                        color: kalaColors.critical,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: textTheme.bodyMedium?.copyWith(
                            color: kalaColors.critical,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _isSubmitting ? null : _submit,
                child: _isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Hubungkan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
