import 'package:flutter/material.dart';
import '../../../models/server_model.dart';
import '../../../core/theme/app_theme.dart';

class ServerCard extends StatelessWidget {
  final ServerModel? server;
  final VoidCallback onTap;

  const ServerCard({super.key, this.server, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.darkCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.darkCard2),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppTheme.darkCard2,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  server?.flag ?? '🌐',
                  style: const TextStyle(fontSize: 24),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    server?.name ?? 'انتخاب سرور',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (server != null) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _getPingColor(server!.pingStatus),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          server!.pingText,
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppTheme.textSecondary,
            ),
          ],
        ),
      ),
    );
  }

  Color _getPingColor(String status) {
    switch (status) {
      case 'excellent': return AppTheme.successColor;
      case 'good': return Colors.lightGreen;
      case 'fair': return AppTheme.warningColor;
      default: return AppTheme.errorColor;
    }
  }
}
