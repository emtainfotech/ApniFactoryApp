import 'package:apni_factory/main.dart';
import 'package:apni_factory/screens/Coupon_offer_screen.dart';
import 'package:apni_factory/screens/brand_notification_screen.dart';
import 'package:apni_factory/screens/category_screen.dart';
import 'package:apni_factory/screens/description_page_screen.dart';
import 'package:apni_factory/screens/notification_screen.dart';
import 'package:apni_factory/screens/order_history_screen.dart';
import 'package:apni_factory/screens/track_order_screen.dart';
import 'package:apni_factory/screens/wishlist_screen.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class NotificationServices {
  static final NotificationServices _instance = NotificationServices._internal();
  factory NotificationServices() => _instance;
  NotificationServices._internal();

  static Future<void> initializePushBootstrap() async {}
  static Future<void> scheduleBackgroundSync() async {}
  static Future<void> markBgSeenUpTo(int maxId) async {}
  static Future<void> ensureChannelCreated() async {}

  Future<void> init(BuildContext context) async {}
  Future<void> requestNotificationPermission() async {}
  Future<String> getDeviceToken() async => '';
  Future<void> syncFcmToken({String? overrideToken}) async {}
  void isTokenRefresh(BuildContext context) {}

  void handleNotificationNavigation(Map<String, dynamic> data) {
    final String? screen = data['screen']?.toString().toLowerCase().trim();
    final String? screenId = data['screenid']?.toString().trim();

    if (screen == null || screen.isEmpty || screen == 'none') {
      navigatorKey.currentState?.push(
        MaterialPageRoute(builder: (_) => const NotificationScreen()),
      );
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      switch (screen) {
        case 'product':
          if (screenId != null && int.tryParse(screenId) != null) {
            navigatorKey.currentState?.push(
              MaterialPageRoute(
                builder: (_) => DescriptionPageScreen(
                  productId: int.parse(screenId),
                  colorId: '0',
                ),
              ),
            );
          }
          break;
        case 'category':
          if (screenId != null && int.tryParse(screenId) != null) {
            navigatorKey.currentState?.push(
              MaterialPageRoute(
                builder: (_) => CategoryScreen(mid: int.parse(screenId)),
              ),
            );
          }
          break;
        case 'orderdetail':
        case 'track_order':
          if (screenId != null && screenId.isNotEmpty) {
            navigatorKey.currentState?.push(
              MaterialPageRoute(
                builder: (_) => TrackOrderScreen(orderid: screenId),
              ),
            );
          }
          break;
        case 'orders':
        case 'order_history':
          navigatorKey.currentState?.push(
            MaterialPageRoute(builder: (_) => const OrderHistoryScreen()),
          );
          break;
        case 'wishlist':
          navigatorKey.currentState?.push(
            MaterialPageRoute(builder: (_) => const WishlistScreen()),
          );
          break;
        case 'coupon':
        case 'offers':
          navigatorKey.currentState?.push(
            MaterialPageRoute(
              builder: (_) => const CouponOfferScreen(couponof: 'customer'),
            ),
          );
          break;
        case 'brand':
        case 'branddetail':
          if (screenId != null && screenId.isNotEmpty) {
            navigatorKey.currentState?.push(
              MaterialPageRoute(
                builder: (_) => BrandNotificationScreen(brandid: screenId),
              ),
            );
          }
          break;
        case 'web':
        case 'url':
          if (screenId != null && screenId.isNotEmpty) {
            final uri = Uri.tryParse(screenId);
            if (uri != null) {
              launchUrl(uri, mode: LaunchMode.externalApplication);
            }
          }
          break;
        default:
          navigatorKey.currentState?.push(
            MaterialPageRoute(builder: (_) => const NotificationScreen()),
          );
          break;
      }
    });
  }
}
