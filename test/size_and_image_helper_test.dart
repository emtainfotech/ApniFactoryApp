import 'package:apni_factory/res/asset_image.dart';
import 'package:apni_factory/res/widgets/product_size_picker_sheet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatPackSizeWithPcs', () {
    test('appends piece count with singular/plural Pc/Pcs', () {
      expect(formatPackSizeWithPcs('900 ML BASES', 6), '900 ML BASES • 6 Pcs');
      expect(formatPackSizeWithPcs('9 LTR BASES', 1), '9 LTR BASES • 1 Pc');
      expect(formatPackSizeWithPcs('4LTR', 4), '4LTR • 4 Pcs');
    });

    test('avoids duplicate pcs suffix when size already embeds Pc count', () {
      expect(formatPackSizeWithPcs('200 ML x 12 Pc', 12), '200 ML x 12 Pc');
      expect(formatPackSizeWithPcs('500 ML x 4 Pc', 4), '500 ML x 4 Pc');
    });

    test('handles empty size or non-positive pcs gracefully', () {
      expect(formatPackSizeWithPcs('', 4), '4 Pcs');
      expect(formatPackSizeWithPcs('18 LTR BASES', null), '18 LTR BASES');
      expect(formatPackSizeWithPcs('18 LTR BASES', 0), '18 LTR BASES');
    });
  });

  group('AppAssetImage.buildStorageImageUrl', () {
    test('returns empty string for placeholder/default/logo fallback paths', () {
      expect(AppAssetImage.buildStorageImageUrl('product/default.png'), '');
      expect(AppAssetImage.buildStorageImageUrl('default.jpg'), '');
      expect(
        AppAssetImage.buildStorageImageUrl(
          'https://portal.apnifactory.co.in/img/Apni-Factory-3.png',
        ),
        '',
      );
    });

    test('returns normalized HTTPS URL for valid product paths', () {
      expect(
        AppAssetImage.buildStorageImageUrl('product/2KPU.png'),
        'https://portal.apnifactory.co.in/storage/product/2KPU.png',
      );
      expect(
        AppAssetImage.buildStorageImageUrl('product/Bright Auto Paint.png'),
        'https://portal.apnifactory.co.in/storage/product/Bright%20Auto%20Paint.png',
      );
    });
  });
}
