import 'package:apni_factory/res/widgets/app_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'Fixed Blinkit card Stack preserves full width even when badge collapses',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 245,
            width: 155,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 5,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Positioned.fill(
                        child: InkWell(
                          onTap: () {},
                          child: Container(
                            width: double.infinity,
                            color: const Color(0xffFAFAFA),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: const SizedBox.expand(
                                child: AppNetworkImage(
                                  imageUrl:
                                      'https://portal.apnifactory.co.in/storage/product/Royal%20Coatex%20Water%20Based%20Cement%20Primer.jpg',
                                  width: 155,
                                  height: 140,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 6,
                        left: 6,
                        child: Builder(
                          builder: (_) => const SizedBox.shrink(),
                        ),
                      ),
                    ],
                  ),
                ),
                const Expanded(flex: 4, child: SizedBox()),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    final imgBox =
        tester.renderObject(find.byType(AppNetworkImage)) as RenderBox;
    expect(imgBox.size.width, 155.0);
    expect(imgBox.size.height, greaterThan(100.0));
  });
}
