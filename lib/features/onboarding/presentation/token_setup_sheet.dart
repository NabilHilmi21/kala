import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/services/lms_data_source.dart';
import '../../../core/services/secure_storage_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/moodle_auth_parser.dart';

/// Bottom sheet for connecting via raw Moodle `wstoken` or QR login URL.
class TokenSetupSheet extends ConsumerStatefulWidget {
  const TokenSetupSheet({super.key});

  @override
  ConsumerState<TokenSetupSheet> createState() => _TokenSetupSheetState();
}

class _TokenSetupSheetState extends ConsumerState<TokenSetupSheet> {
  final _formKey = GlobalKey<FormState>();
  final _inputController = TextEditingController();

  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  String? _validateInput(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Masukkan wstoken atau tautan QR login CeLOE.';
    }
    if (!trimmed.toLowerCase().startsWith('moodlemobile://') &&
        (trimmed.contains('://') || trimmed.contains(RegExp(r'\s')))) {
      return 'Gunakan wstoken langsung atau tautan berawalan moodlemobile://.';
    }
    return null;
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final raw = _inputController.text.trim();
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final storage = ref.read(secureStorageProvider);
    final prevWsToken = await storage.getWsToken();
    final prevPrivateToken = await storage.getPrivateToken();
    final prevSiteUrl = await storage.getSiteUrl();
    final prevAuthMode = await storage.getAuthMode();
    try {
      String siteUrl = MoodleAuthParser.defaultCeloeBaseUrl;
      String wsToken;
      String? privateToken;

      if (raw.toLowerCase().startsWith('moodlemobile://')) {
        final payload = MoodleAuthParser.parseQrLoginUrl(raw);
        siteUrl = payload.siteUrl ?? MoodleAuthParser.defaultCeloeBaseUrl;

        if (payload.isQrKeyLogin) {
          final bundle =
              await ref.read(moodleApiProvider).exchangeQrLoginToken(
                    siteUrl: siteUrl,
                    qrLoginKey: payload.qrLoginKey!,
                    userId: payload.userId!,
                  );
          wsToken = bundle.wsToken;
          privateToken = bundle.privateToken;
        } else if (payload.hasDirectToken) {
          wsToken = payload.wsToken!;
          privateToken = payload.privateToken;
        } else {
          throw const FormatException('Tautan QR tidak memuat token login.');
        }
      } else {
        wsToken = raw;
        privateToken = null;
      }

      await storage.setWsToken(wsToken);
      await storage.setPrivateToken(privateToken);
      await storage.setSiteUrl(siteUrl);
      await storage.setAuthMode(SecureStorageService.authModeApi);

      await ref.read(syncRepositoryProvider).syncNow();
      ref.invalidate(authModeProvider);

      if (mounted) {
        Navigator.of(context).pop<bool>(true);
      }
    } on FormatException catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.message;
        });
      }
    } on LmsAuthException catch (e) {
      await _restoreCredentials(
        storage,
        prevWsToken,
        prevPrivateToken,
        prevSiteUrl,
        prevAuthMode,
      );
      if (mounted) {
        setState(() {
          _errorMessage = e.message;
        });
      }
    } on LmsSyncException catch (e) {
      await _restoreCredentials(
        storage,
        prevWsToken,
        prevPrivateToken,
        prevSiteUrl,
        prevAuthMode,
      );
      if (mounted) {
        setState(() {
          _errorMessage = e.message;
        });
      }
    } catch (_) {
      await _restoreCredentials(
        storage,
        prevWsToken,
        prevPrivateToken,
        prevSiteUrl,
        prevAuthMode,
      );
      if (mounted) {
        setState(() {
          _errorMessage = 'Validasi token gagal. Periksa koneksi dan coba lagi.';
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

  Future<void> _restoreCredentials(
    SecureStorageService storage,
    String? prevWsToken,
    String? prevPrivateToken,
    String? prevSiteUrl,
    String? prevAuthMode,
  ) async {
    await storage.setWsToken(prevWsToken);
    await storage.setPrivateToken(prevPrivateToken);
    await storage.setSiteUrl(prevSiteUrl);
    await storage.setAuthMode(prevAuthMode);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final kalaColors = context.kalaColors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Masuk dengan Token atau QR URL',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  IconButton(
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.of(context).pop<bool>(false),
                    tooltip: 'Tutup',
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Tempel wstoken dari menu Security keys di profil CeLOE, atau tautan moodlemobile:// dari QR Login Moodle.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _inputController,
                enabled: !_isSubmitting,
                maxLines: 3,
                minLines: 1,
                autocorrect: false,
                enableSuggestions: false,
                decoration: const InputDecoration(
                  labelText: 'Token atau Tautan QR',
                  hintText: 'wstoken atau moodlemobile://...',
                ),
                validator: _validateInput,
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: kalaColors.criticalSurface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: kalaColors.critical),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 18,
                        color: kalaColors.critical,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: kalaColors.critical,
                                  ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _isSubmitting ? null : _submit,
                child: _isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Simpan dan Sinkronkan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
