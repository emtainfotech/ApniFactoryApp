// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;
import 'dart:ui_web' as ui_web;
import 'package:flutter/material.dart';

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
  late final String _viewId;

  @override
  void initState() {
    super.initState();
    _viewId = 'af-iframe-${DateTime.now().microsecondsSinceEpoch}';
    ui_web.platformViewRegistry.registerViewFactory(_viewId, (int viewId) {
      final iframe = html.IFrameElement()
        ..src = widget.url
        ..style.border = 'none'
        ..style.width = '100%'
        ..style.height = '100%';
      iframe.onLoad.listen((_) => widget.onPageFinished?.call());
      return iframe;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onPageFinished?.call();
    });
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView(viewType: _viewId);
  }
}
