import 'package:apni_factory/api_services/api_client.dart';
import 'package:apni_factory/api_services/api_end_point.dart';
import 'package:apni_factory/model/home_screen_model.dart';
import 'package:apni_factory/res/colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

class InstalledAppVersion {
  final int versionCode;
  final String versionName;

  const InstalledAppVersion({
    required this.versionCode,
    required this.versionName,
  });
}

class AppUpdateChecker {
  static const MethodChannel _channel =
      MethodChannel('com.app.apnifactory/bg_notif');

  static bool _dialogOpen = false;
  static bool _dismissedInSession = false;

  static Future<InstalledAppVersion> getInstalledVersion() async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('getAppVersion');
      if (res != null) {
        final int code = int.tryParse('${res['versionCode'] ?? 0}') ?? 0;
        final String name = (res['versionName'] ?? '').toString().trim();
        return InstalledAppVersion(versionCode: code, versionName: name);
      }
    } catch (_) {}
    return const InstalledAppVersion(versionCode: 0, versionName: '');
  }

  /// Compares semantic dotted version strings (e.g. "15.0.0" > "14.0.0").
  static bool isRemoteVersionNewer(String installed, String remote) {
    final a = installed
        .split('.')
        .map((s) => int.tryParse(s.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
        .toList();
    final b = remote
        .split('.')
        .map((s) => int.tryParse(s.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
        .toList();
    final len = a.length > b.length ? a.length : b.length;
    for (int i = 0; i < len; i++) {
      final av = i < a.length ? a[i] : 0;
      final bv = i < b.length ? b[i] : 0;
      if (bv > av) return true;
      if (bv < av) return false;
    }
    return false;
  }

  static Future<AppUpdateConfig?> fetchRemoteConfig() async {
    try {
      final resp = await ApiClient.instance.dio.get(ApiEndPoint.appVersionApi);
      if (resp.data is Map && resp.data['data'] is Map) {
        return AppUpdateConfig.fromJson(
          Map<String, dynamic>.from(resp.data['data']),
        );
      }
    } catch (_) {}
    return null;
  }

  /// Checks whether the Play Store update popup should be shown right now.
  /// Automatically stops showing once the installed app matches/exceeds the
  /// released Play Store version or when disabled from the Admin Panel.
  static Future<void> checkAndPrompt(
    BuildContext context, {
    AppUpdateConfig? homeConfig,
  }) async {
    if (_dialogOpen) return;

    AppUpdateConfig? config = homeConfig;
    config ??= await fetchRemoteConfig();
    if (config == null || !config.updateEnabled) return;

    if (!config.forceUpdate && _dismissedInSession) return;

    final installed = await getInstalledVersion();
    bool needsUpdate = false;
    if (config.latestVersionCode > 0 && installed.versionCode > 0) {
      needsUpdate = installed.versionCode < config.latestVersionCode;
    } else if (config.latestVersionName.isNotEmpty &&
        installed.versionName.isNotEmpty) {
      needsUpdate =
          isRemoteVersionNewer(installed.versionName, config.latestVersionName);
    }

    if (!needsUpdate || !context.mounted) return;

    _dialogOpen = true;
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: !config.forceUpdate,
        builder: (dialogCtx) => _PlayStoreUpdateDialog(
          config: config!,
          installedName: installed.versionName,
          onDismissLater: () {
            _dismissedInSession = true;
            Navigator.of(dialogCtx).pop();
          },
          onOpenStore: () async {
            await _launchPlayStore(config!.playStoreUrl);
          },
        ),
      );
    } finally {
      _dialogOpen = false;
    }
  }

  static Future<void> _launchPlayStore(String configuredUrl) async {
    const String pkgId = 'com.app.apnifactory';
    final Uri marketUri = Uri.parse('market://details?id=$pkgId');
    final Uri webUri = Uri.parse(
      configuredUrl.trim().isNotEmpty
          ? configuredUrl.trim()
          : 'https://play.google.com/store/apps/details?id=$pkgId',
    );
    try {
      if (await canLaunchUrl(marketUri)) {
        final launched =
            await launchUrl(marketUri, mode: LaunchMode.externalApplication);
        if (launched) return;
      }
    } catch (_) {}
    try {
      await launchUrl(webUri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }
}

class _PlayStoreUpdateDialog extends StatelessWidget {
  final AppUpdateConfig config;
  final String installedName;
  final VoidCallback onDismissLater;
  final VoidCallback onOpenStore;

  const _PlayStoreUpdateDialog({
    required this.config,
    required this.installedName,
    required this.onDismissLater,
    required this.onOpenStore,
  });

  @override
  Widget build(BuildContext context) {
    final String latestLabel = config.latestVersionName.isNotEmpty
        ? 'v${config.latestVersionName}'
        : 'Build ${config.latestVersionCode}';
    final String currentLabel =
        installedName.isNotEmpty ? 'v$installedName' : 'Current';

    return PopScope(
      canPop: !config.forceUpdate,
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.22),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Warm gradient top hero
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 18),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFFFFF7ED), Color(0xFFFFEDD5)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border(
                    bottom: BorderSide(color: Color(0xFFFED7AA)),
                  ),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFEA580C), Color(0xFFE11D48)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFEA580C).withOpacity(0.32),
                            blurRadius: 12,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.system_update_rounded,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3.5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCFCE7),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0xFF86EFAC)),
                      ),
                      child: Text(
                        '$latestLabel Available on Play Store',
                        style: GoogleFonts.poppins(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF15803D),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      config.title,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF111827),
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),

              // Body with version pill, message, and CTA buttons
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Your App: $currentLabel',
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 6),
                            child: Icon(
                              Icons.arrow_forward_rounded,
                              size: 13,
                              color: Color(0xFF16A34A),
                            ),
                          ),
                          Text(
                            'New: $latestLabel',
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF16A34A),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      config.message,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF4B5563),
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: onOpenStore,
                        icon: const Icon(Icons.shop_rounded,
                            size: 18, color: Colors.white),
                        label: Text(
                          'Update Now',
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryColor,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          elevation: 3,
                          shadowColor: AppColors.primaryColor.withOpacity(0.35),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    if (!config.forceUpdate) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton(
                          onPressed: onDismissLater,
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: Text(
                            'Later',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF6B7280),
                            ),
                          ),
                        ),
                      ),
                    ],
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
