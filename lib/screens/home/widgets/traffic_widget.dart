import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

class TrafficWidget extends StatelessWidget {
  final String uploadSpeed;
  final String downloadSpeed;
  final String uploadTotal;
  final String downloadTotal;

  const TrafficWidget({
    super.key,
    required this.uploadSpeed,
    required this.downloadSpeed,
    required this.uploadTotal,
    required this.downloadTotal,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.darkCard2),
      ),
      child: Row(
        children: [
          Expanded(child: _buildStat('↑', uploadSpeed, uploadTotal, AppTheme.primaryColor)),
          Container(width: 1, height: 50, color: AppTheme.darkCard2),
          Expanded(child: _buildStat('↓', downloadSpeed, downloadTotal, AppTheme.secondaryColor)),
        ],
      ),
    );
  }

  Widget _buildStat(String arrow, String speed, String total, Color color) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(arrow, style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(width: 4),
            Text(speed, style: const TextStyle(color: Colors.white, fontSize: 14)),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'مجموع: $total',
          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
        ),
      ],
    );
  }
}
