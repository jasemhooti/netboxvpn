import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/earn_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/tehran_time.dart';
import '../../models/match_model.dart';
import '../../routes/app_routes.dart';

String _money(int v) =>
    v.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');

class GamesScreen extends StatefulWidget {
  const GamesScreen({super.key});

  @override
  State<GamesScreen> createState() => _GamesScreenState();
}

class _GamesScreenState extends State<GamesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  final ctrl = EarnController.to;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    ctrl.fetchGames();
    ctrl.fetchSettings();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(
        title: const Text('بازی‌ها'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: ctrl.fetchGames,
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: 'امروز'),
            Tab(text: 'آینده'),
            Tab(text: 'نتایج'),
          ],
          indicatorColor: AppTheme.primaryColor,
          labelColor: AppTheme.primaryColor,
          unselectedLabelColor: AppTheme.textSecondary,
        ),
      ),
      body: Obx(() {
        if (ctrl.isLoadingGames.value) {
          return const Center(child: CircularProgressIndicator());
        }
        return TabBarView(
          controller: _tabs,
          children: [
            _GamesList(games: ctrl.todayGames, emptyMsg: 'امروز بازی‌ای نیست'),
            _GamesList(games: ctrl.futureGames, emptyMsg: 'بازی آینده‌ای ثبت نشده'),
            _GamesList(
                games: ctrl.finishedGames,
                emptyMsg: 'هنوز نتیجه‌ای اعلام نشده',
                isFinished: true),
          ],
        );
      }),
    );
  }
}

class _GamesList extends StatelessWidget {
  final List<FootballMatchModel> games;
  final String emptyMsg;
  final bool isFinished;

  const _GamesList({
    required this.games,
    required this.emptyMsg,
    this.isFinished = false,
  });

  @override
  Widget build(BuildContext context) {
    if (games.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('⚽', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 12),
            Text(emptyMsg,
                style: const TextStyle(color: AppTheme.textSecondary)),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: EarnController.to.fetchGames,
      color: AppTheme.primaryColor,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: games.length,
        itemBuilder: (_, i) => _GameCard(match: games[i], isFinished: isFinished),
      ),
    );
  }
}

class _GameCard extends StatelessWidget {
  final FootballMatchModel match;
  final bool isFinished;

  const _GameCard({required this.match, this.isFinished = false});

  @override
  Widget build(BuildContext context) {
    final timeStr = tehranFromIso(match.matchTime.toUtc().toIso8601String());
    final poolMode = EarnController.to.settings.value?.isPool ?? false;

    return GestureDetector(
      onTap: () {
        if (isFinished) return; // نتایج قابل کلیک نیستند
        _showPredictSheet(context, match);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppTheme.darkCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isFinished
                ? AppTheme.textSecondary.withOpacity(0.2)
                : match.canBet
                    ? AppTheme.primaryColor.withOpacity(0.4)
                    : AppTheme.warningColor.withOpacity(0.3),
          ),
        ),
        child: Column(
          children: [
            // تیم‌ها
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Expanded(
                  child: Text(
                    match.team1,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
                if (isFinished && match.resultTeam1 != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppTheme.darkCard2,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${match.resultTeam1}  –  ${match.resultTeam2}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryColor,
                        letterSpacing: 2,
                      ),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppTheme.darkCard2,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text('VS',
                        style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontWeight: FontWeight.bold)),
                  ),
                Expanded(
                  child: Text(
                    match.team2,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
              ],
            ),

            if (!isFinished && poolMode) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('💰 استخر: ${_money(match.poolAmount)} تومان',
                        style: const TextStyle(
                            color: AppTheme.primaryColor,
                            fontSize: 13,
                            fontWeight: FontWeight.bold)),
                    Text('👥 ${match.participantCount}',
                        style: const TextStyle(
                            color: AppTheme.textSecondary, fontSize: 12)),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            const Divider(color: AppTheme.darkCard2, height: 1),
            const SizedBox(height: 10),

            // اطلاعات پایین کارت
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.schedule_rounded,
                        size: 14, color: AppTheme.textSecondary),
                    const SizedBox(width: 4),
                    Text(timeStr,
                        style: const TextStyle(
                            color: AppTheme.textSecondary, fontSize: 12)),
                  ],
                ),
                if (isFinished)
                  const _StatusBadge(
                      label: '✅ نتیجه اعلام شد',
                      color: AppTheme.successColor)
                else if (match.canBet)
                  _StatusBadge(
                    label:
                        '🎯 شرط ببند (${match.userBetsCount}/${match.maxBets})',
                    color: AppTheme.primaryColor,
                  )
                else if (match.userBetsCount > 0)
                  const _StatusBadge(
                      label: '⏳ در انتظار نتیجه',
                      color: AppTheme.warningColor)
                else
                  const _StatusBadge(
                      label: '🔒 ثبت‌نام بسته',
                      color: AppTheme.errorColor),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  const _StatusBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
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

// ───────────────────────────────────────────────
// Sheet پیش‌بینی
// ───────────────────────────────────────────────
void _showPredictSheet(BuildContext context, FootballMatchModel match) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppTheme.darkCard,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _PredictSheet(match: match),
  );
}

