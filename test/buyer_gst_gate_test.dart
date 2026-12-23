import 'package:apni_factory/model/get_profile_model.dart' as profile_model;
import 'package:apni_factory/model/order_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Mandatory Buyer GST Gate Models', () {
    test('Data.isGstVerified requires valid 15-digit GSTIN and verified flag', () {
      final unverified = profile_model.Data.fromJson({
        'id': 10,
        'gstorpan': '08AAACA3622K1ZV',
        'gst_verified': false,
      });
      expect(unverified.isGstVerified, isFalse);

      final panOnly = profile_model.Data.fromJson({
        'id': 11,
        'gstorpan': 'ABCDE1234F',
        'gst_verified': true,
      });
      expect(panOnly.isGstVerified, isFalse);

      final verifiedFlag = profile_model.Data.fromJson({
        'id': 12,
        'gstorpan': '08aaaca3622k1zv',
        'gst_verified': 1,
        'gst_legal_name': 'APEX TRADERS PVT LTD',
      });
      expect(verifiedFlag.isGstVerified, isTrue);
      expect(verifiedFlag.gstLegalName, 'APEX TRADERS PVT LTD');

      final verifiedByTimestamp = profile_model.Data.fromJson({
        'id': 13,
        'gstorpan': '08AAACA3622K1ZV',
        'gst_verified_at': '2026-12-23 14:00:00',
      });
      expect(verifiedByTimestamp.isGstVerified, isTrue);
    });

    test('OrderModel parses gst_verification_required 422 payload safely', () {
      final model = OrderModel.fromJson({
        'status': false,
        'code': 422,
        'gst_verification_required': true,
        'msg': 'Verified 15-digit GST number is mandatory before placing an order.',
        'data': {
          'customer_id': 6,
          'gstorpan': '',
          'gst_verified': false,
        },
      });
      expect(model.status, isFalse);
      expect(model.code, 422);
      expect(model.gstVerificationRequired, isTrue);
      expect(model.msg, contains('mandatory'));
    });
  });
}
