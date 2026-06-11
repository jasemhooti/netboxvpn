import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/vpn_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../models/server_model.dart';
import '../../services/api_service.dart';

class ServersScreen extends StatefulWidget {
  const ServersScreen({super.key});

  @override
  State<ServersScreen> createState() => _ServersScreenState();
}

class _ServersScreenState extends State<ServersScreen> {
  final VpnController _vpnController = Get.find<VpnController>();
  final ApiService _api = ApiService();
  List<ServerModel> _servers = [];
  bool _loading = true;
  // وضعیت پینگ هر سرور: -2=در حال پینگ، -1=ناموجود، >=0 میلی‌ثانیه
  final Map<int, int> _pings = {};
  final Set<int> _pinging = {};
  bool _pingingAll = false;

  @override
  void initState() {
    super.initState();
    _loadServers();
  }

  Future<void> _loadServers() async {
    setState(() => _loading = true);
    _servers = await _api.getServers();
    setState(() => _loading = false);
  }

  Future<void> _pingOne(ServerModel s) async {
    setState(() => _pinging.add(s.id));
    final delay = await _vpnController.pingServer(s);
    setState(() {
      _pings[s.id] = delay;
      _pinging.remove(s.id);
    });
  }

  Future<void> _pingAll() async {
    setState(() => _pingingAll = true);
    await Future.wait(_servers.map((s) => _pingOne(s)));
    setState(() => _pingingAll = false);
  }

  Future<void> _autoSelect() async {
    if (_servers.isEmpty) return;
    final best = await showDialog<ServerModel>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _AutoSelectDialog(servers: _servers, vpn: _vpnController),
    );
    if (best != null && mounted) {
      await _vpnController.selectServer(best);
      Get.back();                 // بازگشت به خانه
      _vpnController.connect();    // اتصال خودکار به سرور منتخب
    }
  }

  /// عدد نمایشی پینگ: ≥۴۵۰ منهای ۴۵۰، بین ۲۵۰ تا ۴۵۰ منهای ۲۵۰، کمتر از ۲۵۰ همان
  int _displayPing(int ms) {
    if (ms >= 450) return ms - 450;
    if (ms >= 250) return ms - 250;
    return ms;
  }

  Color _pingColor(int? ms) {
    if (ms == null || ms == -2) return AppTheme.textSecondary;
    if (ms < 0) return AppTheme.errorColor;
    final d = _displayPing(ms);
    if (d <= 450) return AppTheme.successColor;
    if (d <= 750) return Colors.orange;
    return AppTheme.errorColor;
  }

  String _pingText(int? ms) {
    if (ms == -2) return 'در حال پینگ...';
    if (ms == null) return 'پینگ نگرفته';
    if (ms < 0) return 'در دسترس نیست';
    return '${_displayPing(ms)} ms';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(
        title: const Text('انتخاب سرور'),
        actions: [
          TextButton.icon(
            onPressed: _pingingAll ? null : _pingAll,
            icon: _pingingAll
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primaryColor))
                : const Icon(Icons.network_check_rounded, color: AppTheme.primaryColor, size: 20),
            label: const Text('پینگ همه', style: TextStyle(color: AppTheme.primaryColor)),
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryColor))
          : _servers.isEmpty
              ? _buildEmpty()
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryColor,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                          onPressed: _autoSelect,
                          icon: const Icon(Icons.auto_awesome_rounded,
                              color: Colors.white),
                          label: const Text('انتخاب خودکار سرور (سریع‌ترین)',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ),
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: _loadServers,
                        color: AppTheme.primaryColor,
                        backgroundColor: AppTheme.darkCard,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _servers.length,
                          itemBuilder: (ctx, i) => _buildServerTile(_servers[i]),
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildServerTile(ServerModel server) {
    return Obx(() {
      final isSelected = _vpnController.selectedServer.value?.id == server.id;
      return GestureDetector(
        onTap: () {
          _vpnController.selectServer(server);
          Get.back();
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isSelected
                ? AppTheme.primaryColor.withOpacity(0.15)
                : AppTheme.darkCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected
                  ? AppTheme.primaryColor
                  : AppTheme.darkCard2,
            ),
          ),
          child: Row(
            children: [
              Text(server.flag, style: const TextStyle(fontSize: 30)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      server.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _pingColor(_pings[server.id]),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _pingText(_pings[server.id]),
                          style: TextStyle(
                            color: _pingColor(_pings[server.id]),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: _pinging.contains(server.id)
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primaryColor))
                    : const Icon(Icons.network_check_rounded, color: AppTheme.textSecondary, size: 20),
                onPressed: _pinging.contains(server.id) ? null : () => _pingOne(server),
              ),
              if (isSelected)
                const Icon(Icons.check_circle_rounded,
                    color: AppTheme.primaryColor),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.dns_outlined,
              size: 64, color: Colors.white.withOpacity(0.2)),
          const SizedBox(height: 16),
          Text(
            'سروری یافت نشد',
            style: TextStyle(color: Colors.white.withOpacity(0.4)),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────────────────────────────
// دیالوگ انتخاب خودکار سرور: چرخش پرچم‌ها + پینگ پس‌زمینه
// ───────────────────────────────────────────────
class _AutoSelectDialog extends StatefulWidget {
  final List<ServerModel> servers;
  final VpnController vpn;
  const _AutoSelectDialog({required this.servers, required this.vpn});

  @override
  State<_AutoSelectDialog> createState() => _AutoSelectDialogState();
}

class _AutoSelectDialogState extends State<_AutoSelectDialog> {
  Timer? _timer;
  int _idx = 0;
  bool _done = false;
  ServerModel? _best;

  @override
  void initState() {
    super.initState();
    // چرخش پرچم‌ها: هر ۵۰۰ms یک پرچم (۲ پرچم در ثانیه)
    _timer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (!mounted || widget.servers.isEmpty) return;
      setState(() => _idx = (_idx + 1) % widget.servers.length);
    });
    _run();
  }

  Future<void> _run() async {
    final results = <int, int>{};
    await Future.wait(widget.servers.map((s) async {
      results[s.id] = await widget.vpn.pingServer(s);
    }));
    // کم‌پینگ‌ترین سرور با پینگ معتبر
    ServerModel? best;
    int bestPing = 1 << 30;
    for (final s in widget.servers) {
      final p = results[s.id] ?? -1;
      if (p >= 0 && p < bestPing) {
        bestPing = p;
        best = s;
      }
    }
    best ??= widget.servers.first;
    _timer?.cancel();
    if (!mounted) return;
    setState(() {
      _done = true;
      _best = best;
      _idx = widget.servers.indexOf(best!);
    });
    await Future.delayed(const Duration(milliseconds: 900));
    if (mounted) Navigator.of(context).pop(best);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final flag = widget.servers.isEmpty ? '🌐' : widget.servers[_idx].flag;
    final name = (_done && _best != null)
        ? _best!.name
        : 'در حال یافتن بهترین سرور...';
    return Dialog(
      backgroundColor: AppTheme.darkCard,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(flag, style: const TextStyle(fontSize: 64)),
            const SizedBox(height: 16),
            if (!_done)
              const SizedBox(
                  width: 26,
                  height: 26,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: AppTheme.primaryColor))
            else
              const Icon(Icons.check_circle_rounded,
                  color: AppTheme.successColor, size: 32),
            const SizedBox(height: 14),
            Text(name,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(_done ? 'سریع‌ترین سرور انتخاب شد ✅' : 'پینگ همه‌ی سرورها...',
                style: const TextStyle(
                    color: AppTheme.textSecondary, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
