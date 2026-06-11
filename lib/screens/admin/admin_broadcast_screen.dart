import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/theme/app_theme.dart';
import '../../services/api_service.dart';

class AdminBroadcastScreen extends StatefulWidget {
  const AdminBroadcastScreen({super.key});

  @override
  State<AdminBroadcastScreen> createState() => _AdminBroadcastScreenState();
}

class _AdminBroadcastScreenState extends State<AdminBroadcastScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  // پیام همگانی
  final _bTitle = TextEditingController();
  final _bBody = TextEditingController();
  bool _bLoading = false;

  // پیام تکی
  final _sUsername = TextEditingController();
  final _sTitle = TextEditingController();
  final _sBody = TextEditingController();
  bool _sLoading = false;
  int? _foundUserId;
  bool _searchLoading = false;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _bTitle.dispose(); _bBody.dispose();
    _sUsername.dispose(); _sTitle.dispose(); _sBody.dispose();
    super.dispose();
  }

  Future<void> _sendBroadcast() async {
    if (_bTitle.text.isEmpty || _bBody.text.isEmpty) {
      Get.snackbar('خطا', 'عنوان و متن پیام را وارد کنید',
          backgroundColor: AppTheme.errorColor.withOpacity(0.8));
      return;
    }
    setState(() => _bLoading = true);
    final res = await ApiService().adminBroadcast(_bTitle.text.trim(), _bBody.text.trim());
    setState(() => _bLoading = false);
    if (res['success'] == true) {
      _bTitle.clear(); _bBody.clear();
      Get.snackbar('ارسال شد', res['message'] ?? 'پیام به همه ارسال شد',
          backgroundColor: const Color(0xFF10b981).withOpacity(0.85));
    } else {
      Get.snackbar('خطا', res['message'] ?? 'خطایی رخ داد',
          backgroundColor: AppTheme.errorColor.withOpacity(0.8));
    }
  }

  Future<void> _searchUser() async {
    final username = _sUsername.text.trim();
    if (username.isEmpty) return;
    setState(() { _searchLoading = true; _foundUserId = null; });
    // جستجو از لیست کاربران
    final data = await ApiService().adminGetUsers();
    final users = data['users'] as List? ?? [];
    final found = users.where((u) =>
        (u['username']?.toString() ?? '').toLowerCase() == username.toLowerCase()).toList();
    setState(() {
      _foundUserId = found.isNotEmpty ? (found.first['id'] as num?)?.toInt() : null;
      _searchLoading = false;
    });
    if (_foundUserId == null) {
      Get.snackbar('یافت نشد', 'کاربری با این نام یافت نشد',
          backgroundColor: AppTheme.errorColor.withOpacity(0.8));
    }
  }

  Future<void> _sendSingle() async {
    if (_foundUserId == null) {
      Get.snackbar('خطا', 'ابتدا کاربر را جستجو کنید',
          backgroundColor: AppTheme.errorColor.withOpacity(0.8));
      return;
    }
    if (_sTitle.text.isEmpty || _sBody.text.isEmpty) {
      Get.snackbar('خطا', 'عنوان و متن پیام را وارد کنید',
          backgroundColor: AppTheme.errorColor.withOpacity(0.8));
      return;
    }
    setState(() => _sLoading = true);
    final res = await ApiService().adminSendMessage(_foundUserId!, _sTitle.text.trim(), _sBody.text.trim());
    setState(() => _sLoading = false);
    if (res['success'] == true) {
      _sUsername.clear(); _sTitle.clear(); _sBody.clear();
      setState(() => _foundUserId = null);
      Get.snackbar('ارسال شد', res['message'] ?? 'پیام ارسال شد',
          backgroundColor: const Color(0xFF10b981).withOpacity(0.85));
    } else {
      Get.snackbar('خطا', res['message'] ?? 'خطایی رخ داد',
          backgroundColor: AppTheme.errorColor.withOpacity(0.8));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(
        title: const Text('پیام‌رسانی'),
        bottom: TabBar(
          controller: _tabCtrl,
          tabs: const [
            Tab(icon: Icon(Icons.campaign_rounded), text: 'پیام همگانی'),
            Tab(icon: Icon(Icons.person_rounded), text: 'پیام تکی'),
          ],
          indicatorColor: AppTheme.primaryColor,
          labelColor: Colors.white,
          unselectedLabelColor: AppTheme.textSecondary,
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [_broadcastTab(), _singleTab()],
      ),
    );
  }

  Widget _broadcastTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _infoBox('این پیام برای تمام کاربران ارسال می‌شود.', const Color(0xFF6366f1)),
          const SizedBox(height: 20),
          _fieldLabel('عنوان پیام'),
          const SizedBox(height: 6),
          _textField(_bTitle, 'عنوان اعلان'),
          const SizedBox(height: 16),
          _fieldLabel('متن پیام'),
          const SizedBox(height: 6),
          _textField(_bBody, 'متن پیام...', maxLines: 5),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.send_rounded),
              label: const Text('ارسال به همه کاربران'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6366f1),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: _bLoading ? null : _sendBroadcast,
            ),
          ),
          if (_bLoading) const Padding(padding: EdgeInsets.only(top: 12), child: Center(child: CircularProgressIndicator())),
        ],
      ),
    );
  }

  Widget _singleTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _infoBox('این پیام فقط برای یک کاربر مشخص ارسال می‌شود.', const Color(0xFF10b981)),
          const SizedBox(height: 20),
          _fieldLabel('نام کاربری'),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(child: _textField(_sUsername, 'نام کاربری مقصد')),
              const SizedBox(width: 10),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.darkCard,
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: _searchLoading ? null : _searchUser,
                child: _searchLoading
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('جستجو', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
          if (_foundUserId != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF10b981).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFF10b981).withOpacity(0.4)),
              ),
              child: Row(children: [
                const Icon(Icons.check_circle_outline, color: Color(0xFF10b981), size: 16),
                const SizedBox(width: 8),
                Text('کاربر یافت شد (ID: $_foundUserId)',
                    style: const TextStyle(color: Color(0xFF10b981), fontSize: 13)),
              ]),
            ),
          ],
          const SizedBox(height: 16),
          _fieldLabel('عنوان پیام'),
          const SizedBox(height: 6),
          _textField(_sTitle, 'عنوان'),
          const SizedBox(height: 16),
          _fieldLabel('متن پیام'),
          const SizedBox(height: 6),
          _textField(_sBody, 'متن پیام...', maxLines: 5),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.send_rounded),
              label: const Text('ارسال به این کاربر'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10b981),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: _sLoading ? null : _sendSingle,
            ),
          ),
          if (_sLoading) const Padding(padding: EdgeInsets.only(top: 12), child: Center(child: CircularProgressIndicator())),
        ],
      ),
    );
  }

  Widget _infoBox(String text, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(children: [
        Icon(Icons.info_outline, color: color, size: 16),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: TextStyle(color: color, fontSize: 12))),
      ]),
    );
  }

  Widget _fieldLabel(String text) {
    return Text(text, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13));
  }

  Widget _textField(TextEditingController ctrl, String hint, {int maxLines = 1}) {
    return TextField(
      controller: ctrl,
      maxLines: maxLines,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(hintText: hint),
    );
  }
}
