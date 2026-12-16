import 'package:apni_factory/config/api_config.dart';

class AppAssetImage {
  static const String signUpCurve = "assets/images/Isolation_Mode.png";
  static const String logo = "assets/images/Apni Factory-3.png";
  static const String googleIcon = "assets/images/google.png";
  static const String facebookIcon = "assets/images/Component 12.png";
  static const String homePageCurve = "assets/images/Vector.png";
  static const String gridImage = "assets/images/Isolation_Mode (3).png";
  // Resolves to https://portal.apnifactory.co.in/ in prod
  static String get imageBaseUrl => ApiConfig.webBaseUrl;

  /// Percent-encodes illegal URL characters without double-encoding existing %XX escapes.
  static String _encodeUrlIdempotent(String url) {
    final String normalized = url.splitMapJoin(
      RegExp(r'%[0-9A-Fa-f]{2}'),
      onMatch: (match) => match.group(0)!,
      onNonMatch: (segment) =>
          Uri.encodeFull(segment).replaceAll('#', '%23'),
    );
    return normalized;
  }

  /// Builds a clean, idempotent, and properly percent-encoded storage URL for network images.
  static String buildStorageImageUrl(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';
    String clean = raw.trim();
    final String lowerClean = clean.toLowerCase();
    if (lowerClean == 'default.png' ||
        lowerClean == 'default.jpg' ||
        lowerClean == 'null' ||
        lowerClean == 'na' ||
        lowerClean.endsWith('/default.png') ||
        lowerClean.endsWith('/default.jpg') ||
        lowerClean.endsWith('/apni-factory-3.png')) {
      return '';
    }

    String base = imageBaseUrl;
    if (!base.endsWith('/')) base += '/';
    final String baseHost = Uri.tryParse(base)?.host ?? '';

    if (clean.startsWith('http://') || clean.startsWith('https://')) {
      if (base.startsWith('https://') &&
          baseHost.isNotEmpty &&
          clean.startsWith('http://$baseHost')) {
        clean = 'https://${clean.substring('http://'.length)}';
      }
      if (baseHost.isNotEmpty &&
          clean.contains('$baseHost/storage/app/public/')) {
        clean = clean.replaceFirst('/storage/app/public/', '/storage/');
      }
      return _encodeUrlIdempotent(clean);
    }

    while (clean.startsWith('/')) {
      clean = clean.substring(1);
    }
    if (clean.startsWith('storage/app/public/')) {
      clean = clean.substring('storage/app/public/'.length);
    } else if (clean.startsWith('storage/')) {
      clean = clean.substring('storage/'.length);
    } else if (clean.startsWith('app/public/')) {
      clean = clean.substring('app/public/'.length);
    }

    return _encodeUrlIdempotent('${base}storage/$clean');
  }
}
