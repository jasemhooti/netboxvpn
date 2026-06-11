import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/theme/app_theme.dart';
import '../../services/api_service.dart';

class TicketChatScreen extends StatefulWidget {
  final int ticketId;
  final String subject;
  const TicketChatScreen({super.key, required this.ticketId, required this.subject});

  @override
  State<TicketChatScreen> createState() => _TicketChatScreenState();
}

class _TicketChatScreenState extends State<TicketChatScreen> {
  final ApiService _api = ApiService();
  final _msgC = TextEditingController();
  List<dynamic> _messages = [];
  String _status = 'open';
  bool _loading = true;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = await _api.getTicketMessages(widget.ticketId);
    if (data != null) {
      setState(() {
        _messages = data['messages'] ?? [];
        _status = data['status'] ?? 'open';
        _loading = false;
      });
    } else {
      setState(() => _loading = false);
    }
  }

  Future<void> _send() async {
    if (_msgC.text.trim().isEmpty) return;
    setState(() => _sending = true);
    final ok = await _api.replyTicket(widget.ticketId, _msgC.text.trim());
    if (ok) {
      _msgC.clear();
      await _load();
    }
    setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(
        title: Text(widget.subject),
        actions: [
          PopupMenuButton<String>(
            color: AppTheme.darkCard,
            icon: const Icon(Icons.more_vert, color: Colors.white),
            onSelected: (v) async {
              if (v == 'close') {
                final ok = await _api.closeTicket(widget.ticketId);
                if (ok) { Get.snackbar('بسته شد', 'تیکت بسته شد'); _load(); }
              } else if (v == 'delete') {
                final confirm = await Get.dialog<bool>(AlertDialog(
                  backgroundColor: AppTheme.darkCard,
                  title: const Text('حذف تیکت', style: TextStyle(color: Colors.white)),
                  content: const Text('این تیکت و همه پیام‌هایش حذف شود؟',
                      style: TextStyle(color: AppTheme.textSecondary)),
                  actions: [
                    TextButton(onPressed: () => Get.back(result: false), child: const Text('انصراف')),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: AppTheme.errorColor),
                      onPressed: () => Get.back(result: true), child: const Text('حذف')),
                  ],
                ));
                if (confirm == true) {
                  final ok = await _api.deleteTicket(widget.ticketId);
                  if (ok) { Get.back(); Get.snackbar('حذف شد', 'تیکت حذف شد'); }
                }
              }
            },
            itemBuilder: (_) => [
              if (_status != 'closed')
                const PopupMenuItem(value: 'close',
                    child: Text('بستن تیکت', style: TextStyle(color: Colors.white))),
              const PopupMenuItem(value: 'delete',
                  child: Text('حذف تیکت', style: TextStyle(color: AppTheme.errorColor))),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length,
                    itemBuilder: (ctx, i) {
                      final m = _messages[i];
                      final isAdmin = m['sender'] == 'admin';
                      return Align(
                        alignment: isAdmin ? Alignment.centerLeft : Alignment.centerRight,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          constraints: BoxConstraints(
                              maxWidth: MediaQuery.of(context).size.width * 0.75),
                          decoration: BoxDecoration(
                            color: isAdmin ? AppTheme.darkCard : AppTheme.primaryColor,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(isAdmin ? 'پشتیبانی' : 'شما',
                                  style: TextStyle(
                                      color: Colors.white.withOpacity(0.6), fontSize: 10)),
                              const SizedBox(height: 3),
                              Text(m['body'] ?? '',
                                  style: const TextStyle(color: Colors.white, fontSize: 14)),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (_status != 'closed')
            Container(
              padding: const EdgeInsets.all(12),
              color: AppTheme.darkCard,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _msgC,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(hintText: 'پیام شما...'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: _sending
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primaryColor))
                        : const Icon(Icons.send_rounded, color: AppTheme.primaryColor),
                    onPressed: _sending ? null : _send,
                  ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(14),
              width: double.infinity,
              color: AppTheme.darkCard,
              child: const Text('این تیکت بسته شده است',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.textSecondary)),
            ),
        ],
      ),
    );
  }
}
