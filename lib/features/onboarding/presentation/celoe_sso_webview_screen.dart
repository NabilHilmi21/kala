import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/moodle_auth_parser.dart';

/// Embedded WebView for one-time Microsoft Office 365 SSO login via CeLOE.
///
/// Intercepts the `moodlemobile://token=...` redirect, verifies the MD5 callback
/// signature, and pops with a [MoodleTokenBundle] on success.
class CeloeSsoWebViewScreen extends StatefulWidget {
  const CeloeSsoWebViewScreen({
    super.key,
    this.siteUrl = MoodleAuthParser.defaultCeloeBaseUrl,
  });

  final String siteUrl;

  @override
  State<CeloeSsoWebViewScreen> createState() => _CeloeSsoWebViewScreenState();
}

class _CeloeSsoWebViewScreenState extends State<CeloeSsoWebViewScreen> {
  late final String _passport;
  late final String _launchUrl;
  late final WebViewController _controller;

  final ValueNotifier<int> _progressNotifier = ValueNotifier<int>(0);
  bool _hasCompleted = false;
  String? _errorMessage;

  @override
  void dispose() {
    _progressNotifier.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _passport = MoodleAuthParser.generatePassport();
    _launchUrl = MoodleAuthParser.buildLaunchUrl(
      siteUrl: widget.siteUrl,
      passport: _passport,
    );

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progress) {
            if (!mounted) return;
            _progressNotifier.value = progress;
          },
          onPageStarted: (_) {
            if (!mounted) return;
            _progressNotifier.value = 0;
          },
          onPageFinished: (_) {
            if (!mounted) return;
            _progressNotifier.value = 100;
          },
          onWebResourceError: (error) {
            if (!mounted || error.isForMainFrame != true) return;
            _progressNotifier.value = 100;
            setState(() {
              _errorMessage =
                  'Halaman SSO gagal dimuat (${error.description}). Coba muat ulang.';
            });
          },
          onNavigationRequest: _handleNavigationRequest,
        ),
      )
      ..loadRequest(Uri.parse(_launchUrl));
  }

  NavigationDecision _handleNavigationRequest(NavigationRequest request) {
    final normalizedUrl = request.url.trim().toLowerCase();
    if (!normalizedUrl.startsWith('moodlemobile://')) {
      final uri = Uri.tryParse(request.url.trim());
      final scheme = uri?.scheme.toLowerCase();
      return scheme == 'https'
          ? NavigationDecision.navigate
          : NavigationDecision.prevent;
    }

    if (!request.isMainFrame || _hasCompleted) {
      return NavigationDecision.prevent;
    }

    try {
      final bundle = MoodleAuthParser.parseLaunchCallbackUrl(
        request.url,
        siteUrl: widget.siteUrl,
        passport: _passport,
      );
      _hasCompleted = true;
      if (mounted) {
        Navigator.of(context).pop<MoodleTokenBundle>(bundle);
      }
    } on FormatException catch (e) {
      if (mounted) {
        const fallback = 'Verifikasi callback SSO CeLOE gagal. Silakan coba lagi.';
        final message = e.message.isNotEmpty ? '$fallback (${e.message})' : fallback;
        setState(() {
          _errorMessage = message;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
    return NavigationDecision.prevent;
  }

  void _reload() {
    _progressNotifier.value = 0;
    if (_errorMessage != null) {
      setState(() {
        _errorMessage = null;
      });
    }
    _controller.loadRequest(Uri.parse(_launchUrl));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final kalaColors = context.kalaColors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Masuk SSO CeLOE'),
        actions: [
          IconButton(
            onPressed: _reload,
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              border: Border(bottom: BorderSide(color: kalaColors.border)),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.lock_outline,
                  size: 16,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Masuk sekali dengan SSO Microsoft Telkom University (Office 365).',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                  ),
                ),
              ],
            ),
          ),
          ValueListenableBuilder<int>(
            valueListenable: _progressNotifier,
            builder: (context, progress, _) {
              if (progress >= 100) return const SizedBox.shrink();
              return LinearProgressIndicator(
                value: progress > 0 && progress < 100 ? progress / 100.0 : null,
                minHeight: 2,
              );
            },
          ),
          if (_errorMessage != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: kalaColors.criticalSurface,
                border: Border(bottom: BorderSide(color: kalaColors.critical)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 18,
                    color: kalaColors.critical,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: kalaColors.critical,
                          ),
                    ),
                  ),
                  TextButton(
                    onPressed: _reload,
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: WebViewWidget(controller: _controller),
          ),
        ],
      ),
    );
  }
}
