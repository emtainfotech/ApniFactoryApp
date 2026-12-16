import 'package:flutter/material.dart';

class NotificationServices {
  static Future<void> initializePushBootstrap() async {}
  static Future<void> scheduleBackgroundSync() async {}
  static Future<void> markBgSeenUpTo(int maxId) async {}
  static Future<void> ensureChannelCreated() async {}

  Future<void> init(BuildContext context) async {}
  Future<void> requestNotificationPermission() async {}
  Future<String> getDeviceToken() async => '';
  Future<void> syncFcmToken({String? overrideToken}) async {}
  void isTokenRefresh(BuildContext context) {}
  void handleNotificationNavigation(Map<String, dynamic> data) {}
}
