import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/earn_controller.dart';
import '../../controllers/vpn_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../models/user_model.dart';
import '../../routes/app_routes.dart';
import '../../services/api_service.dart';
import '../../services/notification_service.dart';
import 'widgets/connect_button.dart';
import 'widgets/server_card.dart';
import 'widgets/traffic_widget.dart';
import 'widgets/status_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final ApiService _api = ApiService();
  bool _hasUpdate = false;
  Timer? _earnTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkUpdate();
    _checkNotifications();
    _registerFcm();
    // بار اول تنظیمات earn رو بخون
    Get.find<EarnController>().fetchSettings();
    // هر ۳۰ ثانیه یک بار تازه‌سازی کن تا تغییرات ادمین بلافاصله اثر بذارن
    _earnTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      Get.find<EarnController>().fetchSettings();
    });
  }

  @override
  void dispose() {
    _earnTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkNotifications();
      // وقتی اپ از background برمی‌گرده هم تازه‌سازی شه
      Get.find<EarnController>().fetchSettings();
    }
  }

  Future<void> _registerFcm() async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await _api.registerFcmToken(token);
      }
    } catch (_) {}
  }

  Future<void> _checkUpdate() async {
    try {
      final info = await _api.getUpdateInfo();
      if (info == null) return;
      final active = info['active'] == true;
      final serverVersion = info['version'] as String? ?? '';
      final currentVersion = AppConstants.appVersion;
      // اگر نسخه سرور بزرگ‌تر از نسخه فعلی باشد، badge نشان بده
      if (active && serverVersion.isNotEmpty && serverVersion != currentVersion) {
        if (mounted) setState(() => _hasUpdate = true);
      }
    } catch (_) {}
  }

  Future<void> _checkNotifications() async {
    try {
      await NotificationService().checkAndShowNew();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final AuthController authController = Get.find<AuthController>();
    final VpnController vpnController = Get.find<VpnController>();

    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(
        title: const Text('NetboxVPN'),
        actions: [
          // آیکون بروزرسانی با badge قرمز
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.system_update_rounded),
                onPressed: () => Get.toNamed(AppRoutes.update),
                tooltip: 'بروزرسانی',
              ),
              if (_hasUpdate)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.newspaper_rounded),
            onPressed: () => Get.toNamed(AppRoutes.news),
          ),
          IconButton(
            icon: const Icon(Icons.person_rounded),
            onPressed: () => Get.toNamed(AppRoutes.profile),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await authController.refreshUser();
          await _checkUpdate();
          await _checkNotifications();
        },
        color: AppTheme.primaryColor,
        backgroundColor: AppTheme.darkCard,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              // وضعیت حساب
              Obx(() {
                final user = authController.user.value;
                if (user != null) return StatusCard(user: user);
                return const SizedBox.shrink();
              }),
              const SizedBox(height: 20),

              // دکمه اتصال
              Obx(() => ConnectButton(
                status: vpnController.status.value,
                connectionTime: vpnController.connectionTime,
                onTap: () => vpnController.toggleConnection(),
              )),
              const SizedBox(height: 20),

              // انتخاب سرور
              Obx(() => ServerCard(
                server: vpnController.selectedServer.value,
                onTap: () => Get.toNamed(AppRoutes.servers),
              )),
              const SizedBox(height: 20),

              // آمار ترافیک
              Obx(() {
                if (!vpnController.isConnected) return const SizedBox.shrink();
                return TrafficWidget(
                  uploadSpeed: vpnController.uploadSpeed.value,
                  downloadSpeed: vpnController.downloadSpeed.value,
                  uploadTotal: UserModel.formatBytes(vpnController.uploadBytes.value),
                  downloadTotal: UserModel.formatBytes(vpnController.downloadBytes.value),
                );
              }),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBottomNav() {
    // دکمه «کسب درآمد» برای کاربران نماینده مخفی است
    return Obx(() {
      final isReseller = Get.find<AuthController>().user.value?.isReseller ?? false;
      final items = <BottomNavigationBarItem>[
        const BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'خانه'),
        if (!isReseller)
          const BottomNavigationBarItem(
              icon: Icon(Icons.emoji_events_rounded), label: 'کسب درآمد'),
        const BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart_rounded), label: 'مدیریت مصرف'),
        const BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'پروفایل'),
      ];
      return Container(
        decoration: const BoxDecoration(
          color: AppTheme.darkCard,
          border: Border(top: BorderSide(color: AppTheme.darkCard2)),
        ),
        child: BottomNavigationBar(
          backgroundColor: Colors.transparent,
          selectedItemColor: AppTheme.primaryColor,
          unselectedItemColor: AppTheme.textSecondary,
          elevation: 0,
          currentIndex: 0,
          type: BottomNavigationBarType.fixed,
          onTap: (index) {
            if (isReseller) {
              if (index == 1) Get.toNamed(AppRoutes.usage);
              if (index == 2) Get.toNamed(AppRoutes.profile);
            } else {
              if (index == 1) Get.toNamed(AppRoutes.earn);
              if (index == 2) Get.toNamed(AppRoutes.usage);
              if (index == 3) Get.toNamed(AppRoutes.profile);
            }
          },
          items: items,
        ),
      );
    });
  }
}
