import 'dart:async';
import 'dart:convert';
import 'package:get/get.dart';
import 'package:flutter_v2ray/flutter_v2ray.dart';
import 'package:device_info_plus/device_info_plus.dart';
import '../models/server_model.dart';
import '../models/user_model.dart';
import '../services/storage_service.dart';
import '../services/api_service.dart';
import 'auth_controller.dart';

enum VpnStatus { disconnected, connecting, connected, disconnecting }

class VpnController extends GetxController {
  final StorageService _storage = StorageService();
  AuthController get _authController => Get.find<AuthController>();

  late final FlutterV2ray _v2ray;
  bool _initialized = false;

  final Rx<VpnStatus> status = VpnStatus.disconnected.obs;
  final Rx<ServerModel?> selectedServer = Rx<ServerModel?>(null);

  // آمار ترافیک (از هسته V2Ray)
  final RxInt uploadBytes = 0.obs;
  final RxInt downloadBytes = 0.obs;
  final RxString uploadSpeed = '0 B/s'.obs;
  final RxString downloadSpeed = '0 B/s'.obs;
  final RxString durationText = '00:00:00'.obs;

  Timer? _trafficCheckTimer;
  int _lastReportedBytes = 0; // مجموع بایتی که تا الان به سرور گزارش شده (این session)
  final ApiService _api = ApiService();
  String _deviceId = '';

  bool get isConnected => status.value == VpnStatus.connected;
  bool get isConnecting => status.value == VpnStatus.connecting;
  String get connectionTime => durationText.value;

  @override
  void onInit() {
    super.onInit();
    _initV2Ray();
    _loadSelectedServer();
    _loadDeviceId();
  }

  Future<void> _loadDeviceId() async {
    try {
      _deviceId = await _storage.getOrCreateDeviceId();
    } catch (_) {}
  }

  Future<void> _initV2Ray() async {
    _v2ray = FlutterV2ray(onStatusChanged: _onStatusChanged);
    try {
      await _v2ray.initializeV2Ray(
        notificationIconResourceType: "mipmap",
        notificationIconResourceName: "ic_launcher",
      );
      _initialized = true;
    } catch (e) {
      _initialized = false;
    }
  }

  void _onStatusChanged(V2RayStatus s) {
    // وضعیت
    switch (s.state) {
      case "CONNECTED":
        status.value = VpnStatus.connected;
        break;
      case "CONNECTING":
        status.value = VpnStatus.connecting;
        break;
      case "DISCONNECTED":
        status.value = VpnStatus.disconnected;
        break;
      default:
        break;
    }
    // آمار
    durationText.value = s.duration;
    uploadBytes.value = s.upload;
    downloadBytes.value = s.download;
    uploadSpeed.value = '${UserModel.formatBytes(s.uploadSpeed)}/s';
    downloadSpeed.value = '${UserModel.formatBytes(s.downloadSpeed)}/s';
  }

  Future<void> _loadSelectedServer() async {
    selectedServer.value = await _storage.getSelectedServer();
  }

  Future<void> selectServer(ServerModel server) async {
    selectedServer.value = server;
    await _storage.saveSelectedServer(server);
  }

  Future<void> toggleConnection() async {
    if (isConnected || isConnecting) {
      await disconnect();
    } else {
      await connect();
    }
  }

  Future<void> connect() async {
    final user = _authController.user.value;
    if (user == null) {
      _toast('خطا', 'ابتدا وارد شوید');
      return;
    }
    if (!_checkUserStatus(user)) return;

    if (selectedServer.value == null) {
      _toast('خطا', 'ابتدا یک سرور انتخاب کنید');
      return;
    }
    if (!_initialized) {
      await _initV2Ray();
    }

    final configLink = selectedServer.value!.v2rayConfig.trim();
    if (configLink.isEmpty) {
      _toast('خطا', 'کانفیگ این سرور نامعتبر است');
      return;
    }

    status.value = VpnStatus.connecting;

    try {
      final parser = FlutterV2ray.parseFromURL(configLink);

      // درخواست مجوز VPN
      final granted = await _v2ray.requestPermission();
      if (!granted) {
        status.value = VpnStatus.disconnected;
        _toast('مجوز رد شد', 'برای اتصال باید مجوز VPN را تایید کنید');
        return;
      }

      // فعال کردن sniffing روی inbound — لازم برای عبور ترافیک در حالت tun
      final fullConfig = _enableSniffing(parser.getFullConfiguration());

      await _v2ray.startV2Ray(
        remark: selectedServer.value!.name,
        config: fullConfig,
        proxyOnly: false,
        bypassSubnets: null,
        blockedApps: null,
      );

      _startTrafficCheck();
    } catch (e) {
      status.value = VpnStatus.disconnected;
      _toast('خطا', 'اتصال برقرار نشد: ${e.toString()}');
    }
  }

