import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../controllers/auth_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../routes/app_routes.dart';
import '../../services/api_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int _walletBalance = 0;
  String _referralCode = '';
  int _referralCount = 0;

  @override
  void initState() {
    super.initState();
    _loadWalletBalance();
    _loadReferral();
  }

  Future<void> _loadWalletBalance() async {
    final data = await ApiService().getWallet();
    if (mounted) {
      setState(() => _walletBalance = (data['balance'] as num?)?.toInt() ?? 0);
    }
  }

  Future<void> _loadReferral() async {
    final data = await ApiService().getReferralInfo();
    if (mounted) {
      setState(() {
        _referralCode = (data['code'] ?? '').toString();
        _referralCount = (data['referral_count'] as num?)?.toInt() ?? 0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AuthController auth = Get.find<AuthController>();

    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(title: const Text('پروفایل')),
      body: Obx(() {
        final user = auth.user.value;
        if (user == null) return const SizedBox.shrink();

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              // آواتار
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    user.username.isNotEmpty
                        ? user.username[0].toUpperCase()
                        : 'U',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                user.username,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: user.isActive
                      ? AppTheme.successColor.withOpacity(0.2)
                      : AppTheme.errorColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  user.isActive ? 'فعال' : 'غیرفعال',
                  style: TextStyle(
                    color: user.isActive ? AppTheme.successColor : AppTheme.errorColor,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // اطلاعات حجم
              _buildInfoCard([
                _buildInfoRow('حجم کل', user.dataLimitFormatted, Icons.data_usage_rounded),
                _buildInfoRow('مصرف شده', user.usedTrafficFormatted, Icons.trending_up_rounded),
                _buildInfoRow('باقیمانده', user.remainingFormatted, Icons.battery_charging_full_rounded),
                if (user.expireDate != null)
                  _buildInfoRow(
                    'انقضا',
                    user.expiryText,
                    Icons.schedule_rounded,
                  ),
                _buildInfoRow(
                  'حداکثر دستگاه',
                  '${user.maxDevices} دستگاه',
                  Icons.devices_rounded,
                  onTap: () => Get.toNamed(AppRoutes.devices),
                ),
              ]),
              const SizedBox(height: 16),

              // کد دعوت (رفرال)
              _buildReferralCard(),

              // کپی نام کاربری
              _buildActionTile(
                icon: Icons.copy_rounded,
                title: 'کپی نام کاربری',
                onTap: () {
                  Clipboard.setData(ClipboardData(text: user.username));
                  Get.snackbar('کپی شد', 'نام کاربری کپی شد');
                },
              ),

              // خرید اشتراک
              _buildActionTile(
                icon: Icons.shopping_cart_rounded,
                title: 'خرید اشتراک',
                color: AppTheme.primaryColor,
                onTap: () => Get.toNamed(AppRoutes.plans),
              ),

              // کیف پول
              _buildActionTile(
                icon: Icons.account_balance_wallet_rounded,
                title: 'کیف پول',
                subtitle: _walletBalance > 0
                    ? '${_walletBalance.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},')} تومان'
                    : 'موجودی: صفر',
                color: const Color(0xFF10b981),
                onTap: () => Get.toNamed(AppRoutes.wallet)
                    ?.then((_) => _loadWalletBalance()),
              ),

              // تیکت پشتیبانی
              _buildActionTile(
                icon: Icons.support_agent_rounded,
                title: 'تیکت‌های پشتیبانی',
                onTap: () => Get.toNamed(AppRoutes.tickets),
              ),

              const SizedBox(height: 16),

              // پنل ادمین — فقط برای ادمین‌ها
              if (auth.user.value?.isAdmin == true) ...[
                _buildActionTile(
                  icon: Icons.admin_panel_settings_rounded,
                  title: 'پنل مدیریت',
                  color: const Color(0xFFf59e0b),
                  onTap: () => Get.toNamed(AppRoutes.admin),
                ),
                const SizedBox(height: 16),
              ],

              // خروج
              _buildActionTile(
                icon: Icons.logout_rounded,
                title: 'خروج از حساب',
                color: AppTheme.errorColor,
                onTap: () => _confirmLogout(auth),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildInfoCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(children: children),
    );
  }

  Widget _buildInfoRow(String label, String value, IconData icon, {VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: AppTheme.primaryColor, size: 20),
            const SizedBox(width: 12),
            Text(label, style: const TextStyle(color: AppTheme.textSecondary)),
            const Spacer(),
            Text(
              value,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
            if (onTap != null) ...[
              const SizedBox(width: 6),
              const Icon(Icons.chevron_left_rounded, color: AppTheme.textSecondary, size: 18),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color color = AppTheme.textSecondary,
    String? subtitle,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.darkCard,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: subtitle != null
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: TextStyle(color: color, fontSize: 15)),
                        const SizedBox(height: 2),
                        Text(subtitle,
                            style: const TextStyle(
                                color: AppTheme.textSecondary, fontSize: 12)),
                      ],
                    )
                  : Text(title, style: TextStyle(color: color, fontSize: 15)),
            ),
            Icon(Icons.chevron_right_rounded, color: color.withOpacity(0.5)),
          ],
        ),
      ),
    );
  }

  Widget _buildReferralCard() {
    if (_referralCode.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.successColor.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: const [
            Icon(Icons.card_giftcard_rounded, color: AppTheme.successColor, size: 20),
            SizedBox(width: 8),
            Text('کد دعوت (رفرال)',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 6),
          const Text('کدت را برای دوستات بفرست؛ هرکی باهاش وارد بشه، تو جایزه می‌گیری 🎁',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                    color: AppTheme.darkBg, borderRadius: BorderRadius.circular(10)),
                alignment: Alignment.center,
                child: Text(_referralCode,
                    style: const TextStyle(
                        color: AppTheme.successColor,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 3)),
              ),
            ),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: () {
                Clipboard.setData(ClipboardData(text: _referralCode));
                Get.snackbar('کپی شد', 'کد دعوت کپی شد');
              },
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: AppTheme.primaryColor, borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.copy_rounded, color: Colors.white, size: 22),
              ),
            ),
          ]),
          const SizedBox(height: 8),
          Text('تعداد دعوت موفق: $_referralCount نفر',
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
        ],
      ),
    );
  }

  void _confirmLogout(AuthController auth) {
    Get.dialog(
      AlertDialog(
        backgroundColor: AppTheme.darkCard,
        title: const Text('خروج', style: TextStyle(color: Colors.white)),
        content: const Text(
          'آیا می‌خواهید از حساب خود خارج شوید؟',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('انصراف'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.errorColor),
            onPressed: () {
              Get.back();
              auth.logout();
            },
            child: const Text('خروج'),
          ),
        ],
      ),
    );
  }
}
