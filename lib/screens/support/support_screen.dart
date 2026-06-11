import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_theme.dart';
import '../../services/api_service.dart';

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  final _api = ApiService();
  Map<String, dynamic> _s = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final s = await _api.getSettings();
      if (mounted) setState(() { _s = s; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final email = (_s['support_email'] ?? '').toString();
    final tg = (_s['support_telegram'] ?? _s['support_link'] ?? '').toString();
    final iranLink = (_s['support_iran_link'] ?? '').toString();
    final iranDesc = (_s['support_iran_desc'] ?? '').toString();
    final hasAny = email.isNotEmpty || tg.isNotEmpty || iranLink.isNotEmpty || iranDesc.isNotEmpty;

    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(title: const Text('تماس با پشتیبانی')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (email.isNotEmpty)
                  _tile(Icons.email_rounded, 'ایمیل پشتیبانی', email,
                      () => _open('mailto:$email')),
                if (tg.isNotEmpty)
                  _tile(Icons.telegram, 'تلگرام پشتیبانی', tg, () => _open(tg)),
                if (iranLink.isNotEmpty || iranDesc.isNotEmpty)
                  _tile(Icons.support_agent_rounded, 'پشتیبانی در پیام‌رسان ایرانی',
                      iranDesc.isNotEmpty ? iranDesc : iranLink,
                      iranLink.isNotEmpty ? () => _open(iranLink) : null),
                if (!hasAny)
                  const Padding(
                    padding: EdgeInsets.only(top: 60),
                    child: Text('اطلاعات پشتیبانی هنوز ثبت نشده است',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppTheme.textSecondary)),
                  ),
              ],
            ),
    );
  }

  Widget _tile(IconData icon, String title, String subtitle, VoidCallback? onTap) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(14),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Icon(icon, color: AppTheme.primaryColor, size: 30),
        title: Text(title,
            style: const TextStyle(
                color: AppTheme.textPrimary, fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle,
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
        trailing: onTap != null
            ? const Icon(Icons.open_in_new_rounded,
                color: AppTheme.textSecondary, size: 18)
            : null,
        onTap: onTap,
      ),
    );
  }
}
