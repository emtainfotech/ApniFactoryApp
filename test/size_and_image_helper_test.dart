import 'package:apni_factory/model/product_detail_model.dart' as pdm;
import 'package:apni_factory/model/related_product_model.dart' as rpm;
import 'package:apni_factory/provider/cart_screen_provider.dart';
import 'package:apni_factory/provider/product_detail_provider.dart';
import 'package:apni_factory/res/asset_image.dart';
import 'package:apni_factory/res/widgets/frequently_brought_together_widget.dart';
import 'package:apni_factory/res/widgets/product_size_picker_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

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

  group('formatBoxPcsSubtitle', () {
    test('formats standalone separate-line box pcs label with singular/plural', () {
      expect(formatBoxPcsSubtitle(6), '(6 pcs/ box)');
      expect(formatBoxPcsSubtitle(1), '(1 pc/ box)');
      expect(formatBoxPcsSubtitle(0), '');
      expect(formatBoxPcsSubtitle(null), '');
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

  testWidgets('ProductSizePickerSheet displays price and (pcs/ box) on separate lines',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => CartScreenProvider()),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  ProductSizePickerSheet.show(
                    context: context,
                    productId: 10,
                    brandId: '1',
                    productName: 'Synthetic Enamel',
                    selectedAttributeId: 101,
                    options: const [
                      ProductPackOption(
                        attributeId: 101,
                        packSize: '1 Ltr',
                        packPcs: 6,
                        price: 25,
                      ),
                    ],
                  );
                },
                child: const Text('Pick Size'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Pick Size'));
    await tester.pumpAndSettle();

    expect(find.text('1 Ltr'), findsOneWidget);
    expect(find.text('₹25.00'), findsOneWidget);
    expect(find.text('(6 pcs/ box)'), findsOneWidget);

    // Ensure price Text and (6 pcs/ box) Text sit on different vertical Y coordinates
    final priceBox = tester.getTopLeft(find.text('₹25.00'));
    final pcsBox = tester.getTopLeft(find.text('(6 pcs/ box)'));
    expect(pcsBox.dy, greaterThan(priceBox.dy));
  });

  group('splitPriceAndPackInfo', () {
    test('separates structured unit_price, pack_size, and pack_pcs cleanly', () {
      final res = splitPriceAndPackInfo(
        rawPrice: '₹25.00',
        unitPrice: 25,
        packSize: '1 Ltr',
        packPcs: 6,
      );
      expect(res.priceText, '₹25.00');
      expect(res.packSizeText, '1 Ltr');
      expect(res.boxPcsText, '(6 pcs/ box)');
    });

    test('parses legacy inline string "₹25.00 (1 Ltr)" into separate fields', () {
      final res = splitPriceAndPackInfo(
        rawPrice: '₹25.00 (1 Ltr)',
        packPcs: 6,
      );
      expect(res.priceText, '₹25.00');
      expect(res.packSizeText, '1 Ltr');
      expect(res.boxPcsText, '(6 pcs/ box)');
    });

    test('parses legacy inline "₹25(6 pcs/ box)" into price and boxPcsText', () {
      final res = splitPriceAndPackInfo(
        rawPrice: '₹25(6 pcs/ box)',
      );
      expect(res.priceText, '₹25.00');
      expect(res.packSizeText, '');
      expect(res.boxPcsText, '(6 pcs/ box)');
    });

    test('RelatedProductModel and Relatedproductlist parse structured API fields', () {
      final related = rpm.Data.fromJson({
        'id': 12,
        'name': 'Red Oxide Primer',
        'price': '₹25.00',
        'unit_price': 25,
        'pack_size': '1 Ltr',
        'pack_pcs': 6,
      });
      expect(related.unitPrice, 25);
      expect(related.packSize, '1 Ltr');
      expect(related.packPcs, 6);

      final pdRelated = pdm.Relatedproductlist.fromJson({
        'id': 15,
        'name': 'Luxury Emulsion',
        'price': '₹140.00',
        'unit_price': 140,
        'pack_size': '4 Ltr',
        'pack_pcs': 4,
      });
      expect(pdRelated.unitPrice, 140);
      expect(pdRelated.packSize, '4 Ltr');
      expect(pdRelated.packPcs, 4);
    });
  });

  testWidgets(
      'FrequentlyBroughtTogetherWidget renders pack size, price, and (pcs/ box) on separate lines without overflow',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final provider = ProductDetailProvider();
    provider.productDetailModel = pdm.ProductDetailModel(
      status: true,
      code: 100,
      data: pdm.Data(
        id: 1,
        name: 'Test Main Product',
        relatedproductlist: [
          pdm.Relatedproductlist(
            id: 2,
            name: 'Sky Acrylic Distemper',
            colorid: '5',
            color: 'White',
            price: '₹25.00',
            unitPrice: 25,
            packSize: '1 Ltr',
            packPcs: 6,
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FrequentlyBroughtTogetherWidget(
            width: 430,
            height: 900,
            provider: provider,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('1 Ltr'), findsOneWidget);
    expect(find.text('₹25.00'), findsOneWidget);
    expect(find.text('(6 pcs/ box)'), findsOneWidget);

    final sizeTop = tester.getTopLeft(find.text('1 Ltr'));
    final priceTop = tester.getTopLeft(find.text('₹25.00'));
    final pcsTop = tester.getTopLeft(find.text('(6 pcs/ box)'));

    expect(priceTop.dy, greaterThan(sizeTop.dy));
    expect(pcsTop.dy, greaterThan(priceTop.dy));
  });
}
