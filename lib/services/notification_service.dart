import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';

/// سرویس اعلان — بدون نیاز به پلاگین native
/// وقتی برنامه باز است، اعلان‌های جدید را به صورت snackbar نمایش می‌دهد
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  // GlobalKey برای نمایش SnackBar بدون context
  static final GlobalKey<ScaffoldMessengerState> messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  Future<void> init() async {}
  Future<void> requestPermission() async {}

  /// نمایش notification به صورت snackbar
  void show(String title, String body) {
    messengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            if (body.isNotEmpty)
              Text(body, style: const TextStyle(fontSize: 12)),
          ],
        ),
        backgroundColor: const Color(0xFF2D2D3F),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 4),
        margin: const EdgeInsets.all(12),
      ),
    );
  }

  /// بررسی اعلان‌های جدید و نمایش آن‌ها به صورت snackbar
  Future<void> checkAndShowNew() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastId = prefs.getInt('last_notif_id') ?? 0;

      final api = ApiService();
      final notifs = await api.getNotifications();
      if (notifs.isEmpty) return;

      int maxId = lastId;
      final newOnes = <Map<String, dynamic>>[];

      for (final n in notifs) {
        final id = (n['id'] as int? ?? 0);
        if (id > lastId) {
          newOnes.add(n as Map<String, dynamic>);
          if (id > maxId) maxId = id;
        }
      }

      for (int i = 0; i < newOnes.length && i < 2; i++) {
        final n = newOnes[i];
        show(n['title'] as String? ?? '', n['body'] as String? ?? '');
        await Future.delayed(const Duration(seconds: 1));
      }

      if (maxId > lastId) {
        await prefs.setInt('last_notif_id', maxId);
      }
    } catch (_) {}
  }
}
