import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class CrossPlatformWebView extends StatefulWidget {
  final String url;
  final VoidCallback? onPageFinished;

  const CrossPlatformWebView({
    super.key,
    required this.url,
    this.onPageFinished,
  });

  @override
  State<CrossPlatformWebView> createState() => _CrossPlatformWebViewState();
}

class _CrossPlatformWebViewState extends State<CrossPlatformWebView> {
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            widget.onPageFinished?.call();
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) {
    return WebViewWidget(controller: _controller);
  }
}
