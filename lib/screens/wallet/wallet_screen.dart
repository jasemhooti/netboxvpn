import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/tehran_time.dart';
import '../../services/api_service.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  bool _loading = true;
  int _balance = 0;
  List<dynamic> _logs = [];
  List<dynamic> _charges = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final data = await ApiService().getWallet();
    setState(() {
      _balance = (data['balance'] as num?)?.toInt() ?? 0;
      _logs = data['logs'] ?? [];
      _charges = data['charges'] ?? [];
      _loading = false;
    });
  }

  String _fmt(int v) =>
      v.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(
        title: const Text('کیف پول'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _load,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ─── کارت موجودی ───
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            const Color(0xFF10b981).withOpacity(0.8),
                            const Color(0xFF059669),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'موجودی کیف پول',
                            style: TextStyle(color: Colors.white70, fontSize: 13),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                _fmt(_balance),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 32,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Padding(
                                padding: EdgeInsets.only(bottom: 4),
                                child: Text(
                                  'تومان',
                                  style: TextStyle(color: Colors.white70, fontSize: 14),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // ─── دکمه شارژ ───
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('شارژ کیف پول'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF6366f1),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: _showChargeSheet,
                      ),
                    ),
                    const SizedBox(height: 28),

                    // ─── درخواست‌های شارژ ───
                    if (_charges.isNotEmpty) ...[
                      const Text(
                        'درخواست‌های شارژ',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),
                      ..._charges.map((c) => _ChargeItem(charge: c, fmt: _fmt)),
                      const SizedBox(height: 24),
                    ],

                    // ─── تاریخچه تراکنش‌ها ───
                    const Text(
                      'تاریخچه تراکنش‌ها',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    if (_logs.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppTheme.darkCard,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Center(
                          child: Text(
                            'هنوز تراکنشی ثبت نشده',
                            style: TextStyle(color: AppTheme.textSecondary),
                          ),
                        ),
                      )
                    else
                      ...(_logs.map((l) => _LogItem(log: l, fmt: _fmt))),
                  ],
                ),
              ),
            ),
    );
  }

  void _showChargeSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ChargeSheet(onDone: _load),
    );
  }
}

// ──────────────── آیتم تاریخچه ────────────────────────────────────────────
class _LogItem extends StatelessWidget {
  final Map log;
  final String Function(int) fmt;
  const _LogItem({required this.log, required this.fmt});

  @override
  Widget build(BuildContext context) {
    final amount = (log['amount'] as num).toInt();
    final isCredit = amount > 0;
    final dateStr = tehranFromIso(log['created_at']?.toString());
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: isCredit
                  ? const Color(0xFF10b981).withOpacity(0.15)
                  : AppTheme.errorColor.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isCredit ? Icons.add_rounded : Icons.remove_rounded,
              color: isCredit ? const Color(0xFF10b981) : AppTheme.errorColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  log['description']?.toString() ?? '',
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
                if (dateStr.isNotEmpty && dateStr != '—') ...[
                  const SizedBox(height: 3),
                  Text(dateStr,
                      style: const TextStyle(
                          color: AppTheme.textSecondary, fontSize: 11)),
                ],
              ],
            ),
          ),
          Text(
            '${isCredit ? "+" : ""}${fmt(amount.abs())} تومان',
            style: TextStyle(
              color: isCredit ? const Color(0xFF10b981) : AppTheme.errorColor,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

// ──────────────── آیتم درخواست شارژ ──────────────────────────────────────
class _ChargeItem extends StatelessWidget {
  final Map charge;
  final String Function(int) fmt;
  const _ChargeItem({required this.charge, required this.fmt});

  @override
  Widget build(BuildContext context) {
    final status = charge['status']?.toString() ?? '';
    Color statusColor;
    String statusLabel;
    switch (status) {
      case 'approved':
        statusColor = const Color(0xFF10b981);
        statusLabel = 'تایید شده';
        break;
      case 'rejected':
        statusColor = AppTheme.errorColor;
        statusLabel = 'رد شده';
        break;
      default:
        statusColor = const Color(0xFFf59e0b);
        statusLabel = 'در انتظار تایید';
    }
    final amount = (charge['amount'] as num).toInt();
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: statusColor.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.payment_rounded, color: AppTheme.textSecondary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'درخواست شارژ ${fmt(amount)} تومان',
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(statusLabel,
                style: TextStyle(color: statusColor, fontSize: 11)),
          ),
        ],
      ),
    );
  }
}

