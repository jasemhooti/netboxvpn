import 'package:get/get.dart';
import '../models/match_model.dart';
import '../services/api_service.dart';

class EarnController extends GetxController {
  static EarnController get to => Get.find();

  final _api = ApiService();

  final isEnabled = false.obs;
  final settings = Rxn<EarnSettingsModel>();
  final isLoadingSettings = false.obs;

  // بازی‌ها
  final todayGames = <FootballMatchModel>[].obs;
  final futureGames = <FootballMatchModel>[].obs;
  final finishedGames = <FootballMatchModel>[].obs;
  final isLoadingGames = false.obs;

  // پیش‌بینی‌های من
  final myPredictions = <MyPredictionModel>[].obs;
  final isLoadingPredictions = false.obs;

  // لیدربورد
  final leaderboard = <LeaderboardEntry>[].obs;
  final isLoadingLeaderboard = false.obs;

  @override
  void onInit() {
    super.onInit();
    fetchSettings();
  }

  Future<void> fetchSettings() async {
    isLoadingSettings.value = true;
    try {
      final data = await _api.getEarnSettings();
      final s = EarnSettingsModel.fromJson(data);
      settings.value = s;
      isEnabled.value = s.enabled;
    } catch (_) {
      isEnabled.value = false;
    } finally {
      isLoadingSettings.value = false;
    }
  }

  Future<void> fetchGames() async {
    isLoadingGames.value = true;
    try {
      final data = await _api.getEarnGames();
      todayGames.value = (data['today'] as List? ?? [])
          .map((e) => FootballMatchModel.fromJson(e as Map<String, dynamic>))
          .toList();
      futureGames.value = (data['future'] as List? ?? [])
          .map((e) => FootballMatchModel.fromJson(e as Map<String, dynamic>))
          .toList();
      finishedGames.value = (data['finished'] as List? ?? [])
          .map((e) => FootballMatchModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {}
    isLoadingGames.value = false;
  }

  Future<void> fetchMyPredictions() async {
    isLoadingPredictions.value = true;
    try {
      final data = await _api.getMyPredictions();
      myPredictions.value = (data['predictions'] as List? ?? [])
          .map((e) => MyPredictionModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {}
    isLoadingPredictions.value = false;
  }

  Future<void> fetchLeaderboard() async {
    isLoadingLeaderboard.value = true;
    try {
      final data = await _api.getLeaderboard();
      leaderboard.value = (data['leaderboard'] as List? ?? [])
          .map((e) => LeaderboardEntry.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {}
    isLoadingLeaderboard.value = false;
  }

  Future<Map<String, dynamic>> placePrediction({
    required int matchId,
    required int predictedTeam1,
    required int predictedTeam2,
    int betAmount = 0,
  }) async {
    return await _api.placePrediction(
      matchId: matchId,
      predictedTeam1: predictedTeam1,
      predictedTeam2: predictedTeam2,
      betAmount: betAmount,
    );
  }
}
