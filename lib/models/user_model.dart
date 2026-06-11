class UserModel {
  final int id;
  final String username;
  final String token;
  final int dataLimitBytes;
  final int usedTrafficBytes;
  final DateTime? expireDate;
  final bool isActive;
  final bool isBlocked;
  final int maxDevices;
  final String? note;
  final bool isReseller;
  final bool isAdmin;
  final DateTime? createdAt;

  UserModel({
    required this.id,
    required this.username,
    required this.token,
    required this.dataLimitBytes,
    required this.usedTrafficBytes,
    this.expireDate,
    required this.isActive,
    required this.isBlocked,
    required this.maxDevices,
    this.note,
    this.isReseller = false,
    this.isAdmin = false,
    this.createdAt,
  });

  // حجم باقی‌مانده به بایت
  int get remainingBytes => dataLimitBytes - usedTrafficBytes;

  // درصد مصرف
  double get usagePercent {
    if (dataLimitBytes <= 0) return 0;
    return (usedTrafficBytes / dataLimitBytes).clamp(0.0, 1.0);
  }

  // تبدیل بایت به خوانا
  static String formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  String get dataLimitFormatted => formatBytes(dataLimitBytes);
  String get usedTrafficFormatted => formatBytes(usedTrafficBytes);
  String get remainingFormatted => formatBytes(remainingBytes);

  bool get isExpired {
    if (expireDate == null) return false;
    return DateTime.now().isAfter(expireDate!);
  }

  bool get hasTraffic => remainingBytes > 0;

  /// روزهای باقیمانده تا انقضا
  int? get daysLeft {
    if (expireDate == null) return null;
    final diff = expireDate!.difference(DateTime.now());
    return diff.inDays < 0 ? 0 : diff.inDays + (diff.inSeconds % 86400 > 0 ? 1 : 0);
  }

  /// متن زمان باقیمانده (مثلاً "۱۰ روز دیگر" یا "منقضی شده")
  String get expiryText {
    if (expireDate == null) return 'بدون انقضا';
    final days = daysLeft ?? 0;
    if (days <= 0) return 'منقضی شده';
    if (days == 1) return 'فردا منقضی می‌شود';
    return '$days روز دیگر';
  }

  static DateTime? _parseDate(dynamic raw) {
    if (raw == null) return null;
    final s = raw.toString();
    final utcStr = (s.endsWith('Z') || s.contains('+')) ? s : '${s}Z';
    return DateTime.tryParse(utcStr);
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] ?? 0,
      username: json['username'] ?? '',
      token: json['token'] ?? '',
      dataLimitBytes: json['data_limit'] ?? 0,
      usedTrafficBytes: json['used_traffic'] ?? 0,
      expireDate: _parseDate(json['expire_date']),
      isActive: json['is_active'] ?? false,
      isBlocked: json['is_blocked'] ?? false,
      maxDevices: json['max_devices'] ?? 1,
      note: json['note'],
      isReseller: json['is_reseller'] ?? false,
      isAdmin: json['is_admin'] ?? false,
      createdAt: _parseDate(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'token': token,
      'data_limit': dataLimitBytes,
      'used_traffic': usedTrafficBytes,
      'expire_date': expireDate?.toIso8601String(),
      'is_active': isActive,
      'is_blocked': isBlocked,
      'max_devices': maxDevices,
      'note': note,
      'is_admin': isAdmin,
      'created_at': createdAt?.toIso8601String(),
    };
  }
}