// ──────────────── Bottom Sheet شارژ ──────────────────────────────────────
class _ChargeSheet extends StatefulWidget {
  final VoidCallback onDone;
  const _ChargeSheet({required this.onDone});

  @override
  State<_ChargeSheet> createState() => _ChargeSheetState();
}

class _ChargeSheetState extends State<_ChargeSheet> {
  final _amountCtrl   = TextEditingController();
  final _noteCtrl     = TextEditingController();
  final _cardCtrl     = TextEditingController();
  final _transferCtrl = TextEditingController();
  File? _receipt;
  bool _loading = false;
  String _adminCard   = '';
  String _adminHolder = '';

  @override
  void initState() {
    super.initState();
    _loadAdminCard();
  }

  Future<void> _loadAdminCard() async {
    final s = await ApiService().getSettings();
    if (mounted) {
      setState(() {
        _adminCard   = s['card_number'] ?? '';
        _adminHolder = s['card_holder'] ?? '';
      });
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    _cardCtrl.dispose();
    _transferCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final p = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (p != null) setState(() => _receipt = File(p.path));
  }

  Future<void> _submit() async {
    final amountStr = _amountCtrl.text.replaceAll(',', '');
    final amount = int.tryParse(amountStr) ?? 0;
    if (amount <= 0) {
      Get.snackbar('خطا', 'مبلغ را وارد کنید',
          backgroundColor: AppTheme.errorColor.withOpacity(0.8));
      return;
    }
    if (_receipt == null) {
      Get.snackbar('خطا', 'لطفاً عکس رسید پرداخت را انتخاب کنید',
          backgroundColor: AppTheme.errorColor.withOpacity(0.8));
      return;
    }
    setState(() => _loading = true);
    final res = await ApiService().requestWalletCharge(
      amount,
      _noteCtrl.text,
      _receipt?.path,
      cardNumber: _cardCtrl.text,
      transferId: _transferCtrl.text,
    );
    setState(() => _loading = false);
    if (res['success']) {
      Get.back();
      widget.onDone();
      Get.snackbar(
        'ثبت شد',
        res['message'] ?? 'درخواست شارژ ثبت شد',
        backgroundColor: const Color(0xFF10b981).withOpacity(0.8),
        duration: const Duration(seconds: 4),
      );
    } else {
      Get.snackbar('خطا', res['message'] ?? 'خطایی رخ داد',
          backgroundColor: AppTheme.errorColor.withOpacity(0.8));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF1e1e2e),
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ─── هدر ───
              Row(
                children: [
                  const Icon(Icons.account_balance_wallet_rounded,
                      color: Color(0xFF10b981)),
                  const SizedBox(width: 10),
                  const Text(
                    'شارژ کیف پول',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppTheme.textSecondary),
                    onPressed: () => Get.back(),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // ─── راهنما ───
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.warningColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.warningColor.withOpacity(0.3)),
                ),
                child: Row(
                  children: const [
                    Icon(Icons.info_outline, color: AppTheme.warningColor, size: 16),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'مبلغ را به کارت زیر واریز کنید و عکس رسید را آپلود نمایید.',
                        style: TextStyle(color: AppTheme.warningColor, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // ─── کارت مقصد ───
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.darkCard,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.primaryColor.withOpacity(0.4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('کارت مقصد (واریز به این کارت)',
                        style: TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _adminCard.isEmpty ? '...' : _adminCard,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                              fontFamily: 'monospace',
                            ),
                            textDirection: TextDirection.ltr,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.copy_rounded,
                              color: AppTheme.primaryColor, size: 20),
                          onPressed: _adminCard.isEmpty
                              ? null
                              : () {
                                  Clipboard.setData(ClipboardData(
                                      text: _adminCard
                                          .replaceAll('-', '')
                                          .replaceAll(' ', '')));
                                  Get.snackbar('کپی شد', 'شماره کارت کپی شد',
                                      snackPosition: SnackPosition.BOTTOM);
                                },
                        ),
                      ],
                    ),
                    if (_adminHolder.isNotEmpty) ...[
                      const Divider(color: AppTheme.darkBg, height: 14),
                      Row(
                        children: [
                          const Icon(Icons.person_outline,
                              color: AppTheme.textSecondary, size: 15),
                          const SizedBox(width: 6),
                          Text('به نام: $_adminHolder',
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 13)),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ─── مبلغ ───
              const Text('مبلغ (تومان)',
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
              const SizedBox(height: 6),
              TextField(
                controller: _amountCtrl,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white, fontSize: 18),
                decoration: const InputDecoration(
                  hintText: 'مثلاً 100000',
                  suffixText: 'تومان',
                  suffixStyle: TextStyle(color: AppTheme.textSecondary),
                ),
              ),
              const SizedBox(height: 14),

              // ─── شماره کارت واریزکننده (اختیاری) ───
              Row(
                children: const [
                  Text('شماره کارت واریزکننده',
                      style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                  SizedBox(width: 6),
                  Text('(اختیاری)',
                      style: TextStyle(color: Color(0xFF6366f1), fontSize: 11)),
                ],
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _cardCtrl,
                keyboardType: TextInputType.number,
                maxLength: 16,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  hintText: '16 رقم کارت',
                  counterStyle: TextStyle(color: AppTheme.textSecondary),
                ),
                textDirection: TextDirection.ltr,
              ),
              const SizedBox(height: 10),

              // ─── کد پیگیری (اختیاری) ───
              Row(
                children: const [
                  Text('کد پیگیری / شماره مرجع',
                      style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                  SizedBox(width: 6),
                  Text('(اختیاری)',
                      style: TextStyle(color: Color(0xFF6366f1), fontSize: 11)),
                ],
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _transferCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  hintText: 'کد رهگیری بانکی',
                ),
                textDirection: TextDirection.ltr,
              ),
              const SizedBox(height: 14),

              // ─── عکس رسید (اجباری) ───
              Row(
                children: const [
                  Text('عکس رسید پرداخت',
                      style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                  SizedBox(width: 6),
                  Text('(اجباری)',
                      style: TextStyle(color: Color(0xFFef4444), fontSize: 11)),
                ],
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  width: double.infinity,
                  height: _receipt != null ? 150 : 72,
                  decoration: BoxDecoration(
                    color: AppTheme.darkBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _receipt != null
                          ? const Color(0xFF10b981)
                          : AppTheme.darkCard2,
                    ),
                  ),
                  child: _receipt != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(11),
                          child: Image.file(_receipt!, fit: BoxFit.cover))
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.add_photo_alternate_outlined,
                                color: Color(0xFF6366f1), size: 28),
                            SizedBox(height: 6),
                            Text('انتخاب عکس رسید',
                                style: TextStyle(
                                    color: AppTheme.textSecondary, fontSize: 12)),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 14),

              // ─── توضیحات (اختیاری) ───
              Row(
                children: const [
                  Text('توضیحات',
                      style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                  SizedBox(width: 6),
                  Text('(اختیاری)',
                      style: TextStyle(color: Color(0xFF6366f1), fontSize: 11)),
                ],
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _noteCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                    hintText: 'توضیح اضافی در صورت نیاز'),
              ),
              const SizedBox(height: 20),

              // ─── دکمه ثبت ───
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF10b981),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _loading ? null : _submit,
                  child: _loading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2.5))
                      : const Text('ثبت درخواست شارژ',
                          style: TextStyle(fontSize: 15)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