class _PredictSheet extends StatefulWidget {
  final FootballMatchModel match;
  const _PredictSheet({required this.match});

  @override
  State<_PredictSheet> createState() => _PredictSheetState();
}

class _PredictSheetState extends State<_PredictSheet> {
  int _score1 = 0;
  int _score2 = 0;
  final _betCtrl = TextEditingController();
  bool _loading = false;
  final ctrl = EarnController.to;

  String _fmt(int v) =>
      v.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');

  @override
  void dispose() {
    _betCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final s = ctrl.settings.value;
    int betAmount = 0;
    if (s != null && !s.isFixed) {
      betAmount = int.tryParse(_betCtrl.text.replaceAll(',', '')) ?? 0;
      if (betAmount < s.minBetAmount) {
        _snack('حداقل مبلغ ${_fmt(s.minBetAmount)} تومان است', isErr: true);
        return;
      }
    }
    setState(() => _loading = true);
    final res = await ctrl.placePrediction(
      matchId: widget.match.id,
      predictedTeam1: _score1,
      predictedTeam2: _score2,
      betAmount: betAmount,
    );
    setState(() => _loading = false);

    if (res['success'] == true) {
      Navigator.pop(context);
      ctrl.fetchGames();
      _snack(res['message'] ?? 'پیش‌بینی ثبت شد');
    } else {
      final detail = res['message'] ?? 'خطا';
      // اگر موجودی کافی نیست → به کیف پول برو
      if ((res['status'] ?? 0) == 402 || detail.contains('موجودی')) {
        Navigator.pop(context);
        Get.toNamed(AppRoutes.wallet);
        _snack('موجودی کافی نیست. کیف پول را شارژ کنید', isErr: true);
      } else {
        _snack(detail, isErr: true);
      }
    }
  }

