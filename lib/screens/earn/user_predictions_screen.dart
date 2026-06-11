import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/tehran_time.dart';
import '../../services/api_service.dart';

class UserPredictionsScreen extends StatefulWidget {
  const UserPredictionsScreen({super.key});

  @override
  State<UserPredictionsScreen> createState() => _UserPredictionsScreenState();
}

class _UserPredictionsScreenState extends State<UserPredictionsScreen> {
  final args = Get.arguments as Map<String, dynamic>? ?? {};
  bool _loading = true;
  String _username = '';
  List<dynamic> _predictions = [];

  @override
  void initState() {
    super.initState();
    _username = args['username'] ?? '';
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final userId = args['user_id'] as int? ?? 0;
    final data = await ApiService().getUserPredictions(userId);
    setState(() {
      _username = data['username'] ?? _username;
      _predictions = data['predictions'] ?? [];
      _loading = false;
    });
  }

  String _fmt(int v) =>
      v.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(
        title: Text('پیش‌بینی‌های $_username'),
        actions: [
          IconButton(
              icon: const Icon(Icons.refresh_rounded), onPressed: _load),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _predictions.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('📋', style: TextStyle(fontSize: 48)),
                      SizedBox(height: 12),
                      Text('هیچ پیش‌بینی درستی ثبت نشده',
                          style: TextStyle(color: AppTheme.textSecondary)),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  color: AppTheme.primaryColor,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _predictions.length,
                    itemBuilder: (_, i) {
                      final p = _predictions[i] as Map<String, dynamic>;
                      final correct = p['is_correct'] as bool?;
                      final color = correct == true
                          ? AppTheme.successColor
                          : correct == false
                              ? AppTheme.errorColor
                              : AppTheme.warningColor;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppTheme.darkCard,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: color.withOpacity(0.4)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${p['team1']}  ⚽  ${p['team2']}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.textPrimary),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: color.withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                        color: color.withOpacity(0.5)),
                                  ),
                                  child: Text(
                                    correct == true
                                        ? '✅ درست'
                                        : correct == false
                                            ? '❌ اشتباه'
                                            : '⏳ انتظار',
                                    style: TextStyle(
                                        color: color,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceAround,
                              children: [
                                Column(
                                  children: [
                                    const Text('پیش‌بینی',
                                        style: TextStyle(
                                            color: AppTheme.textSecondary,
                                            fontSize: 11)),
                                    Text(
                                      '${p['predicted_team1']} – ${p['predicted_team2']}',
                                      style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                          color: AppTheme.primaryColor),
                                    ),
                                  ],
                                ),
                                if (p['result_team1'] != null)
                                  Column(
                                    children: [
                                      const Text('واقعی',
                                          style: TextStyle(
                                              color: AppTheme.textSecondary,
                                              fontSize: 11)),
                                      Text(
                                        '${p['result_team1']} – ${p['result_team2']}',
                                        style: TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                            color: color),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'شرط: ${_fmt((p['bet_amount'] as num?)?.toInt() ?? 0)} ت',
                                  style: const TextStyle(
                                      color: AppTheme.textSecondary,
                                      fontSize: 12),
                                ),
                                if (correct == true)
                                  Text(
                                    '+ ${_fmt((p['win_amount'] as num?)?.toInt() ?? 0)} ت',
                                    style: const TextStyle(
                                        color: AppTheme.successColor,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12),
                                  ),
                                Text(
                                  tehranFromIso(p['created_at'] as String?),
                                  style: const TextStyle(
                                      color: AppTheme.textSecondary,
                                      fontSize: 11),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
