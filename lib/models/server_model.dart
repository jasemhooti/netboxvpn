class ServerModel {
  final int id;
  final String name;
  final String flag;
  final String countryCode;
  final String v2rayConfig;
  final bool isActive;
  int ping;

  ServerModel({
    required this.id,
    required this.name,
    required this.flag,
    required this.countryCode,
    required this.v2rayConfig,
    required this.isActive,
    this.ping = -1,
  });

  String get pingText {
    if (ping < 0) return '...';
    if (ping < 100) return '${ping}ms';
    if (ping < 300) return '${ping}ms';
    return '${ping}ms';
  }

  String get pingStatus {
    if (ping < 0) return 'unknown';
    if (ping < 100) return 'excellent';
    if (ping < 200) return 'good';
    if (ping < 300) return 'fair';
    return 'poor';
  }

  factory ServerModel.fromJson(Map<String, dynamic> json) {
    return ServerModel(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      flag: json['flag'] ?? '🌐',
      countryCode: json['country_code'] ?? '',
      v2rayConfig: json['v2ray_config'] ?? '',
      isActive: json['is_active'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'flag': flag,
      'country_code': countryCode,
      'v2ray_config': v2rayConfig,
      'is_active': isActive,
    };
  }
}
