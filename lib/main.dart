import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'core/theme/app_theme.dart';
import 'core/constants/app_constants.dart';
import 'routes/app_routes.dart';
import 'routes/app_pages.dart';
import 'controllers/auth_controller.dart';
import 'controllers/vpn_controller.dart';
import 'controllers/earn_controller.dart';
import 'services/notification_service.dart';
import 'services/api_service.dart';

@pragma('vm:entry-point')
Future<void> _firebaseBgHandler(RemoteMessage message) async {
  // پیام‌های پس‌زمینه را خود سیستم اندروید نمایش می‌دهد؛ کار اضافه‌ای لازم نیست
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await SharedPreferences.getInstance();
  } catch (_) {}

  // راه‌اندازی Firebase و نوتیفیکیشن (FCM v1)
  try {
    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(_firebaseBgHandler);
    final fm = FirebaseMessaging.instance;
    await fm.requestPermission(alert: true, badge: true, sound: true);
    // پیام هنگام باز بودن اپ → نمایش داخل‌برنامه‌ای
    FirebaseMessaging.onMessage.listen((m) {
      final n = m.notification;
      if (n != null) {
        NotificationService().show(n.title ?? '', n.body ?? '');
      }
    });
    // تغییر توکن → ثبت دوباره روی سرور
    fm.onTokenRefresh.listen((t) {
      ApiService().registerFcmToken(t);
    });
  } catch (_) {}

  // کنترلرها را global و permanent ثبت کن
  Get.put<AuthController>(AuthController(), permanent: true);
  Get.put<VpnController>(VpnController(), permanent: true);
  Get.put<EarnController>(EarnController(), permanent: true);

  runApp(const NetboxVPNApp());
}

class NetboxVPNApp extends StatelessWidget {
  const NetboxVPNApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.dark,
      initialRoute: AppRoutes.splash,
      getPages: AppPages.pages,
      defaultTransition: Transition.fadeIn,
      scaffoldMessengerKey: NotificationService.messengerKey,
    );
  }
}
