import 'dart:async';
import 'dart:convert';

import 'package:flavor_flick/services/bookmark_cache.dart';
import 'package:flavor_flick/services/openrice_parser.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// In-app WebView that lets the user log into OpenRice and imports their
/// saved bookmarks directly from the rendered DOM.
class OpenRiceLoginScreen extends StatefulWidget {
  const OpenRiceLoginScreen({super.key});

  static const savedListUrl = 'https://www.openrice.com/en/me/saved';

  // Mobile Chrome UA (without `; wv)`) so OpenRice opens the mobile site.
  static const _mobileUserAgent =
      'Mozilla/5.0 (Linux; Android 15; Pixel) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36';

  static const _desktopUserAgent =
      'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/140.0.0.0 Safari/537.36';

  @override
  State<OpenRiceLoginScreen> createState() => _OpenRiceLoginScreenState();
}

class _OpenRiceLoginScreenState extends State<OpenRiceLoginScreen> {
  late final WebViewController _controller;
  Timer? _probeTimer;
  double _progress = 0;
  int _detectedCount = 0;
  bool _isImporting = false;
  bool _isDesktopMode = false;
  bool _showGoogleAuthWarning = false;
  bool _canGoBack = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setUserAgent(OpenRiceLoginScreen._mobileUserAgent)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progress) {
            if (!mounted) return;
            setState(() => _progress = progress / 100);
          },
          onPageStarted: (url) {
            if (!mounted) return;
            final isGoogleAuth = url.contains('accounts.google.com');
            setState(() {
              _detectedCount = 0;
              _showGoogleAuthWarning = isGoogleAuth;
            });
          },
          onPageFinished: (_) async {
            if (!mounted) return;
            _probeBookmarkCount();
            final canGoBack = await _controller.canGoBack();
            if (mounted && canGoBack != _canGoBack) {
              setState(() => _canGoBack = canGoBack);
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(OpenRiceLoginScreen.savedListUrl));

    // Re-probe periodically to catch client-side rendering or infinite scroll.
    _probeTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => _probeBookmarkCount(),
    );
  }

  @override
  void dispose() {
    _probeTimer?.cancel();
    super.dispose();
  }

  Future<void> _probeBookmarkCount() async {
    if (!mounted || _isImporting) return;
    try {
      final result = await _controller.runJavaScriptReturningResult(
        "document.querySelectorAll('.poi-list-cell, div.poi').length",
      );
      final count = int.tryParse(result.toString()) ?? 0;
      if (mounted && count != _detectedCount) {
        setState(() => _detectedCount = count);
      }
    } catch (_) {
      // Ignore transient errors while navigating.
    }
  }

  Future<void> _importBookmarks() async {
    setState(() => _isImporting = true);
    try {
      final rawResult = await _controller.runJavaScriptReturningResult(
        'document.documentElement.outerHTML',
      );
      final html = _decodeJsString(rawResult);
      final parsed = parseBookmarks(html);

      if (parsed.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'No bookmarks found on this page. Log in and open your Saved list first.',
            ),
          ),
        );
        return;
      }

      await BookmarkCache.save(parsed);

      if (!mounted) return;
      Navigator.of(context).pop(parsed);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to import bookmarks: $e')));
    } finally {
      if (mounted) setState(() => _isImporting = false);
    }
  }

  String _decodeJsString(Object? result) {
    if (result == null) return '';
    final str = result.toString();
    if (str.startsWith('"') && str.endsWith('"')) {
      try {
        final decoded = jsonDecode(str);
        if (decoded is String) return decoded;
      } catch (_) {
        // Fall back to raw string if not valid JSON.
      }
    }
    return str;
  }

  Future<void> _toggleDesktopMode() async {
    final next = !_isDesktopMode;
    setState(() => _isDesktopMode = next);
    await _controller.setUserAgent(
      next
          ? OpenRiceLoginScreen._desktopUserAgent
          : OpenRiceLoginScreen._mobileUserAgent,
    );
    await _controller.reload();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return PopScope(
      canPop: !_canGoBack,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _controller.canGoBack()) {
          await _controller.goBack();
          final stillCanGoBack = await _controller.canGoBack();
          if (mounted) setState(() => _canGoBack = stillCanGoBack);
        }
      },
      child: Scaffold(
      appBar: AppBar(
        title: const Text('Connect OpenRice'),
        actions: [
          IconButton(
            icon: Icon(
              _isDesktopMode
                  ? Icons.phone_android_rounded
                  : Icons.desktop_mac_rounded,
            ),
            tooltip: _isDesktopMode
                ? 'Switch to mobile site'
                : 'Switch to desktop site',
            onPressed: _toggleDesktopMode,
          ),
          IconButton(
            icon: const Icon(Icons.bookmarks_outlined),
            tooltip: 'Go to Saved list',
            onPressed: () => _controller.loadRequest(
              Uri.parse(OpenRiceLoginScreen.savedListUrl),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Reload',
            onPressed: () => _controller.reload(),
          ),
        ],
        bottom: _progress < 1.0
            ? PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: LinearProgressIndicator(value: _progress),
              )
            : null,
      ),
      body: Column(
        children: [
          if (_showGoogleAuthWarning)
            MaterialBanner(
              content: const Text(
                'Google blocks Sign-In inside embedded app browsers. '
                'Please go back and log in with your OpenRice email/phone instead.',
              ),
              leading: const Icon(Icons.warning_amber_rounded),
              actions: [
                TextButton(
                  onPressed: () async {
                    setState(() => _showGoogleAuthWarning = false);
                    if (await _controller.canGoBack()) {
                      await _controller.goBack();
                    }
                  },
                  child: const Text('Go Back'),
                ),
              ],
            ),
          Expanded(child: WebViewWidget(controller: _controller)),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            border: Border(
              top: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _detectedCount > 0
                      ? 'Found $_detectedCount bookmarks — scroll to load more, then tap Import.'
                      : 'Log in to OpenRice and open your Saved list.',
                  style: theme.textTheme.bodySmall,
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: _isImporting ? null : _importBookmarks,
                icon: _isImporting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.download_done_rounded, size: 18),
                label: Text(_isImporting ? 'Importing...' : 'Import'),
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }
}
