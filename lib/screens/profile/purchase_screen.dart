import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../controllers/auth_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../models/plan_model.dart';
import '../../routes/app_routes.dart';
import '../../services/api_service.dart';

class PurchaseScreen extends StatefulWidget {
  const PurchaseScreen({super.key});

  @override
  State<PurchaseScreen> createState() => _PurchaseScreenState();
}

class _PurchaseScreenState extends State<PurchaseScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  // کارت به کارت
  final _cardController = TextEditingController();
  final _transferController = TextEditingController();
  bool _loadingCard = false;
  File? _receiptImage;
  String _adminCard = '';
  String _adminHolder = '';

  // کیف پول
  bool _loadingWallet = true;
  int _walletBalance = 0;
  bool _purchasingWallet = false;

  PlanModel? get plan => Get.arguments as PlanModel?;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _loadCard();
    _loadWallet();
  }

  Future<void> _loadCard() async {
    final s = await ApiService().getSettings();
    setState(() {
      _adminCard = s['card_number'] ?? '';
      _adminHolder = s['card_holder'] ?? '';
    });
  }

  Future<void> _loadWallet() async {
    setState(() => _loadingWallet = true);
    final data = await ApiService().getWallet();
    setState(() {
      _walletBalance = (data['balance'] as num?)?.toInt() ?? 0;
      _loadingWallet = false;
    });
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _cardController.dispose();
    _transferController.dispose();
    super.dispose();
  }

  Future<void> _pickReceipt() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (picked != null) {
      setState(() => _receiptImage = File(picked.path));
    }
  }

  Future<void> _submitCardPayment() async {
    if (_receiptImage == null) {
      Get.snackbar('خطا', 'لطفاً عکس رسید پرداخت را انتخاب کنید',
          backgroundColor: AppTheme.errorColor.withOpacity(0.8));
      return;
    }

    setState(() => _loadingCard = true);
    final result = await ApiService().requestPurchase(
      plan!.id,
      _cardController.text,
      _transferController.text,
      _receiptImage!.path,
    );
    setState(() => _loadingCard = false);

    if (result['success']) {
      Get.back();
      Get.back();
      Get.snackbar(
        'درخواست ثبت شد',
        result['message'] ?? 'درخواست شما ثبت شد و پس از تایید فعال می‌شود',
        backgroundColor: AppTheme.successColor.withOpacity(0.8),
        duration: const Duration(seconds: 4),
      );
    } else {
      Get.snackbar('خطا', result['message'] ?? 'خطایی رخ داد',
          backgroundColor: AppTheme.errorColor.withOpacity(0.8));
    }
  }

  Future<void> _submitWalletPayment() async {
    final bool? confirm = await Get.dialog<bool>(
      AlertDialog(
        backgroundColor: AppTheme.darkCard,
        title: const Text('تایید خرید', style: TextStyle(color: Colors.white)),
        content: Text(
          'پلن «${plan!.name}» به مبلغ ${_fmtNum(plan!.price)} تومان از کیف پول کسر می‌شود.\n\nموجودی فعلی: ${_fmtNum(_walletBalance)} تومان',
          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 14),
        ),
        actions: [
          TextButton(
              onPressed: () => Get.back(result: false),
              child: const Text('انصراف')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10b981)),
            onPressed: () => Get.back(result: true),
            child: const Text('خرید'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    setState(() => _purchasingWallet = true);
    final result = await ApiService().purchaseWithWallet(plan!.id);
    setState(() => _purchasingWallet = false);

    if (result['success']) {
      // به‌روزرسانی اطلاعات کاربر در auth controller
      try {
        final auth = Get.find<AuthController>();
        await auth.refreshUser();
      } catch (_) {}
      Get.back();
      Get.back();
      Get.snackbar(
        'خرید موفق ✅',
        result['message'] ?? 'پلن با موفقیت فعال شد',
        backgroundColor: const Color(0xFF10b981).withOpacity(0.85),
        duration: const Duration(seconds: 4),
      );
    } else {
      Get.snackbar('خطا', result['message'] ?? 'خطایی رخ داد',
          backgroundColor: AppTheme.errorColor.withOpacity(0.8));
    }
  }

  String _fmtNum(int v) =>
      v.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');

  @override
  Widget build(BuildContext context) {
    if (plan == null) return const SizedBox.shrink();

    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(
        title: const Text('پرداخت'),
        bottom: TabBar(
          controller: _tabCtrl,
          tabs: const [
            Tab(text: '💳 کارت به کارت'),
            Tab(text: '💰 کیف پول'),
          ],
          indicatorColor: AppTheme.primaryColor,
          labelColor: Colors.white,
          unselectedLabelColor: AppTheme.textSecondary,
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _buildCardTab(),
          _buildWalletTab(),
        ],
      ),
    );
  }

  // ─────────────── تب کارت به کارت ──────────────────────────────────────────
  Widget _buildCardTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _planSummary(),
          const SizedBox(height: 28),
          const Text('اطلاعات کارت به کارت',
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.warningColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.warningColor.withOpacity(0.3)),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, color: AppTheme.warningColor, size: 18),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'مبلغ را به شماره کارت ادمین واریز کنید و شماره پیگیری را وارد نمایید.',
                    style: TextStyle(color: AppTheme.warningColor, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.darkCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.primaryColor.withOpacity(0.4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('کارت مقصد (واریز به این کارت)',
                    style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _adminCard.isEmpty ? '...' : _adminCard,
                        style: const TextStyle(
                          color: Colors.white, fontSize: 18,
                          fontWeight: FontWeight.bold, letterSpacing: 1.5,
                          fontFamily: 'monospace',
                        ),
                        textDirection: TextDirection.ltr,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy_rounded, color: AppTheme.primaryColor),
                      onPressed: _adminCard.isEmpty
                          ? null
                          : () {
                              Clipboard.setData(ClipboardData(
                                  text: _adminCard.replaceAll('-', '').replaceAll(' ', '')));
                              Get.snackbar('کپی شد', 'شماره کارت کپی شد',
                                  snackPosition: SnackPosition.BOTTOM);
                            },
                    ),
                  ],
                ),
                if (_adminHolder.isNotEmpty) ...[
                  const Divider(color: AppTheme.darkCard2, height: 16),
                  Row(
                    children: [
                      const Icon(Icons.person_outline,
                          color: AppTheme.textSecondary, size: 16),
                      const SizedBox(width: 6),
                      Text('به نام: $_adminHolder',
                          style: const TextStyle(color: Colors.white, fontSize: 14)),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(children: const [
            Text('شماره کارت واریزکننده',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
            SizedBox(width: 6),
            Text('(اختیاری)', style: TextStyle(color: Color(0xFF6366f1), fontSize: 11)),
          ]),
          const SizedBox(height: 8),
          TextField(
            controller: _cardController,
            style: const TextStyle(color: Colors.white),
            keyboardType: TextInputType.number,
            maxLength: 16,
            decoration: const InputDecoration(
                hintText: '1234567890123456',
                counterStyle: TextStyle(color: AppTheme.textSecondary)),
            textDirection: TextDirection.ltr,
          ),
          const SizedBox(height: 16),
          Row(children: const [
            Text('کد پیگیری انتقال',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
            SizedBox(width: 6),
            Text('(اختیاری)', style: TextStyle(color: Color(0xFF6366f1), fontSize: 11)),
          ]),
          const SizedBox(height: 8),
          TextField(
            controller: _transferController,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(hintText: 'کد رهگیری یا شماره مرجع'),
            textDirection: TextDirection.ltr,
          ),
          const SizedBox(height: 16),
          const Text('عکس رسید پرداخت',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: _pickReceipt,
            child: Container(
              width: double.infinity,
              height: _receiptImage != null ? 180 : 90,
              decoration: BoxDecoration(
                color: AppTheme.darkCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _receiptImage != null
                      ? AppTheme.successColor
                      : AppTheme.darkCard2,
                ),
              ),
              child: _receiptImage != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(13),
                      child: Image.file(_receiptImage!, fit: BoxFit.cover,
                          width: double.infinity))
                  : const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_photo_alternate_outlined,
                            color: AppTheme.primaryColor, size: 32),
                        SizedBox(height: 8),
                        Text('برای انتخاب عکس رسید بزنید',
                            style: TextStyle(
                                color: AppTheme.textSecondary, fontSize: 13)),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 32),
          ElevatedButton(
            onPressed: _loadingCard ? null : _submitCardPayment,
            child: _loadingCard
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                : const Text('ثبت درخواست خرید'),
          ),
        ],
      ),
    );
  }

  // ─────────────── تب کیف پول ───────────────────────────────────────────────
  Widget _buildWalletTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _planSummary(),
          const SizedBox(height: 24),

          // کارت موجودی
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF10b981).withOpacity(0.8),
                  const Color(0xFF059669),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('موجودی کیف پول',
                    style: TextStyle(color: Colors.white70, fontSize: 13)),
                const SizedBox(height: 6),
                _loadingWallet
                    ? const CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                    : Text(
                        '${_fmtNum(_walletBalance)} تومان',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.bold),
                      ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // بررسی کافی بودن موجودی
          if (!_loadingWallet) ...[
            if (_walletBalance >= plan!.price) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF10b981).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: const Color(0xFF10b981).withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle_outline,
                        color: Color(0xFF10b981), size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'موجودی کافی است. با یک کلیک پلن فعال می‌شود.',
                        style: const TextStyle(
                            color: Color(0xFF10b981), fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.flash_on_rounded),
                  label: const Text('خرید فوری با کیف پول',
                      style: TextStyle(fontSize: 15)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF10b981),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _purchasingWallet ? null : _submitWalletPayment,
                ),
              ),
              if (_purchasingWallet) ...[
                const SizedBox(height: 12),
                const Center(child: CircularProgressIndicator()),
              ],
            ] else ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.errorColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: AppTheme.errorColor.withOpacity(0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.error_outline,
                            color: AppTheme.errorColor, size: 20),
                        SizedBox(width: 8),
                        Text('موجودی ناکافی',
                            style: TextStyle(
                                color: AppTheme.errorColor,
                                fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'کمبود: ${_fmtNum(plan!.price - _walletBalance)} تومان',
                      style: const TextStyle(
                          color: AppTheme.textSecondary, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('شارژ کیف پول'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF6366f1),
                    side: const BorderSide(color: Color(0xFF6366f1)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    Get.back();
                    Get.back();
                    Get.toNamed(AppRoutes.wallet);
                  },
                ),
              ),
            ],
          ] else
            const Center(
                child: CircularProgressIndicator()),
        ],
      ),
    );
  }

  // ─────────────── خلاصه پلن ────────────────────────────────────────────────
  Widget _planSummary() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withOpacity(0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primaryColor.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          _buildRow('پلن انتخابی', plan!.name),
          _buildRow('حجم', plan!.dataFormatted),
          _buildRow('مدت', '${plan!.durationDays} روز'),
          _buildRow('قیمت', plan!.priceFormatted),
        ],
      ),
    );
  }

  Widget _buildRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 14)),
        ],
      ),
    );
  }
}