  // فعال کردن sniffing روی همه inbound ها تا ترافیک tun درست route شود
  String _enableSniffing(String config) {
    try {
      final map = jsonDecode(config) as Map<String, dynamic>;
      final inbounds = map['inbounds'];
      if (inbounds is List) {
        for (final inb in inbounds) {
          if (inb is Map<String, dynamic>) {
            inb['sniffing'] = {
              'enabled': true,
              'destOverride': ['http', 'tls'],
              'metadataOnly': false,
              'routeOnly': false,
            };
          }
        }
      }
      return jsonEncode(map);
    } catch (_) {
      return config;
    }
  }

  Future<void> disconnect() async {
    status.value = VpnStatus.disconnecting;
    // گزارش نهایی مصرف قبل از reset
    await _reportUsageDelta();
    try {
      await _v2ray.stopV2Ray();
    } catch (_) {}
    status.value = VpnStatus.disconnected;
    _stopTrafficCheck();
    _resetStats();
    _lastReportedBytes = 0;
  }

  bool _checkUserStatus(UserModel user) {
    if (user.isBlocked) {
      _toast('حساب مسدود', 'حساب کاربری شما مسدود شده است');
      return false;
    }
    if (!user.isActive) {
      _toast('حساب غیرفعال', 'حساب کاربری شما فعال نیست');
      return false;
    }
    if (user.isExpired) {
      _toast('اشتراک منقضی', 'اشتراک شما منقضی شده است');
      return false;
    }
    if (!user.hasTraffic) {
      _toast('حجم تمام شد', 'حجم اشتراک شما تمام شده است');
      return false;
    }
    return true;
  }

  // پینگ گرفتن یک سرور
  Future<int> pingServer(ServerModel server) async {
    try {
      if (!_initialized) await _initV2Ray();
      final parser = FlutterV2ray.parseFromURL(server.v2rayConfig.trim());
      final delay = await _v2ray.getServerDelay(config: parser.getFullConfiguration());
      return delay;
    } catch (e) {
      return -1;
    }
  }

  void _startTrafficCheck() {
    _trafficCheckTimer?.cancel();
    _lastReportedBytes = 0;
    // هر ۱۵ ثانیه مصرف را به سرور گزارش کن و حجم باقیمانده را بررسی کن
    _trafficCheckTimer = Timer.periodic(const Duration(seconds: 15), (_) async {
      await _reportUsageDelta();
      final user = _authController.user.value;
      if (user != null && !user.hasTraffic) {
        await disconnect();
        _toast('حجم تمام شد', 'اتصال قطع شد - حجم اشتراک تمام شد');
      }
    });
  }

  // گزارش اختلاف مصرف از آخرین گزارش به سرور
  Future<void> _reportUsageDelta() async {
    final currentTotal = uploadBytes.value + downloadBytes.value;
    final delta = currentTotal - _lastReportedBytes;
    if (delta <= 0) return;
    _lastReportedBytes = currentTotal;
    final result = await _api.reportUsage(delta,
        deviceId: _deviceId, serverId: selectedServer.value?.id ?? 0);
    if (result != null) {
      // به‌روزرسانی اطلاعات کاربر با مقادیر سرور
      final user = _authController.user.value;
      if (user != null) {
        _authController.user.value = UserModel(
          id: user.id,
          username: user.username,
          token: user.token,
          dataLimitBytes: result['data_limit'] ?? user.dataLimitBytes,
          usedTrafficBytes: result['used_traffic'] ?? user.usedTrafficBytes,
          expireDate: user.expireDate,
          isActive: !(result['exhausted'] ?? false) && user.isActive,
          isBlocked: user.isBlocked,
          maxDevices: user.maxDevices,
          note: user.note,
        );
      }
    }
  }

  void _stopTrafficCheck() {
    _trafficCheckTimer?.cancel();
    _trafficCheckTimer = null;
  }

  void _resetStats() {
    uploadBytes.value = 0;
    downloadBytes.value = 0;
    uploadSpeed.value = '0 B/s';
    downloadSpeed.value = '0 B/s';
    durationText.value = '00:00:00';
  }

  void _toast(String title, String msg) {
    Get.snackbar(title, msg,
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 3));
  }

  @override
  void onClose() {
    _stopTrafficCheck();
    super.onClose();
  }
}
