import 'package:apni_factory/api_services/notification_services.dart';
import 'package:apni_factory/provider/notifier_provider.dart';
import 'package:apni_factory/res/app_text.dart';
import 'package:apni_factory/res/theme.dart';
import 'package:apni_factory/screens/splash_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationServices.initializePushBootstrap();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  final Widget? home;

  const MyApp({super.key, this.home});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: AppProvider.notifierProvider(),
      child: MaterialApp(
        navigatorKey: navigatorKey,
        debugShowCheckedModeBanner: false,
        title: AppText.apniFactory,
        theme: AppTheme.themeData(),
        builder: (context, child) {
          if (!kIsWeb || child == null) return child ?? const SizedBox.shrink();
          final mq = MediaQuery.of(context);
          if (mq.size.width <= 540) return child;
          const double frameWidth = 430;
          return Container(
            color: const Color(0xFF0F172A),
            alignment: Alignment.center,
            child: Container(
              width: frameWidth,
              decoration: BoxDecoration(
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.45),
                    blurRadius: 36,
                    spreadRadius: 4,
                  ),
                ],
                borderRadius: BorderRadius.circular(24),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: MediaQuery(
                  data: mq.copyWith(size: Size(frameWidth, mq.size.height)),
                  child: child,
                ),
              ),
            ),
          );
        },
        home: home ?? const SpalshScreen(),
      ),
    );
  }
}
