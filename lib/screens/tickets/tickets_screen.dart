import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/theme/app_theme.dart';
import '../../services/api_service.dart';
import 'ticket_chat_screen.dart';

class TicketsScreen extends StatefulWidget {
  const TicketsScreen({super.key});

  @override
  State<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends State<TicketsScreen> {
  final ApiService _api = ApiService();
  List<dynamic> _tickets = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    _tickets = await _api.getTickets();
    setState(() => _loading = false);
  }

  void _newTicket() {
    final subjectC = TextEditingController();
    final bodyC = TextEditingController();
    Get.dialog(AlertDialog(
      backgroundColor: AppTheme.darkCard,
      title: const Text('تیکت جدید', style: TextStyle(color: Colors.white)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: subjectC,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(hintText: 'موضوع'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: bodyC,
            style: const TextStyle(color: Colors.white),
            maxLines: 4,
            decoration: const InputDecoration(hintText: 'متن پیام'),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Get.back(), child: const Text('انصراف')),
        ElevatedButton(
          onPressed: () async {
            if (subjectC.text.isEmpty || bodyC.text.isEmpty) return;
            final ok = await _api.createTicket(subjectC.text, bodyC.text);
            Get.back();
            if (ok) {
              Get.snackbar('ثبت شد', 'تیکت شما ارسال شد');
              _load();
            } else {
              Get.snackbar('خطا', 'ارسال نشد');
            }
          },
          child: const Text('ارسال'),
        ),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(title: const Text('تیکت‌های پشتیبانی')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primaryColor,
        onPressed: _newTicket,
        icon: const Icon(Icons.add),
        label: const Text('تیکت جدید'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
          : _tickets.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.support_agent_rounded,
                          size: 64, color: Colors.white.withOpacity(0.2)),
                      const SizedBox(height: 16),
                      Text('تیکتی ندارید',
                          style: TextStyle(color: Colors.white.withOpacity(0.4))),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  color: AppTheme.primaryColor,
                  backgroundColor: AppTheme.darkCard,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _tickets.length,
                    itemBuilder: (ctx, i) {
                      final t = _tickets[i];
                      return _buildTile(t);
                    },
                  ),
                ),
    );
  }

  Widget _buildTile(dynamic t) {
    final status = t['status'] ?? 'open';
    Color c;
    String label;
    switch (status) {
      case 'answered': c = AppTheme.successColor; label = 'پاسخ داده شد'; break;
      case 'closed': c = AppTheme.textSecondary; label = 'بسته'; break;
      default: c = AppTheme.warningColor; label = 'در انتظار';
    }
    return GestureDetector(
      onTap: () async {
        await Get.to(() => TicketChatScreen(ticketId: t['id'], subject: t['subject']));
        _load();
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.darkCard,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t['subject'] ?? '',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15)),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                        color: c.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
                    child: Text(label, style: TextStyle(color: c, fontSize: 11)),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_left_rounded, color: AppTheme.textSecondary),
          ],
        ),
      ),
    );
  }
}
