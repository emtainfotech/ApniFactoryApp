import 'package:apni_factory/utils/web_view_bridge.dart';
import 'package:flutter/material.dart';

class DataDeletionWebView extends StatelessWidget {
  const DataDeletionWebView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Delete Account"),
      ),
      body: const CrossPlatformWebView(
        url: 'https://apnifactory.co.in/data-deletion-request/',
      ),
    );
  }
}
