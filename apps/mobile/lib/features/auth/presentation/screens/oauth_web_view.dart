import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../domain/repositories/auth_gateway.dart';

/// Shows an OAuth sign-in (Google through Clerk) and returns the redirect it
/// stopped at, or null when the user closed it.
class OAuthWebView extends StatefulWidget {
  const OAuthWebView({super.key, required this.request});

  final OAuthRequest request;

  static Future<Uri?> open(BuildContext context, OAuthRequest request) =>
      Navigator.of(context).push<Uri>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => OAuthWebView(request: request),
        ),
      );

  @override
  State<OAuthWebView> createState() => _OAuthWebViewState();
}

class _OAuthWebViewState extends State<OAuthWebView> {
  late final WebViewController _controller;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    final r = widget.request;
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (req) {
            if (req.url.startsWith(r.redirectPrefix)) {
              // A second redirect request would pop the sign-in screen too.
              if (!_done && mounted) {
                _done = true;
                Navigator.of(context).pop(Uri.parse(req.url));
              }
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      );
    if (r.userAgent != null) _controller.setUserAgent(r.userAgent);
    _controller.loadRequest(r.authorizeUrl);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(leading: const CloseButton()),
    body: WebViewWidget(controller: _controller),
  );
}
