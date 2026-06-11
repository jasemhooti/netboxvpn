import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:device_info_plus/device_info_plus.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';
import '../routes/app_routes.dart';

class AuthController extends GetxController {
  final ApiService _api = ApiService();
  final StorageService _storage = StorageService();

  final Rx<UserModel?> user = Rx<UserModel?>(null);
  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;

  // onInit فقط داده‌های کش شده رو لود می‌کنه — ناوبری توی SplashScreen انجام میشه
  @override
  void onInit() {
    super.onInit();
    _loadCachedUser();
  }

  Future<void> _loadCachedUser() async {
    try {
      final loggedIn = await _storage.isLoggedIn();
      if (loggedIn) {
        user.value = await _storage.getUser();
      }
    } catch (e) {
      // نادیده بگیر
    }
  }

  Future<void> login(String username, String password) async {
    if (username.isEmpty || password.isEmpty) {
      errorMessage.value = 'نام کاربری و رمز عبور را وارد کنید';
      return;
    }

    isLoading.value = true;
    errorMessage.value = '';

    try {
      final result = await _api.login(username, password);

      if (result['success'] == true) {
        final data = result['data'];
        final userModel = UserModel.fromJson(data['user']);

        await _storage.saveToken(data['token']);
        await _storage.saveUser(userModel);
        user.value = userModel;

        // ثبت دستگاه را در پس‌زمینه انجام بده (نباید ورود را بلاک کند)
        _registerDevice();

        Get.offAllNamed(AppRoutes.home);
      } else {
        errorMessage.value = result['message'] ?? 'خطا در ورود';
      }
    } catch (e) {
      errorMessage.value = 'خطا در پردازش: ${e.toString()}';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _registerDevice() async {
    try {
      final deviceId = await _storage.getOrCreateDeviceId();
      String deviceName = 'Android';
      try {
        final androidInfo = await DeviceInfoPlugin().androidInfo;
        deviceName = '${androidInfo.brand} ${androidInfo.model}';
      } catch (_) {}

      final result = await _api.registerDevice(deviceId, deviceName);
      if (result['success'] == false) {
        final msg = result['message']?.toString() ?? '';
        if (msg.isNotEmpty) {
          final maxDevices = user.value?.maxDevices ?? 1;
          Get.dialog(
            _DeviceLimitDialog(
              message: msg,
              maxDevices: maxDevices,
              onLogout: logout,
            ),
            barrierDismissible: false,
          );
        }
      }
    } catch (_) {}
  }

  // ورود مهمان (با UUID پایدار — مستقل از androidInfo.id که روی برخی گوشی‌ها یکسان است)
  Future<void> guestLogin() async {
    isLoading.value = true;
    errorMessage.value = '';
    try {
      final deviceId = await _storage.getOrCreateDeviceId();
      String deviceName = 'guest';
      try {
        final androidInfo = await DeviceInfoPlugin().androidInfo;
        deviceName = '${androidInfo.brand} ${androidInfo.model}';
      } catch (_) {}

      final result = await _api.guestLogin(deviceId, deviceName);
      if (result['success'] == true) {
        final data = result['data'];
        final userModel = UserModel.fromJson(data['user']);
        await _storage.saveToken(data['token']);
        await _storage.saveUser(userModel);
        user.value = userModel;
        Get.offAllNamed(AppRoutes.home);
      } else {
        errorMessage.value = result['message'] ?? 'خطا در ورود مهمان';
      }
    } catch (e) {
      errorMessage.value = 'خطا در اتصال به سرور';
    } finally {
      isLoading.value = false;
    }
  }

  // ورود با کد دعوت (حجم رایگان + جایزه به دعوت‌کننده)
  Future<void> referralLogin(String code) async {
    isLoading.value = true;
    errorMessage.value = '';
    try {
      final deviceId = await _storage.getOrCreateDeviceId();
      String deviceName = 'guest';
      try {
        final androidInfo = await DeviceInfoPlugin().androidInfo;
        deviceName = '${androidInfo.brand} ${androidInfo.model}';
      } catch (_) {}

      final result =
          await _api.guestLoginWithReferral(deviceId, deviceName, code.trim());
      if (result['success'] == true) {
        final data = result['data'];
        final userModel = UserModel.fromJson(data['user']);
        await _storage.saveToken(data['token']);
        await _storage.saveUser(userModel);
        user.value = userModel;
        Get.offAllNamed(AppRoutes.home);
      } else {
        errorMessage.value = result['message'] ?? 'کد دعوت نامعتبر است';
      }
    } catch (e) {
      errorMessage.value = 'خطا در اتصال به سرور';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> refreshUser() async {
    try {
      final updated = await _api.getUserInfo();
      if (updated != null) {
        user.value = updated;
        await _storage.saveUser(updated);
      }
    } catch (_) {}
  }

  Future<void> logout() async {
    await _storage.logout();
    user.value = null;
    Get.offAllNamed(AppRoutes.login);
  }
}

// دیالوگ خطای تعداد دستگاه
class _DeviceLimitDialog extends StatelessWidget {
  final String message;
  final int maxDevices;
  final VoidCallback onLogout;
  const _DeviceLimitDialog({
    required this.message,
    required this.maxDevices,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF1e1e2e),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: const Row(
        children: [
          Icon(Icons.devices_other_rounded, color: Color(0xFFef4444)),
          SizedBox(width: 10),
          Text('محدودیت دستگاه', style: TextStyle(color: Colors.white, fontSize: 17)),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message.isNotEmpty
                ? message
                : 'این اشتراک ${maxDevices == 1 ? "تک‌کاربره" : "$maxDevices کاربره"} بوده و '
                    '${maxDevices == 1 ? "روی یک دستگاه ثبت شده" : "در $maxDevices دستگاه ثبت شده"} است.',
            style: const TextStyle(color: Color(0xFFa0aec0), fontSize: 14, height: 1.6),
          ),
          const SizedBox(height: 12),
          const Text(
            'برای افزودن دستگاه جدید با پشتیبانی تماس بگیرید.',
            style: TextStyle(color: Color(0xFF6366f1), fontSize: 13),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            Get.back();
            onLogout();
          },
          child: const Text('خروج', style: TextStyle(color: Color(0xFFef4444))),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6366f1)),
          onPressed: () => Get.back(),
          child: const Text('متوجه شدم'),
        ),
      ],
    );
  }
}
