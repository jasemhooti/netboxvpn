class NewsModel {
  final int id;
  final String title;
  final String body;
  final String? imageUrl;
  final DateTime createdAt;
  final bool isPinned;

  NewsModel({
    required this.id,
    required this.title,
    required this.body,
    this.imageUrl,
    required this.createdAt,
    this.isPinned = false,
  });

  factory NewsModel.fromJson(Map<String, dynamic> json) {
    return NewsModel(
      id: json['id'] ?? 0,
      title: json['title'] ?? '',
      body: json['body'] ?? '',
      imageUrl: json['image_url'],
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
      isPinned: json['is_pinned'] ?? false,
    );
  }
}
