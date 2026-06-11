import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/earn_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../models/match_model.dart';
import '../../routes/app_routes.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  final ctrl = EarnController.to;

  @override
  void initState() {
    super.initState();
    ctrl.fetchLeaderboard();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(
        title: const Text('برترین پیش‌بینی‌کنندگان'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: ctrl.fetchLeaderboard,
          ),
        ],
      ),
      body: Obx(() {
        if (ctrl.isLoadingLeaderboard.value) {
          return const Center(child: CircularProgressIndicator());
        }
        if (ctrl.leaderboard.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('🏆', style: TextStyle(fontSize: 64)),
                SizedBox(height: 16),
                Text('هنوز کسی پیش‌بینی درستی نداشته',
                    style: TextStyle(color: AppTheme.textSecondary)),
              ],
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: ctrl.fetchLeaderboard,
          color: AppTheme.primaryColor,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // هدر
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1D1F33), Color(0xFF252742)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Column(
                  children: [
                    Text('🏆', style: TextStyle(fontSize: 40)),
                    SizedBox(height: 8),
                    Text(
                      '۵ پیش‌بینی‌کننده برتر',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: AppTheme.textPrimary),
                    ),
                    SizedBox(height: 4),
                    Text('بر اساس تعداد پیش‌بینی‌های درست',
                        style: TextStyle(
                            color: AppTheme.textSecondary, fontSize: 12)),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // لیست
              ...ctrl.leaderboard.asMap().entries.map((e) {
                return _LeaderCard(
                    rank: e.key + 1, entry: e.value);
              }),
            ],
          ),
        );
      }),
    );
  }
}

class _LeaderCard extends StatelessWidget {
  final int rank;
  final LeaderboardEntry entry;
  const _LeaderCard({required this.rank, required this.entry});

  @override
  Widget build(BuildContext context) {
    final medals = ['🥇', '🥈', '🥉', '4️⃣', '5️⃣'];
    final medal = rank <= 5 ? medals[rank - 1] : '#$rank';
    final pct = entry.totalCount > 0
        ? (entry.correctCount / entry.totalCount * 100).toStringAsFixed(0)
        : '0';

    return GestureDetector(
      onTap: () => Get.toNamed(
        AppRoutes.earnUserPredictions,
        arguments: {'user_id': entry.userId, 'username': entry.username},
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.darkCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: rank == 1
                ? const Color(0xFFFFD700).withOpacity(0.5)
                : rank == 2
                    ? const Color(0xFFC0C0C0).withOpacity(0.4)
                    : rank == 3
                        ? const Color(0xFFCD7F32).withOpacity(0.4)
                        : AppTheme.darkCard2,
          ),
        ),
        child: Row(
          children: [
            Text(medal, style: const TextStyle(fontSize: 28)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.username,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: AppTheme.textPrimary),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${entry.correctCount} درست از ${entry.totalCount} پیش‌بینی',
                    style: const TextStyle(
                        color: AppTheme.textSecondary, fontSize: 12),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$pct%',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: int.parse(pct) >= 50
                        ? AppTheme.successColor
                        : AppTheme.warningColor,
                  ),
                ),
                const Text('دقت',
                    style: TextStyle(
                        color: AppTheme.textSecondary, fontSize: 11)),
              ],
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_left_rounded,
                color: AppTheme.textSecondary, size: 18),
          ],
        ),
      ),
    );
  }
}
