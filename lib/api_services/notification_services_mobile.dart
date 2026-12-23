import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'package:apni_factory/api_services/api_client.dart';
import 'package:apni_factory/api_services/api_end_point.dart';
import 'package:apni_factory/main.dart';
import 'package:apni_factory/screens/brand_notification_screen.dart';
import 'package:apni_factory/screens/category_screen.dart';
import 'package:apni_factory/screens/Coupon_offer_screen.dart';
import 'package:apni_factory/screens/description_page_screen.dart';
import 'package:apni_factory/screens/notification_screen.dart';
import 'package:apni_factory/screens/order_history_screen.dart';
import 'package:apni_factory/screens/track_order_screen.dart';
import 'package:apni_factory/screens/wishlist_screen.dart';
import 'package:apni_factory/shared_pref.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:url_launcher/url_launcher.dart';

// Helper to download image bytes for BigPicture notification banner
Future<Uint8List?> _downloadNotificationImageBytes(String url) async {
  try {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 5);
    final request = await client
        .getUrl(Uri.parse(url))
        .timeout(const Duration(seconds: 8));
    final response = await request.close().timeout(const Duration(seconds: 8));
    if (response.statusCode == 200) {
      return await consolidateHttpClientResponseBytes(response)
          .timeout(const Duration(seconds: 8));
    }
  } catch (e) {
    if (kDebugMode) {
      log("Failed to download notification banner: $e");
    }
  }
  return null;
}

// Top-level Background Message Handler (Runs when app is killed/offline/background)
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (_) {}

  log("📩 Background FCM Message Received: ${message.messageId} | Data: ${message.data}");

  final FlutterLocalNotificationsPlugin localPlugin = FlutterLocalNotificationsPlugin();
  const AndroidInitializationSettings androidInit =
      AndroidInitializationSettings("@mipmap/ic_launcher");
  await localPlugin.initialize(const InitializationSettings(android: androidInit));

  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    "high_importance_channel",
    "High Importance Notification",
    description: "This channel is used for important notification",
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
  );

  await localPlugin
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);

  // If FCM already included a system notification payload, Android's native
  // FirebaseMessagingService automatically renders it in the mobile Notification Center
  // (even when the app is closed). Only render a local notification here for data-only pushes.
  if (message.notification != null) {
    return;
  }

  String? title = message.data['title']?.toString();
  String? body = (message.data['body'] ?? message.data['msg'])?.toString();
  String? imageUrl = (message.data['image'] ?? message.data['banner'])?.toString();

  if ((title != null && title.isNotEmpty) || (body != null && body.isNotEmpty)) {
    BigPictureStyleInformation? bigPictureStyle;
    if (imageUrl != null && imageUrl.isNotEmpty && imageUrl.startsWith('http')) {
      final bytes = await _downloadNotificationImageBytes(imageUrl);
      if (bytes != null) {
        final ByteArrayAndroidBitmap bitmap = ByteArrayAndroidBitmap(bytes);
        bigPictureStyle = BigPictureStyleInformation(
          bitmap,
          contentTitle: title,
          summaryText: body,
          hideExpandedLargeIcon: true,
        );
      }
    }

    AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      channel.id,
      channel.name,
      channelDescription: channel.description,
      importance: Importance.max,
      priority: Priority.high,
      styleInformation: bigPictureStyle,
      icon: '@mipmap/ic_launcher',
      playSound: true,
      enableVibration: true,
    );

    await localPlugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      NotificationDetails(android: androidDetails),
      payload: jsonEncode(message.data),
    );
  }
}

class NotificationServices {
  static final NotificationServices _instance = NotificationServices._internal();
  factory NotificationServices() => _instance;
  NotificationServices._internal();

  bool _listenersInitialized = false;

  FirebaseMessaging? get _messaging =>
      Firebase.apps.isEmpty ? null : FirebaseMessaging.instance;

  final FlutterLocalNotificationsPlugin _localNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel channel = AndroidNotificationChannel(
    "high_importance_channel",
    "High Importance Notification",
    description: "This channel is used for important notification",
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
  );

  static const MethodChannel _bgNotifChannel =
      MethodChannel('com.app.apnifactory/bg_notif');

  static Future<void> scheduleBackgroundSync() async {
    try {
      await _bgNotifChannel.invokeMethod('scheduleSync');
    } catch (_) {}
  }

  static Future<void> markBgSeenUpTo(int maxId) async {
    try {
      await _bgNotifChannel.invokeMethod('markSeenUpTo', {'maxId': maxId});
    } catch (_) {}
  }

