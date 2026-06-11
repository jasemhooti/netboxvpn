class FootballMatchModel {
  final int id;
  final String team1;
  final String team2;
  final DateTime matchTime;
  final DateTime deadline;
  final String status; // open | result_announced
  final int? resultTeam1;
  final int? resultTeam2;
  final bool canBet;
  final int userBetsCount;
  final int maxBets;
  final int poolAmount;
  final int participantCount;

  FootballMatchModel({
    required this.id,
    required this.team1,
    required this.team2,
    required this.matchTime,
    required this.deadline,
    required this.status,
    this.resultTeam1,
    this.resultTeam2,
    required this.canBet,
    required this.userBetsCount,
    required this.maxBets,
    this.poolAmount = 0,
    this.participantCount = 0,
  });

  bool get isFinished => status == 'result_announced';
  bool get isOpen => status == 'open';

  factory FootballMatchModel.fromJson(Map<String, dynamic> j) {
    DateTime _parse(String? s) {
      if (s == null) return DateTime.now();
      final str = (s.endsWith('Z') || s.contains('+')) ? s : '${s}Z';
      return DateTime.tryParse(str) ?? DateTime.now();
    }

    return FootballMatchModel(
      id: j['id'] ?? 0,
      team1: j['team1'] ?? '',
      team2: j['team2'] ?? '',
      matchTime: _parse(j['match_time'] as String?),
      deadline: _parse(j['deadline'] as String?),
      status: j['status'] ?? 'open',
      resultTeam1: j['result_team1'] as int?,
      resultTeam2: j['result_team2'] as int?,
      canBet: j['can_bet'] == true,
      userBetsCount: (j['user_bets_count'] as num?)?.toInt() ?? 0,
      maxBets: (j['max_bets'] as num?)?.toInt() ?? 3,
      poolAmount: (j['pool_amount'] as num?)?.toInt() ?? 0,
      participantCount: (j['participant_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class EarnSettingsModel {
  final bool enabled;
  final String betMode; // fixed | free
  final int fixedBetAmount;
  final int fixedWinAmount;
  final double winMultiplier;
  final int minBetAmount;
  final int maxBetsPerGame;
  final double poolCommissionPercent;
  final int poolBaseAmount;
  final String description;

  EarnSettingsModel({
    required this.enabled,
    required this.betMode,
    required this.fixedBetAmount,
    required this.fixedWinAmount,
    required this.winMultiplier,
    required this.minBetAmount,
    required this.maxBetsPerGame,
    required this.poolCommissionPercent,
    required this.poolBaseAmount,
    required this.description,
  });

  bool get isFixed => betMode == 'fixed';
  bool get isPool => betMode == 'pool';

  factory EarnSettingsModel.fromJson(Map<String, dynamic> j) => EarnSettingsModel(
        enabled: j['enabled'] == true,
        betMode: j['bet_mode'] ?? 'fixed',
        fixedBetAmount: (j['fixed_bet_amount'] as num?)?.toInt() ?? 20000,
        fixedWinAmount: (j['fixed_win_amount'] as num?)?.toInt() ?? 100000,
        winMultiplier: (j['win_multiplier'] as num?)?.toDouble() ?? 3.0,
        minBetAmount: (j['min_bet_amount'] as num?)?.toInt() ?? 10000,
        maxBetsPerGame: (j['max_bets_per_game'] as num?)?.toInt() ?? 3,
        poolCommissionPercent: (j['pool_commission_percent'] as num?)?.toDouble() ?? 10.0,
        poolBaseAmount: (j['pool_base_amount'] as num?)?.toInt() ?? 0,
        description: j['description'] ?? '',
      );

  static EarnSettingsModel get defaultSettings => EarnSettingsModel(
        enabled: false,
        betMode: 'fixed',
        fixedBetAmount: 20000,
        fixedWinAmount: 100000,
        winMultiplier: 3.0,
        minBetAmount: 10000,
        maxBetsPerGame: 3,
        poolCommissionPercent: 10.0,
        poolBaseAmount: 0,
        description: '',
      );
}

class MyPredictionModel {
  final int id;
  final int matchId;
  final String team1;
  final String team2;
  final DateTime matchTime;
  final String matchStatus;
  final int? resultTeam1;
  final int? resultTeam2;
  final int predictedTeam1;
  final int predictedTeam2;
  final int betAmount;
  final int winAmount;
  final bool? isCorrect;
  final DateTime createdAt;

  MyPredictionModel({
    required this.id,
    required this.matchId,
    required this.team1,
    required this.team2,
    required this.matchTime,
    required this.matchStatus,
    this.resultTeam1,
    this.resultTeam2,
    required this.predictedTeam1,
    required this.predictedTeam2,
    required this.betAmount,
    required this.winAmount,
    this.isCorrect,
    required this.createdAt,
  });

  factory MyPredictionModel.fromJson(Map<String, dynamic> j) {
    DateTime _parse(String? s) {
      if (s == null) return DateTime.now();
      final str = (s.endsWith('Z') || s.contains('+')) ? s : '${s}Z';
      return DateTime.tryParse(str) ?? DateTime.now();
    }

    return MyPredictionModel(
      id: j['id'] ?? 0,
      matchId: j['match_id'] ?? 0,
      team1: j['team1'] ?? '',
      team2: j['team2'] ?? '',
      matchTime: _parse(j['match_time'] as String?),
      matchStatus: j['match_status'] ?? 'open',
      resultTeam1: j['result_team1'] as int?,
      resultTeam2: j['result_team2'] as int?,
      predictedTeam1: (j['predicted_team1'] as num?)?.toInt() ?? 0,
      predictedTeam2: (j['predicted_team2'] as num?)?.toInt() ?? 0,
      betAmount: (j['bet_amount'] as num?)?.toInt() ?? 0,
      winAmount: (j['win_amount'] as num?)?.toInt() ?? 0,
      isCorrect: j['is_correct'] as bool?,
      createdAt: _parse(j['created_at'] as String?),
    );
  }
}

class LeaderboardEntry {
  final int userId;
  final String username;
  final int correctCount;
  final int totalCount;

  LeaderboardEntry({
    required this.userId,
    required this.username,
    required this.correctCount,
    required this.totalCount,
  });

  factory LeaderboardEntry.fromJson(Map<String, dynamic> j) => LeaderboardEntry(
        userId: j['user_id'] ?? 0,
        username: j['username'] ?? '',
        correctCount: (j['correct_count'] as num?)?.toInt() ?? 0,
        totalCount: (j['total_count'] as num?)?.toInt() ?? 0,
      );
}
