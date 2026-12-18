import 'package:apni_factory/model/brand_screen_model.dart';
import 'package:apni_factory/model/product_list_by_category_model.dart' as subcat_model;
import 'package:apni_factory/provider/product_category_list_screen_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ProductCategoryListScreenProvider.resetState clears stale company model from previous visit', () {
    final provider = ProductCategoryListScreenProvider();
    provider.productListBySubCategoryScreenModel =
        subcat_model.ProductListByCategoryScreenModel(
      status: true,
      code: 100,
      data: subcat_model.Data(
        companyId: 50,
        companyName: 'SUVIDHA PAINTS',
        brandname: 'Suvidha',
      ),
    );
    provider.selectedBid = 123;
    provider.selectedSid = 45;
    provider.selectedCmpid = 50;

    provider.resetState();

    expect(provider.productListBySubCategoryScreenModel, isNull);
    expect(provider.productCategoryListScreenModel, isNull);
    expect(provider.selectedBid, 0);
    expect(provider.selectedSid, 0);
    expect(provider.selectedCmpid, 0);
  });

  test('Brand.fromJson parses category_ids list for multi-category brands', () {
    final brand = Brand.fromJson({
      'id': 352,
      'company_id': 103,
      'name': 'ABSON',
      'category_id': 40,
      'category_ids': [40, 95],
      'type': 'Registered',
      'status': 1,
    });

    expect(brand.id, 352);
    expect(brand.companyId, 103);
    expect(brand.name, 'ABSON');
    expect(brand.categoryIds, [40, 95]);
  });
}
