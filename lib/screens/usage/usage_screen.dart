import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/theme/app_theme.dart';
import '../../models/user_model.dart';
import '../../services/api_service.dart';

class UsageScreen extends StatefulWidget {
  const UsageScreen({super.key});

  @override
  State<UsageScreen> createState() => _UsageScreenState();
}

class _UsageScreenState extends State<UsageScreen> {
  final ApiService _api = ApiService();
  List<dynamic> _days = [];
  List<int> _hours = List.filled(24, 0);
  String? _selectedDate;
  bool _loadingDays = true;
  bool _loadingHours = false;

  @override
  void initState() {
    super.initState();
    _loadDays();
  }

  Future<void> _loadDays() async {
    setState(() => _loadingDays = true);
    _days = await _api.getUsageHistory(days: 7);
    setState(() => _loadingDays = false);
  }

  Future<void> _selectDay(String date) async {
    setState(() { _selectedDate = date; _loadingHours = true; });
    _hours = await _api.getUsageDay(date);
    setState(() => _loadingHours = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(title: const Text('مدیریت مصرف')),
      body: RefreshIndicator(
      onRefresh: _loadDays,
      color: AppTheme.primaryColor,
      backgroundColor: AppTheme.darkCard,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('مصرف روزانه (۷ روز اخیر)',
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          const Text('روی هر روز بزنید تا نمودار ۲۴ ساعته‌اش را ببینید',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
          const SizedBox(height: 16),

          if (_loadingDays)
            const Center(child: Padding(padding: EdgeInsets.all(30),
                child: CircularProgressIndicator(color: AppTheme.primaryColor)))
          else
            _buildDailyBars(),

          const SizedBox(height: 24),

          if (_selectedDate != null) ...[
            Text('نمودار ۲۴ ساعته — $_selectedDate',
                style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Container(
              height: 240,
              padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
              decoration: BoxDecoration(
                color: AppTheme.darkCard,
                borderRadius: BorderRadius.circular(16),
              ),
              child: _loadingHours
                  ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
                  : _buildHourlyChart(),
            ),
          ],
        ],
      ),
      ),
    );
  }

  Widget _buildDailyBars() {
    if (_days.isEmpty) {
      return const Center(child: Padding(padding: EdgeInsets.all(20),
          child: Text('داده‌ای نیست', style: TextStyle(color: AppTheme.textSecondary))));
    }
    final maxBytes = _days.fold<int>(1, (m, d) => (d['bytes'] as int) > m ? d['bytes'] : m);
    return Column(
      children: _days.map((d) {
        final bytes = d['bytes'] as int;
        final pct = bytes / maxBytes;
        final isSel = _selectedDate == d['date'];
        return GestureDetector(
          onTap: () => _selectDay(d['date']),
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isSel ? AppTheme.primaryColor.withOpacity(0.15) : AppTheme.darkCard,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: isSel ? AppTheme.primaryColor : AppTheme.darkCard2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(d['date'], style: const TextStyle(color: Colors.white, fontSize: 13)),
                    Text(UserModel.formatBytes(bytes),
                        style: const TextStyle(color: AppTheme.primaryColor, fontSize: 13, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: pct,
                    backgroundColor: AppTheme.darkCard2,
                    valueColor: const AlwaysStoppedAnimation(AppTheme.primaryColor),
                    minHeight: 6,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildHourlyChart() {
    // ساعت‌ها به صورت ۱ تا ۲۴ نمایش داده می‌شوند
    // ایندکس ۰ (بامداد ۰۰:۰۰) آخر قرار می‌گیرد — نمایش ۰۱ تا ۲۴
    // آرایه اصلی: hours[0]=بامداد ... hours[23]=ساعت۲۳
    // ما از ساعت ۱ شروع می‌کنیم: spot.x = 1..23 + ساعت ۰۰ در انتها (x=24)
    final List<FlSpot> spots = [];
    for (int i = 1; i <= 23; i++) {
      spots.add(FlSpot(i.toDouble(), _hours[i] / (1024 * 1024)));
    }
    // ساعت ۰۰ (بامداد) در انتها با x=24 (نمایش ۲۴:۰۰)
    spots.add(FlSpot(24.0, _hours[0] / (1024 * 1024)));

    return LineChart(
      LineChartData(
        minX: 1, maxX: 24, minY: 0,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => FlLine(color: AppTheme.darkCard2, strokeWidth: 1),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 38,
            getTitlesWidget: (v, _) => Text('${v.toInt()}',
                style: const TextStyle(color: AppTheme.textSecondary, fontSize: 9)),
          )),
          bottomTitles: AxisTitles(sideTitles: SideTitles(
            showTitles: true,
            interval: 4,
            getTitlesWidget: (v, _) {
              final h = v.toInt();
              // x=24 یعنی ساعت ۲۴ (بامداد بعدی)
              final label = h == 24 ? '00:00' : '$h:00';
              return Text(label,
                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 9));
            },
          )),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: AppTheme.primaryColor,
            barWidth: 2.5,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: AppTheme.primaryColor.withOpacity(0.15),
            ),
          ),
        ],
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipItems: (touchSpots) => touchSpots.map((s) {
              final h = s.x.toInt();
              final label = h == 24 ? '00:00' : '${h.toString().padLeft(2, '0')}:00';
              return LineTooltipItem(
                'ساعت $label\n${s.y.toStringAsFixed(1)} MB',
                const TextStyle(color: Colors.white, fontSize: 11),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}
