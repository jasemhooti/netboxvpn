import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/auth_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../models/plan_model.dart';
import '../../services/api_service.dart';
import '../../routes/app_routes.dart';

class PlansScreen extends StatefulWidget {
  const PlansScreen({super.key});

  @override
  State<PlansScreen> createState() => _PlansScreenState();
}

class _PlansScreenState extends State<PlansScreen> {
  List<PlanModel> _plans = [];
  Map<String, dynamic> _emergency = {};
  bool _loading = true;
  bool _emergencyLoading = false;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    final results = await Future.wait([
      ApiService().getPlans(),
      ApiService().getEmergencyPlan(),
    ]);
    _plans = results[0] as List<PlanModel>;
    _emergency = results[1] as Map<String, dynamic>;
    setState(() => _loading = false);
  }

  // نمایش اشتراک اضطراری فقط وقتی کاربر اشتراک فعال ندارد
  bool get _showEmergency {
    if (_emergency.isEmpty) return false;
    final active = _emergency['active'] ?? false;
    if (!active) return false;
    final user = Get.find<AuthController>().user.value;
    if (user == null) return false;
    return !user.isActive || user.isExpired || !user.hasTraffic;
  }

  String _fmtBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    if (bytes < 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(0)} MB';
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  Future<void> _buyEmergency() async {
    final price = (_emergency['price'] as num?)?.toInt() ?? 0;
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        backgroundColor: AppTheme.darkCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('اشتراک اضطراری', style: TextStyle(color: Colors.white)),
        content: Text(
          price == 0
              ? 'اشتراک اضطراری رایگان است.\nادامه می‌دهید؟'
              : 'مبلغ ${price.toString().replaceAllMapped(RegExp(r"(\d)(?=(\d{3})+\$)"), (m) => "${m[1]},")} تومان از کیف پول کسر می‌شود.',
          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 14),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: const Text('انصراف')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFef4444)),
            onPressed: () => Get.back(result: true),
            child: const Text('فعال‌سازی'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _emergencyLoading = true);
    final result = await ApiService().purchaseEmergencyPlan();
    setState(() => _emergencyLoading = false);

    if (result['success'] == true) {
      try { await Get.find<AuthController>().refreshUser(); } catch (_) {}
      Get.snackbar('فعال شد', result['message'] ?? 'اشتراک اضطراری فعال شد',
          backgroundColor: const Color(0xFFef4444).withOpacity(0.85),
          duration: const Duration(seconds: 4));
      _loadAll();
    } else {
      Get.snackbar('خطا', result['message'] ?? 'خطایی رخ داد',
          backgroundColor: AppTheme.errorColor.withOpacity(0.8));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(title: const Text('خرید اشتراک')),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
          : RefreshIndicator(
              onRefresh: _loadAll,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'پلن مناسب خود را انتخاب کنید',
                      style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
                    ),
                    const SizedBox(height: 20),

                    // اشتراک اضطراری — اولین گزینه، فقط برای کاربران بدون اشتراک فعال
                    if (_showEmergency) ...[
                      _buildEmergencyCard(),
                      const SizedBox(height: 8),
                      const Divider(color: AppTheme.darkCard2),
                      const SizedBox(height: 8),
                    ],

                    ..._plans.map((plan) => _buildPlanCard(plan)),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildEmergencyCard() {
    final dataBytes = (_emergency['data_limit'] as num?)?.toInt() ?? 0;
    final price = (_emergency['price'] as num?)?.toInt() ?? 0;
    final desc = _emergency['description']?.toString() ?? '';

    return GestureDetector(
      onTap: _emergencyLoading ? null : _buyEmergency,
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              const Color(0xFFef4444).withOpacity(0.3),
              AppTheme.darkCard,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFef4444)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.emergency_rounded, color: Color(0xFFef4444), size: 22),
                const SizedBox(width: 8),
                const Text(
                  'اشتراک اضطراری',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFef4444),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text('اضطراری',
                      style: TextStyle(color: Colors.white, fontSize: 11)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              desc.isNotEmpty ? desc : 'برای کاربرانی که اشتراک فعال ندارند — بدون نیاز به تلگرام',
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12, height: 1.4),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _buildFeature(Icons.data_usage_rounded, _fmtBytes(dataBytes)),
                const SizedBox(width: 16),
                _buildFeature(Icons.flash_on_rounded, 'فعال فوری'),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text(
                  price == 0 ? 'رایگان' : '${price.toString().replaceAllMapped(RegExp(r"(\d)(?=(\d{3})+\$)"), (m) => "${m[1]},")} تومان',
                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                if (_emergencyLoading)
                  const SizedBox(height: 20, width: 20,
                      child: CircularProgressIndicator(color: Color(0xFFef4444), strokeWidth: 2.5))
                else
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFef4444),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text('فعال‌سازی',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlanCard(PlanModel plan) {
    return GestureDetector(
      onTap: () => Get.toNamed(AppRoutes.purchase, arguments: plan),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: plan.isPopular
              ? LinearGradient(
                  colors: [AppTheme.primaryColor.withOpacity(0.3), AppTheme.darkCard],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: plan.isPopular ? null : AppTheme.darkCard,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: plan.isPopular ? AppTheme.primaryColor : AppTheme.darkCard2,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(plan.name,
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                const Spacer(),
                if (plan.isPopular)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                        color: AppTheme.primaryColor, borderRadius: BorderRadius.circular(20)),
                    child: const Text('پیشنهادی',
                        style: TextStyle(color: Colors.white, fontSize: 11)),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _buildFeature(Icons.data_usage_rounded, plan.dataFormatted),
                const SizedBox(width: 16),
                _buildFeature(Icons.calendar_today_rounded, '${plan.durationDays} روز'),
                const SizedBox(width: 16),
                _buildFeature(Icons.devices_rounded, '${plan.maxDevices} دستگاه'),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text(plan.priceFormatted,
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                      color: AppTheme.primaryColor, borderRadius: BorderRadius.circular(12)),
                  child: const Text('خرید',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeature(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: AppTheme.primaryColor, size: 14),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
      ],
    );
  }
}
