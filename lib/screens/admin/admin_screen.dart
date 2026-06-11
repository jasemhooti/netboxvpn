import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/theme/app_theme.dart';
import '../../routes/app_routes.dart';
import '../../services/api_service.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  Map<String, dynamic> _stats = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    _stats = await ApiService().adminGetStats();
    setState(() => _loading = false);
  }

  String _fmt(dynamic v) {
    final n = (v as num?)?.toInt() ?? 0;
    return n.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(
        title: const Text('پنل مدیریت'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ─── آمار کلی ───
              const Text('آمار کلی', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              if (_loading)
                const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
              else
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  childAspectRatio: 1.6,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  children: [
                    _statCard('کاربران آنلاین', _stats['online_users'], Icons.wifi_rounded, const Color(0xFF10b981)),
                    _statCard('کل کاربران', _stats['total_users'], Icons.people_rounded, AppTheme.primaryColor),
                    _statCard('منقضی (زمان)', _stats['expired_time'], Icons.timer_off_rounded, const Color(0xFFf59e0b)),
                    _statCard('منقضی (حجم)', _stats['expired_traffic'], Icons.data_usage_rounded, AppTheme.errorColor),
                  ],
                ),
              const SizedBox(height: 28),

              // ─── منوی مدیریت ───
              const Text('مدیریت', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              _menuItem(Icons.people_alt_rounded, 'مدیریت کاربران', 'مشاهده، جستجو و ویرایش کاربران',
                  AppTheme.primaryColor, () => Get.toNamed(AppRoutes.adminUsers)),
              _menuItem(Icons.mark_unread_chat_alt_rounded, 'پیام همگانی', 'ارسال اطلاعیه به همه یا یک کاربر',
                  const Color(0xFF6366f1), () => Get.toNamed(AppRoutes.adminBroadcast)),
              _menuItem(Icons.group_off_rounded, 'کاربران منقضی', 'کاربرانی که اشتراکشان تمام شده',
                  const Color(0xFFf59e0b), () => Get.toNamed(AppRoutes.adminExpired)),
              _menuItem(Icons.settings_rounded, 'تنظیمات', 'اشتراک اضطراری، ربات تلگرام و...',
                  const Color(0xFF10b981), () => Get.toNamed(AppRoutes.adminSettings)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statCard(String label, dynamic value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 22),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_fmt(value),
                  style: TextStyle(color: color, fontSize: 22, fontWeight: FontWeight.bold)),
              Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _menuItem(IconData icon, String title, String subtitle, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.darkCard,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  Text(subtitle, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary),
          ],
        ),
      ),
    );
  }
}