  void _snack(String msg, {bool isErr = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isErr ? AppTheme.errorColor : AppTheme.successColor,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ctrl.settings.value;
    final pad = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + pad),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // هندل
          Center(
            child: Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: AppTheme.textSecondary.withOpacity(0.4),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // عنوان بازی
          Text(
            '${widget.match.team1}  ⚽  ${widget.match.team2}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'شرط باقی‌مانده: ${widget.match.maxBets - widget.match.userBetsCount} از ${widget.match.maxBets}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 24),

          // انتخاب نتیجه
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _ScorePicker(
                label: widget.match.team1,
                value: _score1,
                onChanged: (v) => setState(() => _score1 = v),
              ),
              const Text(
                '–',
                style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textSecondary),
              ),
              _ScorePicker(
                label: widget.match.team2,
                value: _score2,
                onChanged: (v) => setState(() => _score2 = v),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // مبلغ شرط
          if (s != null) ...[
            if (s.isFixed) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.darkCard2,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('مبلغ شرط',
                            style: TextStyle(
                                color: AppTheme.textSecondary, fontSize: 12)),
                        Text(
                          '${_fmt(s.fixedBetAmount)} تومان',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: AppTheme.errorColor),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text('در صورت برد',
                            style: TextStyle(
                                color: AppTheme.textSecondary, fontSize: 12)),
                        Text(
                          '${_fmt(s.fixedWinAmount)} تومان',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: AppTheme.successColor),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ] else if (s.isPool) ...[
              // اطلاعات استخر زنده
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(12),
                  border:
                      Border.all(color: AppTheme.primaryColor.withOpacity(0.3)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('💰 استخر فعلی',
                            style: TextStyle(
                                color: AppTheme.textSecondary, fontSize: 12)),
                        Text('${_fmt(widget.match.poolAmount)} تومان',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                                color: AppTheme.primaryColor)),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text('شرکت‌کننده',
                            style: TextStyle(
                                color: AppTheme.textSecondary, fontSize: 12)),
                        Text('👥 ${widget.match.participantCount} نفر',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: AppTheme.textPrimary)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _betCtrl,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: AppTheme.textPrimary),
                decoration: InputDecoration(
                  labelText: 'مبلغ شرط (حداقل ${_fmt(s.minBetAmount)} تومان)',
                  labelStyle: const TextStyle(color: AppTheme.textSecondary),
                  suffixText: 'تومان',
                  filled: true,
                  fillColor: AppTheme.darkCard2,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (v) => setState(() {}),
              ),
              const SizedBox(height: 10),
              // تخمین برد
              Builder(builder: (_) {
                final amount =
                    int.tryParse(_betCtrl.text.replaceAll(',', '')) ?? 0;
                if (amount <= 0) return const SizedBox.shrink();
                final poolAfter = widget.match.poolAmount + amount;
                final dist =
                    (poolAfter * (1 - s.poolCommissionPercent / 100)).toInt();
                Widget row(String label, int val) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(label,
                              style: const TextStyle(
                                  color: AppTheme.textSecondary, fontSize: 12)),
                          Text('~${_fmt(val)} تومان',
                              style: const TextStyle(
                                  color: AppTheme.successColor,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                    );
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.darkCard2,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('📊 اگه ببری چقدر می‌گیری؟ (تخمینی)',
                          style: TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      row('اگه تنها برنده باشی', dist),
                      row('اگه ۵ نفر برنده باشن', dist ~/ 5),
                      row('اگه ۲۰ نفر برنده باشن', dist ~/ 20),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 10),
              // اعتمادسازی
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.successColor.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                  border:
                      Border.all(color: AppTheme.successColor.withOpacity(0.25)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                        'ℹ️ جایزه = کل استخر منهای کارمزد، به‌نسبت مبلغ شرط بین برنده‌ها تقسیم می‌شود.',
                        style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 11,
                            height: 1.5)),
                    SizedBox(height: 4),
                    Text('⚖️ نتیجه از منبع رسمی بین‌المللی ثبت می‌شود، نه دستی.',
                        style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 11,
                            height: 1.5)),
                    SizedBox(height: 4),
                    Text(
                        '⚠️ مبلغ نهایی به اندازه‌ی استخر و تعداد برنده‌ها بستگی دارد.',
                        style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 11,
                            height: 1.5)),
                  ],
                ),
              ),
            ] else ...[
              TextField(
                controller: _betCtrl,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: AppTheme.textPrimary),
                decoration: InputDecoration(
                  labelText: 'مبلغ شرط (حداقل ${_fmt(s.minBetAmount)} تومان)',
                  labelStyle:
                      const TextStyle(color: AppTheme.textSecondary),
                  suffixText: 'تومان',
                  filled: true,
                  fillColor: AppTheme.darkCard2,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (v) {
                  final num = int.tryParse(v.replaceAll(',', ''));
                  if (num != null && s.winMultiplier > 0) setState(() {});
                },
              ),
              const SizedBox(height: 8),
              Builder(builder: (_) {
                final raw = _betCtrl.text.replaceAll(',', '');
                final amount = int.tryParse(raw) ?? 0;
                if (amount <= 0) return const SizedBox.shrink();
                final win = (amount * s.winMultiplier).toInt();
                return Text(
                  'در صورت برد: ${_fmt(win)} تومان (ضریب ${s.winMultiplier}×)',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppTheme.successColor, fontSize: 13),
                );
              }),
            ],
          ],

          // توضیحات ادمین
          if (s != null && s.description.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.warningColor.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: AppTheme.warningColor.withOpacity(0.3)),
              ),
              child: Text(
                s.description,
                style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                    height: 1.5),
              ),
            ),
          ],

          const SizedBox(height: 20),

          // دکمه ثبت
          ElevatedButton(
            onPressed: _loading ? null : _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              minimumSize: const Size(double.infinity, 52),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            child: _loading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                : const Text('🎯 ثبت پیش‌بینی',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}

class _ScorePicker extends StatelessWidget {
  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  const _ScorePicker({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label,
            style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w500)),
        const SizedBox(height: 10),
        Row(
          children: [
            _CircleBtn(
              icon: Icons.remove,
              onTap: () {
                if (value > 0) onChanged(value - 1);
              },
            ),
            Container(
              width: 56,
              alignment: Alignment.center,
              child: Text(
                '$value',
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
            ),
            _CircleBtn(
              icon: Icons.add,
              onTap: () {
                if (value < 9) onChanged(value + 1);
              },
            ),
          ],
        ),
      ],
    );
  }
}

class _CircleBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _CircleBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppTheme.darkCard2,
          shape: BoxShape.circle,
          border: Border.all(color: AppTheme.primaryColor.withOpacity(0.4)),
        ),
        child: Icon(icon, size: 18, color: AppTheme.primaryColor),
      ),
    );
  }
}
