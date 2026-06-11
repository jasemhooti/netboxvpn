class PlanModel {
  final int id;
  final String name;
  final int price;
  final int dataLimitBytes;
  final int durationDays;
  final int maxDevices;
  final String description;
  final bool isPopular;

  PlanModel({
    required this.id,
    required this.name,
    required this.price,
    required this.dataLimitBytes,
    required this.durationDays,
    required this.maxDevices,
    required this.description,
    this.isPopular = false,
  });

  String get dataFormatted {
    if (dataLimitBytes >= 1024 * 1024 * 1024) {
      return '${(dataLimitBytes / (1024 * 1024 * 1024)).toStringAsFixed(0)} GB';
    }
    return '${(dataLimitBytes / (1024 * 1024)).toStringAsFixed(0)} MB';
  }

  String get priceFormatted {
    final formatted = price.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]},',
    );
    return '$formatted تومان';
  }

  factory PlanModel.fromJson(Map<String, dynamic> json) {
    return PlanModel(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      price: json['price'] ?? 0,
      dataLimitBytes: json['data_limit'] ?? 0,
      durationDays: json['duration_days'] ?? 30,
      maxDevices: json['max_devices'] ?? 1,
      description: json['description'] ?? '',
      isPopular: json['is_popular'] ?? false,
    );
  }
}
