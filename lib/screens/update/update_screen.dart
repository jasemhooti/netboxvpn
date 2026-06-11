import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:dio/dio.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../services/api_service.dart';

class UpdateScreen extends StatefulWidget {
  const UpdateScreen({super.key});

  @override
  State<UpdateScreen> createState() => _UpdateScreenState();
}

class _UpdateScreenState extends State<UpdateScreen>
    with SingleTickerProviderStateMixin {
  static const _installChannel = MethodChannel('netboxvpn/installer');

  final ApiService _api = ApiService();
  Map<String, dynamic>? _updateInfo;
  bool _loading = true;

  // وضعیت دانلود
  bool _downloading = false;
  double _progress = 0.0;
  int _received = 0;
  int _total = 0;
  String? _savedPath;
  CancelToken? _cancelToken;

  late AnimationController _shimmerCtrl;

  @override
  void initState() {
    super.initState();
    _shimmerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
    _load();
  }

  @override
  void dispose() {
    _shimmerCtrl.dispose();
    _cancelToken?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    _updateInfo = await _api.getUpdateInfo();
    setState(() => _loading = false);
  }

  String _fmt(int bytes) {
    if (bytes <= 0) return '0 B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> _startDownload() async {
    final url = _updateInfo?['url'] as String? ?? '';
    if (url.isEmpty) return;

    setState(() {
      _downloading = true;
      _progress = 0;
      _received = 0;
      _total = 0;
      _savedPath = null;
    });

    try {
      // مسیر دانلود از طریق MethodChannel (FileProvider به این دسترسی داره)
      final downloadDir = await _installChannel.invokeMethod<String>('getDownloadPath')
          ?? '/sdcard/Download';
      final savePath = '$downloadDir/NetboxVPN_update.apk';
      _cancelToken = CancelToken();

      await Dio().download(
        url,
        savePath,
        cancelToken: _cancelToken,
        onReceiveProgress: (received, total) {
          if (mounted) {
            setState(() {
              _received = received;
              _total = total;
              _progress = total > 0 ? received / total : 0;
            });
          }
        },
      );

      if (mounted) {
        setState(() {
          _downloading = false;
          _savedPath = savePath;
        });
      }
    } on DioException catch (e) {
      if (!CancelToken.isCancel(e) && mounted) {
        setState(() => _downloading = false);
        _snack('خطا در دانلود: ${e.message}', isError: true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _downloading = false);
        _snack('خطا: $e', isError: true);
      }
    }
  }

  Future<void> _installApk() async {
    if (_savedPath == null) return;
    try {
      await _installChannel.invokeMethod('installApk', {'path': _savedPath});
    } catch (e) {
      _snack('خطا در نصب: $e', isError: true);
    }
  }

  void _cancelDownload() {
    _cancelToken?.cancel();
    if (mounted) setState(() { _downloading = false; _progress = 0; });
  }

  void _snack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? AppTheme.errorColor : AppTheme.successColor,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(title: const Text('بروزرسانی'), backgroundColor: AppTheme.darkBg),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
          : _buildBody(),
    );
  }

  // مقایسه نسخه‌ها — true یعنی نسخه فعلی برابر یا جدیدتر از latestVersion است
  bool _isUpToDate(String latestVersion) {
    final cur = AppConstants.appVersion.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final lat = latestVersion.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final len = cur.length > lat.length ? cur.length : lat.length;
    for (int i = 0; i < len; i++) {
      final c = i < cur.length ? cur[i] : 0;
      final l = i < lat.length ? lat[i] : 0;
      if (c > l) return true;
      if (c < l) return false;
    }
    return true;
  }

  Widget _buildBody() {
    final isActive = _updateInfo?['active'] == true;
    final version = _updateInfo?['version'] as String? ?? '';
    final changelog = _updateInfo?['changelog'] as String? ?? '';
    final sizeMb = _updateInfo?['size_mb'] as String? ?? '';

    if (!isActive || version.isEmpty || _isUpToDate(version)) {
      return Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.check_circle_outline_rounded,
              size: 80, color: AppTheme.successColor),
          const SizedBox(height: 20),
          const Text('شما نسخه بروز دارید',
              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('نسخه فعلی: ${AppConstants.appVersion}',
              style: const TextStyle(color: AppTheme.textSecondary)),
        ]),
      );
    }

    return ListView(padding: const EdgeInsets.all(20), children: [
      // هدر نسخه
      Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: LinearGradient(
              colors: [AppTheme.primaryColor.withOpacity(0.3), AppTheme.darkCard]),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.primaryColor.withOpacity(0.4)),
        ),
        child: Column(children: [
          const Icon(Icons.system_update_alt_rounded,
              color: AppTheme.primaryColor, size: 52),
          const SizedBox(height: 12),
          Text('نسخه جدید $version',
              style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text('نسخه فعلی شما: ${AppConstants.appVersion}',
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
          if (sizeMb.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                  color: AppTheme.darkCard2, borderRadius: BorderRadius.circular(12)),
              child: Text('حجم: $sizeMb MB',
                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
            ),
          ],
        ]),
      ),
      const SizedBox(height: 20),

      // تغییرات
      if (changelog.isNotEmpty) ...[
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
              color: AppTheme.darkCard, borderRadius: BorderRadius.circular(16)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [
              Icon(Icons.auto_awesome_rounded, color: AppTheme.primaryColor, size: 18),
              SizedBox(width: 8),
              Text('چه چیزی بروز شد؟',
                  style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 12),
            Text(changelog,
                style: const TextStyle(color: AppTheme.textSecondary, height: 1.8)),
          ]),
        ),
        const SizedBox(height: 24),
      ],

      // وضعیت دانلود
      if (_downloading)
        _buildProgressBar()
      else if (_savedPath != null)
        _buildInstallButton()
      else
        _buildDownloadButton(),
    ]);
  }

  Widget _buildProgressBar() {
    final pct = (_progress * 100).toStringAsFixed(1);
    final receivedStr = _fmt(_received);
    final totalStr = _total > 0 ? _fmt(_total) : '...';

    return AnimatedBuilder(
      animation: _shimmerCtrl,
      builder: (_, __) {
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
              color: AppTheme.darkCard, borderRadius: BorderRadius.circular(16)),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('در حال دانلود...',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              Text('$receivedStr / $totalStr',
                  style: const TextStyle(color: AppTheme.primaryColor, fontSize: 13)),
            ]),
            const SizedBox(height: 14),
            // Progress bar با shimmer effect
            Stack(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: _progress,
                  backgroundColor: AppTheme.darkCard2,
                  valueColor: const AlwaysStoppedAnimation(AppTheme.primaryColor),
                  minHeight: 18,
                ),
              ),
              // shimmer روی قسمت پر شده
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: FractionallySizedBox(
                  widthFactor: _progress,
                  child: SizedBox(
                    height: 18,
                    child: AnimatedBuilder(
                      animation: _shimmerCtrl,
                      builder: (_, __) => LinearProgressIndicator(
                        value: null,
                        backgroundColor: Colors.transparent,
                        valueColor: AlwaysStoppedAnimation(
                            Colors.white.withOpacity(0.15 * _shimmerCtrl.value)),
                        minHeight: 18,
                      ),
                    ),
                  ),
                ),
              ),
              // درصد روی progress bar
              SizedBox(
                height: 18,
                child: Center(
                  child: Text('$pct٪',
                      style: const TextStyle(
                          color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                ),
              ),
            ]),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _cancelDownload,
                icon: const Icon(Icons.cancel_outlined, size: 18),
                label: const Text('لغو دانلود'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.errorColor,
                  side: const BorderSide(color: AppTheme.errorColor),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ]),
        );
      },
    );
  }

  Widget _buildInstallButton() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.successColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.successColor.withOpacity(0.4)),
      ),
      child: Column(children: [
        const Icon(Icons.check_circle_rounded, color: AppTheme.successColor, size: 44),
        const SizedBox(height: 10),
        const Text('دانلود کامل شد!',
            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        const Text('روی دکمه زیر بزن تا برنامه نصب‌کننده باز شود',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            textAlign: TextAlign.center),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _installApk,
            icon: const Icon(Icons.install_mobile_rounded),
            label: const Text('بروزرسانی اپلیکیشن'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.successColor,
              padding: const EdgeInsets.symmetric(vertical: 16),
              textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _buildDownloadButton() {
    return Column(children: [
      SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: _startDownload,
          icon: const Icon(Icons.download_rounded, size: 22),
          label: const Text('دانلود و نصب'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryColor,
            padding: const EdgeInsets.symmetric(vertical: 18),
            textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      ),
      const SizedBox(height: 12),
      SizedBox(
        width: double.infinity,
        child: TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('بعداً', style: TextStyle(color: AppTheme.textSecondary)),
        ),
      ),
    ]);
  }
}
