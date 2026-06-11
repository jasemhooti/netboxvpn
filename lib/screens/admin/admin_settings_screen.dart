import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/theme/app_theme.dart';
import '../../services/api_service.dart';

class AdminSettingsScreen extends StatefulWidget {
  const AdminSettingsScreen({super.key});

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  bool _loading = true;
  bool _saving = false;

  // اشتراک اضطراری
  bool _emergencyActive = false;
  final _emergencyData = TextEditingController();  // حجم به MB
  final _emergencyPrice = TextEditingController();
  final _emergencyDesc = TextEditingController();

  // ربات تلگرام
  bool _telegramActive = false;
  final _telegramToken = TextEditingController();

  // ربات بله
  bool _baleActive = false;
  final _baleToken = TextEditingController();

  // کارت بانکی
  final _cardNumber = TextEditingController();
  final _cardHolder = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _emergencyData.dispose(); _emergencyPrice.dispose(); _emergencyDesc.dispose();
    _telegramToken.dispose(); _baleToken.dispose();
    _cardNumber.dispose(); _cardHolder.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final data = await ApiService().adminGetSettings();
    if (data.isNotEmpty) {
      final em = data['emergency_plan'] as Map? ?? {};
      _emergencyActive = em['active'] == true;
      _emergencyData.text = ((em['data_limit_mb'] as num?)?.toInt() ?? 0).toString();
      _emergencyPrice.text = ((em['price'] as num?)?.toInt() ?? 0).toString();
      _emergencyDesc.text = em['description']?.toString() ?? '';

      final tg = data['telegram_bot'] as Map? ?? {};
      _telegramActive = tg['active'] == true;
      _telegramToken.text = tg['token']?.toString() ?? '';

      final bl = data['bale_bot'] as Map? ?? {};
      _baleActive = bl['active'] == true;
      _baleToken.text = bl['token']?.toString() ?? '';

      _cardNumber.text = data['card_number']?.toString() ?? '';
      _cardHolder.text = data['card_holder']?.toString() ?? '';
    }
    setState(() => _loading = false);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final result = await ApiService().adminSaveSettings({
      'emergency_plan': {
        'active': _emergencyActive,
        'data_limit_mb': int.tryParse(_emergencyData.text) ?? 0,
        'price': int.tryParse(_emergencyPrice.text) ?? 0,
        'description': _emergencyDesc.text.trim(),
      },
      'telegram_bot': {
        'active': _telegramActive,
        'token': _telegramToken.text.trim(),
      },
      'bale_bot': {
        'active': _baleActive,
        'token': _baleToken.text.trim(),
      },
      'card_number': _cardNumber.text.trim(),
      'card_holder': _cardHolder.text.trim(),
    });
    setState(() => _saving = false);

    if (result['success'] == true) {
      Get.snackbar('ذخیره شد', result['message'] ?? 'تنظیمات ذخیره شد',
          backgroundColor: const Color(0xFF10b981).withOpacity(0.85));
    } else {
      Get.snackbar('خطا', result['message'] ?? 'خطایی رخ داد',
          backgroundColor: AppTheme.errorColor.withOpacity(0.8));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(
        title: const Text('تنظیمات'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ─── اشتراک اضطراری ───
                  _sectionHeader('اشتراک اضطراری', Icons.emergency_rounded, const Color(0xFFef4444)),
                  _card([
                    _switchRow('فعال بودن اشتراک اضطراری', _emergencyActive,
                        (v) => setState(() => _emergencyActive = v)),
                    const SizedBox(height: 14),
                    _fieldLabel('حجم (مگابایت)'),
                    const SizedBox(height: 6),
                    _numField(_emergencyData, 'مثلاً 1024 = 1GB'),
                    const SizedBox(height: 12),
                    _fieldLabel('قیمت (تومان) — 0 یعنی رایگان'),
                    const SizedBox(height: 6),
                    _numField(_emergencyPrice, '0'),
                    const SizedBox(height: 12),
                    _fieldLabel('توضیح (اختیاری)'),
                    const SizedBox(height: 6),
                    _textField(_emergencyDesc, 'توضیح کوتاه برای کاربر...', maxLines: 2),
                  ]),
                  const SizedBox(height: 20),

                  // ─── ربات تلگرام ───
                  _sectionHeader('ربات تلگرام', Icons.telegram_rounded, const Color(0xFF0088cc)),
                  _card([
                    _switchRow('ربات تلگرام', _telegramActive,
                        (v) => setState(() => _telegramActive = v)),
                    const SizedBox(height: 12),
                    _fieldLabel('توکن ربات'),
                    const SizedBox(height: 6),
                    _textField(_telegramToken, '123456:ABC-DEF1234ghIkl-zyx57W2v1u123ew11'),
                  ]),
                  const SizedBox(height: 20),

                  // ─── ربات بله ───
                  _sectionHeader('ربات بله', Icons.chat_rounded, const Color(0xFF00BFA5)),
                  _card([
                    _switchRow('ربات بله', _baleActive,
                        (v) => setState(() => _baleActive = v)),
                    const SizedBox(height: 12),
                    _fieldLabel('توکن ربات بله'),
                    const SizedBox(height: 6),
                    _textField(_baleToken, 'توکن دریافتی از @BotFather بله'),
                  ]),
                  const SizedBox(height: 20),

                  // ─── کارت بانکی ───
                  _sectionHeader('کارت بانکی', Icons.credit_card_rounded, const Color(0xFF10b981)),
                  _card([
                    _fieldLabel('شماره کارت'),
                    const SizedBox(height: 6),
                    _numField(_cardNumber, '6037-XXXX-XXXX-XXXX'),
                    const SizedBox(height: 12),
                    _fieldLabel('نام صاحب کارت'),
                    const SizedBox(height: 6),
                    _textField(_cardHolder, 'نام و نام خانوادگی'),
                  ]),
                  const SizedBox(height: 28),

                  // ─── دکمه ذخیره ───
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.save_rounded),
                      label: const Text('ذخیره تنظیمات', style: TextStyle(fontSize: 15)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _saving ? null : _save,
                    ),
                  ),
                  if (_saving)
                    const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _sectionHeader(String title, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 8),
        Text(title, style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.bold)),
      ]),
    );
  }

  Widget _card(List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(color: AppTheme.darkCard, borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
  }

  Widget _switchRow(String label, bool value, ValueChanged<bool> onChanged) {
    return Row(
      children: [
        Expanded(child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 14))),
        Switch(
          value: value,
          onChanged: onChanged,
          activeColor: AppTheme.primaryColor,
        ),
      ],
    );
  }

  Widget _fieldLabel(String text) =>
      Text(text, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13));

  Widget _numField(TextEditingController ctrl, String hint) => TextField(
    controller: ctrl,
    keyboardType: TextInputType.number,
    style: const TextStyle(color: Colors.white),
    decoration: InputDecoration(hintText: hint),
  );

  Widget _textField(TextEditingController ctrl, String hint, {int maxLines = 1}) => TextField(
    controller: ctrl,
    maxLines: maxLines,
    style: const TextStyle(color: Colors.white),
    decoration: InputDecoration(hintText: hint),
  );
}
