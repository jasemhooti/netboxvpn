import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../models/news_model.dart';
import '../../services/api_service.dart';

class NewsScreen extends StatefulWidget {
  const NewsScreen({super.key});

  @override
  State<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends State<NewsScreen> {
  List<NewsModel> _news = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadNews();
  }

  Future<void> _loadNews() async {
    setState(() => _loading = true);
    _news = await ApiService().getNews();
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(title: const Text('اخبار و اطلاعیه‌ها')),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
          : _news.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.newspaper_rounded,
                          size: 64, color: Colors.white.withOpacity(0.2)),
                      const SizedBox(height: 16),
                      Text('خبری یافت نشد',
                          style: TextStyle(color: Colors.white.withOpacity(0.4))),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadNews,
                  color: AppTheme.primaryColor,
                  backgroundColor: AppTheme.darkCard,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _news.length,
                    itemBuilder: (ctx, i) => _buildNewsCard(_news[i]),
                  ),
                ),
    );
  }

  Widget _buildNewsCard(NewsModel news) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(16),
        border: news.isPinned
            ? Border.all(color: AppTheme.primaryColor.withOpacity(0.4))
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (news.isPinned) ...[
            Row(
              children: [
                const Icon(Icons.push_pin_rounded,
                    color: AppTheme.primaryColor, size: 14),
                const SizedBox(width: 4),
                const Text('پین شده',
                    style: TextStyle(
                        color: AppTheme.primaryColor, fontSize: 11)),
              ],
            ),
            const SizedBox(height: 8),
          ],
          Text(
            news.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            news.body,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 13,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '${news.createdAt.year}/${news.createdAt.month}/${news.createdAt.day}',
            style: TextStyle(
              color: Colors.white.withOpacity(0.3),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
