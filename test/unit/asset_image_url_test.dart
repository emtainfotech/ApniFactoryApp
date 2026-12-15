import 'package:apni_factory/res/asset_image.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppAssetImage.buildStorageImageUrl', () {
    test('uses /storage/ instead of /storage/app/public/ for relative paths', () {
      const raw =
          'category/bGXFujFOYm2lvJseOZ9mV7AREC9lX2-metaUGF0aG9uIFBVIGNvYXRpbmcucG5n-.png';
      expect(
        AppAssetImage.buildStorageImageUrl(raw),
        'https://portal.apnifactory.co.in/storage/category/bGXFujFOYm2lvJseOZ9mV7AREC9lX2-metaUGF0aG9uIFBVIGNvYXRpbmcucG5n-.png',
      );
    });

    test('normalizes storage/app/public prefix and full URLs', () {
      expect(
        AppAssetImage.buildStorageImageUrl('storage/app/public/brand/logo.png'),
        'https://portal.apnifactory.co.in/storage/brand/logo.png',
      );
      expect(
        AppAssetImage.buildStorageImageUrl(
            'https://portal.apnifactory.co.in/storage/app/public/product/test.png'),
        'https://portal.apnifactory.co.in/storage/product/test.png',
      );
    });

    test('does not double-encode existing percent-escapes and stays idempotent', () {
      const encodedSlider =
          'https://portal.apnifactory.co.in/storage/silder/tB%3D-.png';
      final once = AppAssetImage.buildStorageImageUrl(encodedSlider);
      final twice = AppAssetImage.buildStorageImageUrl(once);
      expect(once, encodedSlider);
      expect(twice, encodedSlider);

      const encodedCompany =
          'https://portal.apnifactory.co.in/storage/company/Kalp%20Logo.png';
      expect(AppAssetImage.buildStorageImageUrl(encodedCompany), encodedCompany);
    });

    test('encodes spaces and hashes cleanly once without double encoding', () {
      const rawSpaces =
          'https://portal.apnifactory.co.in/storage/brand/2026-12-14/Kalp Astor 100 gm.jpg';
      final encoded = AppAssetImage.buildStorageImageUrl(rawSpaces);
      expect(
        encoded,
        'https://portal.apnifactory.co.in/storage/brand/2026-12-14/Kalp%20Astor%20100%20gm.jpg',
      );
      expect(AppAssetImage.buildStorageImageUrl(encoded), encoded);

      const withHash = 'product/Shade #1.png';
      expect(
        AppAssetImage.buildStorageImageUrl(withHash),
        'https://portal.apnifactory.co.in/storage/product/Shade%20%231.png',
      );
    });

    test('handles empty, null, default.png cleanly', () {
      expect(AppAssetImage.buildStorageImageUrl(null), '');
      expect(AppAssetImage.buildStorageImageUrl('  '), '');
      expect(AppAssetImage.buildStorageImageUrl('default.png'), '');
      expect(AppAssetImage.buildStorageImageUrl('null'), '');
    });
  });
}
