import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/tehran_time.dart';
import '../../models/user_model.dart';
import '../../services/api_service.dart';

class AdminUsersScreen extends StatefulWidget {
  final bool showExpired;
  const AdminUsersScreen({super.key, this.showExpired = false});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  List<dynamic> _users = [];
  int _currentPage = 1;
  int _totalPages = 1;
  int _totalUsers = 0;
  bool _loading = true;
  final _searchCtrl = TextEditingController();

  static const int _perPage = 50;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load({int page = 1}) async {
    setState(() { _loading = true; _currentPage = page; });
    final data = await ApiService().adminGetUsers(page: page, expired: widget.showExpired);
    setState(() {
      _users = data['users'] ?? [];
      _totalUsers = (data['total'] as num?)?.toInt() ?? 0;
      _totalPages = (data['pages'] as num?)?.toInt() ?? 1;
      _loading = false;
    });
  }

  String _fmtBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    if (bytes < 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  List<dynamic> get _filtered {
    final q = _searchCtrl.text.trim().toLowerCase();
    if (q.isEmpty) return _users;
    return _users.where((u) => (u['username']?.toString() ?? '').toLowerCase().contains(q)).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(
        title: Text(widget.showExpired ? 'کاربران منقضی' : 'مدیریت کاربران'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: () => _load(page: _currentPage)),
        ],
      ),
      body: Column(
        children: [
          // ─── آمار و جستجو ───
          Container(
            color: AppTheme.darkCard,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              children: [
                Row(
                  children: [
                    _chip('کل: $_totalUsers', AppTheme.primaryColor),
                    const SizedBox(width: 8),
                    _chip('صفحه $_currentPage از $_totalPages', AppTheme.textSecondary),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'جستجو بر اساس نام کاربری...',
                    prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.textSecondary),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    filled: true,
                    fillColor: AppTheme.darkBg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ─── لیست کاربران ───
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
                : _filtered.isEmpty
                    ? const Center(child: Text('کاربری یافت نشد', style: TextStyle(color: AppTheme.textSecondary)))
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: _filtered.length,
                        itemBuilder: (_, i) => _userCard(_filtered[i]),
                      ),
          ),

          // ─── صفحه‌بندی ───
          if (_totalPages > 1)
            Container(
              color: AppTheme.darkCard,
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_right_rounded),
                    color: _currentPage > 1 ? Colors.white : AppTheme.textSecondary,
                    onPressed: _currentPage > 1 ? () => _load(page: _currentPage - 1) : null,
                  ),
                  ..._buildPageButtons(),
                  IconButton(
                    icon: const Icon(Icons.chevron_left_rounded),
                    color: _currentPage < _totalPages ? Colors.white : AppTheme.textSecondary,
                    onPressed: _currentPage < _totalPages ? () => _load(page: _currentPage + 1) : null,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _buildPageButtons() {
    final pages = <int>[];
    if (_totalPages <= 5) {
      pages.addAll(List.generate(_totalPages, (i) => i + 1));
    } else {
      pages.add(1);
      if (_currentPage > 3) pages.add(-1);
      for (int p = (_currentPage - 1).clamp(2, _totalPages - 1);
           p <= (_currentPage + 1).clamp(2, _totalPages - 1); p++) {
        pages.add(p);
      }
      if (_currentPage < _totalPages - 2) pages.add(-1);
      pages.add(_totalPages);
    }

    return pages.map((p) {
      if (p == -1) return const Padding(padding: EdgeInsets.symmetric(horizontal: 4), child: Text('...', style: TextStyle(color: AppTheme.textSecondary)));
      final isActive = p == _currentPage;
      return GestureDetector(
        onTap: isActive ? null : () => _load(page: p),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: 32, height: 32,
          decoration: BoxDecoration(
            color: isActive ? AppTheme.primaryColor : AppTheme.darkCard2,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(child: Text('$p', style: TextStyle(color: isActive ? Colors.white : AppTheme.textSecondary, fontSize: 13))),
        ),
      );
    }).toList();
  }

  Widget _userCard(Map<String, dynamic> u) {
    final dataLimit = (u['data_limit'] as num?)?.toInt() ?? 0;
    final usedTraffic = (u['used_traffic'] as num?)?.toInt() ?? 0;
    final remaining = (dataLimit - usedTraffic).clamp(0, dataLimit);
    final isActive = u['is_active'] == true;
    final isBlocked = u['is_blocked'] == true;
    final createdAt = tehranFromIso(u['created_at']?.toString());
    final expireDate = tehranFromIso(u['expire_date']?.toString());

    Color statusColor;
    String statusLabel;
    if (isBlocked) { statusColor = AppTheme.errorColor; statusLabel = 'مسدود'; }
    else if (!isActive) { statusColor = AppTheme.textSecondary; statusLabel = 'غیرفعال'; }
    else if (remaining <= 0) { statusColor = const Color(0xFFf59e0b); statusLabel = 'حجم تمام'; }
    else { statusColor = const Color(0xFF10b981); statusLabel = 'فعال'; }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: statusColor.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(u['username']?.toString() ?? '',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.15), borderRadius: BorderRadius.circular(20)),
                child: Text(statusLabel, style: TextStyle(color: statusColor, fontSize: 11)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // ستون‌های جدید: تاریخ ایجاد + حجم باقیمانده
          Row(
            children: [
              _infoItem(Icons.calendar_today_outlined, 'ایجاد', createdAt.isNotEmpty ? createdAt : '—'),
              const SizedBox(width: 16),
              _infoItem(Icons.data_usage_rounded, 'باقیمانده', _fmtBytes(remaining)),
              const SizedBox(width: 16),
              _infoItem(Icons.timer_outlined, 'انقضا', expireDate.isNotEmpty ? expireDate : '—'),
            ],
          ),
          const SizedBox(height: 8),
          // نوار مصرف
          if (dataLimit > 0) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (usedTraffic / dataLimit).clamp(0.0, 1.0),
                backgroundColor: AppTheme.darkCard2,
                valueColor: AlwaysStoppedAnimation(statusColor),
                minHeight: 5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${_fmtBytes(usedTraffic)} از ${_fmtBytes(dataLimit)} مصرف شده',
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10),
            ),
          ],
        ],
      ),
    );
  }

  Widget _infoItem(IconData icon, String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, size: 11, color: AppTheme.textSecondary),
            const SizedBox(width: 3),
            Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10)),
          ]),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
              overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }

  Widget _chip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(20)),
      child: Text(text, style: TextStyle(color: color, fontSize: 12)),
    );
  }
}
