import 'package:flutter/material.dart';

class CrossPlatformWebView extends StatelessWidget {
  final String url;
  final VoidCallback? onPageFinished;

  const CrossPlatformWebView({
    super.key,
    required this.url,
    this.onPageFinished,
  });

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}