  static Future<void> initializePushBootstrap() async {
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      await ensureChannelCreated();
    } catch (_) {}
  }

  static Future<void> ensureChannelCreated() async {
    final FlutterLocalNotificationsPlugin plugin = FlutterLocalNotificationsPlugin();
    await plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  Future<void> init(BuildContext context) async {
    await scheduleBackgroundSync();
    if (_messaging == null) {
      return;
    }
    await requestNotificationPermission();
    await firebaseInit();
    await setupInteractedMessage();
    await syncFcmToken();
    if (context.mounted) {
      isTokenRefresh(context);
    }
  }

  Future<void> requestNotificationPermission() async {
    final messaging = _messaging;
    if (messaging == null) return;
    NotificationSettings settings = await messaging.requestPermission(
      alert: true,
      announcement: true,
      badge: true,
      carPlay: true,
      criticalAlert: true,
      provisional: true,
      sound: true,
    );

    // Explicitly request Android 13+ POST_NOTIFICATIONS runtime permission
    try {
      await _localNotificationsPlugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
    } catch (_) {}

    if (kDebugMode) {
      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        log("Notification permission granted");
      } else if (settings.authorizationStatus ==
          AuthorizationStatus.provisional) {
        log("Provisional notification permission granted");
      } else {
        log("Notification permission denied");
      }
    }
  }

  Future<void> firebaseInit() async {
    if (_listenersInitialized) {
      return;
    }
    _listenersInitialized = true;

    const AndroidInitializationSettings androidInitializationSetting =
        AndroidInitializationSettings("@mipmap/ic_launcher");

    const InitializationSettings initializationSettings =
        InitializationSettings(android: androidInitializationSetting);

    await _localNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (response) {
        if (response.payload != null) {
          try {
            final Map<String, dynamic> data = jsonDecode(response.payload!);
            log("🔔 Local notification clicked with payload: $data");
            handleNotificationNavigation(data);
          } catch (e) {
            log("Error parsing notification payload: $e");
          }
        }
      },
    );

    await _localNotificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    // Ensure foreground notifications also display cleanly in system tray when enabled
    await _messaging?.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    // Foreground message handler
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      log("📩 Foreground Message Received: ${message.notification?.title ?? message.data['title']}");
      showNotification(message);
    });

    // Background notification tap
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      log("📩 Background notification tapped: ${message.data}");
      handleNotificationNavigation(message.data);
    });
  }

  Future<void> setupInteractedMessage() async {
    final messaging = _messaging;
    if (messaging == null) return;
    RemoteMessage? message = await messaging.getInitialMessage();
    if (message != null) {
      if (kDebugMode) {
        log("Cold-start notification tapped");
      }
      handleNotificationNavigation(message.data);
    }
  }

  Future<void> showNotification(RemoteMessage message) async {
    String? title = message.notification?.title ?? message.data['title'];
    String? body = message.notification?.body ?? message.data['body'] ?? message.data['msg'];
    String? imageUrl = message.notification?.android?.imageUrl ??
        message.data['image'] ??
        message.data['banner'];

    BigPictureStyleInformation? bigPictureStyle;
    if (imageUrl != null && imageUrl.isNotEmpty && imageUrl.startsWith('http')) {
      final bytes = await _downloadNotificationImageBytes(imageUrl);
      if (bytes != null) {
        final ByteArrayAndroidBitmap bitmap = ByteArrayAndroidBitmap(bytes);
        bigPictureStyle = BigPictureStyleInformation(
          bitmap,
          contentTitle: title,
          summaryText: body,
          hideExpandedLargeIcon: true,
        );
      }
    }

    AndroidNotificationDetails androidNotificationDetails = AndroidNotificationDetails(
      channel.id,
      channel.name,
      channelDescription: channel.description,
      importance: Importance.max,
      priority: Priority.high,
      styleInformation: bigPictureStyle,
      icon: '@mipmap/ic_launcher',
      playSound: true,
    );

    final NotificationDetails notificationDetails =
        NotificationDetails(android: androidNotificationDetails);

    await _localNotificationsPlugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      notificationDetails,
      payload: jsonEncode(message.data),
    );
  }

  // Deep Link Navigator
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
                  colorId: "0",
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
            MaterialPageRoute(builder: (_) => const CouponOfferScreen(couponof: "customer")),
          );
          break;

        case 'brand':
        case 'branddetail':
          if (screenId != null && screenId.isNotEmpty) {
            navigatorKey.currentState?.push(
              MaterialPageRoute(builder: (_) => BrandNotificationScreen(brandid: screenId)),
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

  Future<String> getDeviceToken() async {
    final messaging = _messaging;
    if (messaging == null) return '';
    try {
      String? token = await messaging.getToken();
      return token ?? '';
    } catch (_) {
      return '';
    }
  }

  Future<void> syncFcmToken({String? overrideToken}) async {
    try {
      final bool isLoggedIn = await SharedPref.getIsLoggedIn();
      final String userId = await SharedPref.getUserLoginId();
      if (!isLoggedIn || userId.isEmpty) {
        return;
      }

      final String token = (overrideToken != null && overrideToken.isNotEmpty)
          ? overrideToken
          : await getDeviceToken();
      if (token.isEmpty) {
        return;
      }

      await ApiClient.instance.dio.post(
        '${ApiEndPoint.baseUrl}customer/update-fcm-token',
        data: {
          'customer_id': userId,
          'token': token,
        },
      );
      log("🔔 Synced customer FCM token to backend for #$userId");
    } catch (e) {
      log("FCM token sync skipped: $e");
    }
  }

  void isTokenRefresh(BuildContext context) {
    final messaging = _messaging;
    if (messaging == null) return;
    messaging.onTokenRefresh.listen((newToken) async {
      await syncFcmToken(overrideToken: newToken);
    });
  }
}
