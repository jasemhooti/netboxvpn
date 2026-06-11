import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/earn_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/tehran_time.dart';
import '../../models/match_model.dart';

class MyPredictionsScreen extends StatefulWidget {
  const MyPredictionsScreen({super.key});

  @override
  State<MyPredictionsScreen> createState() => _MyPredictionsScreenState();
}

class _MyPredictionsScreenState extends State<MyPredictionsScreen> {
  final ctrl = EarnController.to;

  @override
  void initState() {
    super.initState();
    ctrl.fetchMyPredictions();
  }

  String _fmt(int v) =>
      v.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(
        title: const Text('پیش‌بینی‌های من'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: ctrl.fetchMyPredictions,
          ),
        ],
      ),
      body: Obx(() {
        if (ctrl.isLoadingPredictions.value) {
          return const Center(child: CircularProgressIndicator());
        }
        if (ctrl.myPredictions.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('📋', style: TextStyle(fontSize: 48)),
                SizedBox(height: 12),
                Text('هنوز پیش‌بینی‌ای ثبت نکرده‌اید',
                    style: TextStyle(color: AppTheme.textSecondary)),
              ],
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: ctrl.fetchMyPredictions,
          color: AppTheme.primaryColor,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: ctrl.myPredictions.length,
            itemBuilder: (_, i) => _PredCard(pred: ctrl.myPredictions[i]),
          ),
        );
      }),
    );
  }
}

class _PredCard extends StatelessWidget {
  final MyPredictionModel pred;
  const _PredCard({required this.pred});

  String _fmt(int v) =>
      v.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');

  @override
  Widget build(BuildContext context) {
    Color borderColor;
    Widget statusBadge;

    if (pred.isCorrect == null) {
      borderColor = AppTheme.warningColor.withOpacity(0.4);
      statusBadge = _badge('⏳ در انتظار', AppTheme.warningColor);
    } else if (pred.isCorrect == true) {
      borderColor = AppTheme.successColor.withOpacity(0.4);
      statusBadge = _badge('✅ برنده', AppTheme.successColor);
    } else {
      borderColor = AppTheme.errorColor.withOpacity(0.4);
      statusBadge = _badge('❌ بازنده', AppTheme.errorColor);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // بازی
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${pred.team1}  ⚽  ${pred.team2}',
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppTheme.textPrimary),
              ),
              statusBadge,
            ],
          ),
          const SizedBox(height: 10),
          const Divider(color: AppTheme.darkCard2, height: 1),
          const SizedBox(height: 10),

          // نتیجه‌ها
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('پیش‌بینی شما',
                      style: TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                  const SizedBox(height: 4),
                  Text(
                    '${pred.predictedTeam1}  –  ${pred.predictedTeam2}',
                    style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryColor),
                  ),
                ],
              ),
              if (pred.resultTeam1 != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('نتیجه واقعی',
                        style: TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                    const SizedBox(height: 4),
                    Text(
                      '${pred.resultTeam1}  –  ${pred.resultTeam2}',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: pred.isCorrect == true
                            ? AppTheme.successColor
                            : AppTheme.errorColor,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 10),

          // مبالغ
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('شرط: ${_fmt(pred.betAmount)} ت',
                  style: const TextStyle(
                      color: AppTheme.textSecondary, fontSize: 12)),
              Text(
                pred.isCorrect == true
                    ? '+ ${_fmt(pred.winAmount)} ت دریافت شد'
                    : 'در صورت برد: ${_fmt(pred.winAmount)} ت',
                style: TextStyle(
                  color: pred.isCorrect == true
                      ? AppTheme.successColor
                      : AppTheme.textSecondary,
                  fontSize: 12,
                  fontWeight: pred.isCorrect == true
                      ? FontWeight.bold
                      : FontWeight.normal,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            tehranFromIso(pred.createdAt.toUtc().toIso8601String()),
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _badge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(label,
          style: TextStyle(
              color: color, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}
