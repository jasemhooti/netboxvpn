import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/app_constants.dart';
import '../models/user_model.dart';
import '../models/server_model.dart';
import '../models/news_model.dart';
import '../models/plan_model.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  final String _baseUrl = AppConstants.baseUrl;

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(AppConstants.keyToken);
  }

  Map<String, String> get _baseHeaders => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  Future<Map<String, String>> _authHeaders() async {
    final token = await _getToken();
    return {
      ..._baseHeaders,
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // ورود
  Future<Map<String, dynamic>> login(String username, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl${AppConstants.loginEndpoint}'),
        headers: _baseHeaders,
        body: jsonEncode({
          'username': username,
          'password': password,
        }),
      ).timeout(const Duration(seconds: 30));

      final data = jsonDecode(utf8.decode(response.bodyBytes));

      if (response.statusCode == 200) {
        return {'success': true, 'data': data};
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? data['message'] ?? 'نام کاربری یا رمز اشتباه است'
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'خطا: ${e.toString()}'};
    }
  }

  // اطلاعات کاربر
  Future<UserModel?> getUserInfo() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl${AppConstants.userInfoEndpoint}'),
        headers: await _authHeaders(),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return UserModel.fromJson(jsonDecode(response.body));
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // لیست سرورها
  Future<List<ServerModel>> getServers() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl${AppConstants.serversEndpoint}'),
        headers: await _authHeaders(),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        return data.map((e) => ServerModel.fromJson(e)).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // اخبار
  Future<List<NewsModel>> getNews() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl${AppConstants.newsEndpoint}'),
        headers: await _authHeaders(),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        return data.map((e) => NewsModel.fromJson(e)).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // پلن‌ها
  Future<List<PlanModel>> getPlans() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl${AppConstants.plansEndpoint}'),
        headers: await _authHeaders(),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        return data.map((e) => PlanModel.fromJson(e)).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // ثبت دستگاه
  Future<Map<String, dynamic>> registerDevice(
      String deviceId, String deviceName) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl${AppConstants.deviceRegisterEndpoint}'),
        headers: await _authHeaders(),
        body: jsonEncode({
          'device_id': deviceId,
          'device_name': deviceName,
        }),
      ).timeout(const Duration(seconds: 10));

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'data': data};
      }
      return {'success': false, 'message': data['message'] ?? 'خطا'};
    } catch (e) {
      return {'success': false, 'message': 'خطا در اتصال'};
    }
  }

  // گزارش مصرف ترافیک به سرور (با شناسه دستگاه و سرور)
  Future<Map<String, dynamic>?> reportUsage(int bytes, {String deviceId = '', int serverId = 0}) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/user/usage'),
        headers: await _authHeaders(),
        body: jsonEncode({'bytes': bytes, 'device_id': deviceId, 'server_id': serverId}),
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // درخواست خرید (با عکس رسید - multipart)
  Future<Map<String, dynamic>> requestPurchase(
      int planId, String cardNumber, String transferId, String? receiptPath) async {
    try {
      final token = await _getToken();
      final req = http.MultipartRequest(
        'POST', Uri.parse('$_baseUrl${AppConstants.purchaseEndpoint}'));
      if (token != null) req.headers['Authorization'] = 'Bearer $token';
      req.fields['plan_id'] = planId.toString();
      req.fields['card_number'] = cardNumber;
      req.fields['transfer_id'] = transferId;
      if (receiptPath != null && receiptPath.isNotEmpty) {
        req.files.add(await http.MultipartFile.fromPath('receipt', receiptPath));
      }
      final streamed = await req.send().timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamed);
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (response.statusCode == 200 || response.statusCode == 201) {
        return {'success': true, 'message': data['message']};
      }
      return {'success': false, 'message': data['detail'] ?? data['message'] ?? 'خطا'};
    } catch (e) {
      return {'success': false, 'message': 'خطا در اتصال به سرور'};
    }
  }

  // ورود مهمان
  Future<Map<String, dynamic>> guestLogin(String deviceId, String deviceName) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/auth/guest'),
        headers: _baseHeaders,
        body: jsonEncode({'device_id': deviceId, 'device_name': deviceName}),
      ).timeout(const Duration(seconds: 20));
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (response.statusCode == 200) {
        return {'success': true, 'data': data};
      }
      return {'success': false, 'message': data['detail'] ?? 'خطا در ورود مهمان'};
    } catch (e) {
      return {'success': false, 'message': 'خطا در اتصال به سرور'};
    }
  }

  // ورود با کد رفرال (مهمان + جایزه به دعوت‌کننده)
  Future<Map<String, dynamic>> guestLoginWithReferral(
      String deviceId, String deviceName, String code) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/auth/guest-referral'),
        headers: _baseHeaders,
        body: jsonEncode(
            {'device_id': deviceId, 'device_name': deviceName, 'code': code}),
      ).timeout(const Duration(seconds: 20));
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (response.statusCode == 200) {
        return {'success': true, 'data': data};
      }
      return {'success': false, 'message': data['detail'] ?? 'کد دعوت نامعتبر است'};
    } catch (e) {
      return {'success': false, 'message': 'خطا در اتصال به سرور'};
    }
  }

  // اطلاعات رفرال کاربر (کد دعوت + تعداد)
  Future<Map<String, dynamic>> getReferralInfo() async {
    try {
      final r = await http.get(Uri.parse('$_baseUrl/referral/info'),
          headers: await _authHeaders()).timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) return jsonDecode(utf8.decode(r.bodyBytes));
      return {};
    } catch (_) {
      return {};
    }
  }

  // ---------- تیکت‌ها ----------
  Future<List<dynamic>> getTickets() async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/tickets'),
          headers: await _authHeaders()).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) return jsonDecode(utf8.decode(response.bodyBytes));
      return [];
    } catch (e) { return []; }
  }

  Future<Map<String, dynamic>?> getTicketMessages(int ticketId) async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/tickets/$ticketId'),
          headers: await _authHeaders()).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) return jsonDecode(utf8.decode(response.bodyBytes));
      return null;
    } catch (e) { return null; }
  }

  Future<bool> createTicket(String subject, String body) async {
    try {
      final response = await http.post(Uri.parse('$_baseUrl/tickets'),
          headers: await _authHeaders(),
          body: jsonEncode({'subject': subject, 'body': body}))
          .timeout(const Duration(seconds: 15));
      return response.statusCode == 200;
    } catch (e) { return false; }
  }

  Future<bool> replyTicket(int ticketId, String body) async {
    try {
      final response = await http.post(Uri.parse('$_baseUrl/tickets/reply'),
          headers: await _authHeaders(),
          body: jsonEncode({'ticket_id': ticketId, 'body': body}))
          .timeout(const Duration(seconds: 15));
      return response.statusCode == 200;
    } catch (e) { return false; }
  }

  Future<bool> closeTicket(int ticketId) async {
    try {
      final r = await http.post(Uri.parse('$_baseUrl/tickets/close'),
          headers: await _authHeaders(), body: jsonEncode({'ticket_id': ticketId}))
          .timeout(const Duration(seconds: 10));
      return r.statusCode == 200;
    } catch (e) { return false; }
  }

  Future<bool> deleteTicket(int ticketId) async {
    try {
      final r = await http.post(Uri.parse('$_baseUrl/tickets/delete'),
          headers: await _authHeaders(), body: jsonEncode({'ticket_id': ticketId}))
          .timeout(const Duration(seconds: 10));
      return r.statusCode == 200;
    } catch (e) { return false; }
  }

  // اعلان‌ها
  Future<List<dynamic>> getNotifications() async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/notifications'),
          headers: await _authHeaders()).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) return jsonDecode(utf8.decode(response.bodyBytes));
      return [];
    } catch (e) { return []; }
  }

  // تنظیمات عمومی (کارت ادمین و...)
  Future<Map<String, dynamic>> getSettings() async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/settings'),
          headers: _baseHeaders).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) return jsonDecode(utf8.decode(response.bodyBytes));
      return {};
    } catch (e) { return {}; }
  }

  // تاریخچه مصرف روزانه
  Future<List<dynamic>> getUsageHistory({int days = 3}) async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/user/usage-history?days=$days'),
          headers: await _authHeaders()).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes))['days'] ?? [];
      }
      return [];
    } catch (e) { return []; }
  }

  // مصرف ۲۴ ساعته یک روز
  Future<List<int>> getUsageDay(String date) async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/user/usage-day?date=$date'),
          headers: await _authHeaders()).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final hours = jsonDecode(utf8.decode(response.bodyBytes))['hours'] as List;
        return hours.map((e) => (e as num).toInt()).toList();
      }
      return List.filled(24, 0);
    } catch (e) { return List.filled(24, 0); }
  }

  // دستگاه‌های کاربر با حجم
  Future<List<dynamic>> getMyDevices() async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/user/devices'),
          headers: await _authHeaders()).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) return jsonDecode(utf8.decode(response.bodyBytes));
      return [];
    } catch (e) { return []; }
  }

  // اطلاعات بروزرسانی اپ
  Future<Map<String, dynamic>?> getUpdateInfo() async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/update'),
          headers: _baseHeaders).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) return jsonDecode(utf8.decode(response.bodyBytes));
      return null;
    } catch (e) { return null; }
  }

  // ثبت FCM token
  Future<void> registerFcmToken(String token) async {
    try {
      await http.post(Uri.parse('$_baseUrl/fcm-token'),
          headers: await _authHeaders(),
          body: jsonEncode({'token': token}))
          .timeout(const Duration(seconds: 10));
    } catch (_) {}
  }

  // ==================== کسب درآمد / پیش‌بینی ====================

  Future<Map<String, dynamic>> getEarnSettings() async {
    try {
      final r = await http.get(Uri.parse('$_baseUrl/earn/settings'),
          headers: _baseHeaders).timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) return jsonDecode(utf8.decode(r.bodyBytes));
      return {};
    } catch (_) { return {}; }
  }

  Future<Map<String, dynamic>> getEarnGames() async {
    try {
      final r = await http.get(Uri.parse('$_baseUrl/earn/games'),
          headers: await _authHeaders()).timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) return jsonDecode(utf8.decode(r.bodyBytes));
      return {'today': [], 'future': [], 'finished': []};
    } catch (_) { return {'today': [], 'future': [], 'finished': []}; }
  }

  Future<Map<String, dynamic>> placePrediction({
    required int matchId,
    required int predictedTeam1,
    required int predictedTeam2,
    int betAmount = 0,
  }) async {
    try {
      final token = await _getToken();
      final req = http.MultipartRequest(
          'POST', Uri.parse('$_baseUrl/earn/games/$matchId/predict'));
      if (token != null) req.headers['Authorization'] = 'Bearer $token';
      req.fields['predicted_team1'] = predictedTeam1.toString();
      req.fields['predicted_team2'] = predictedTeam2.toString();
      req.fields['bet_amount'] = betAmount.toString();
      final streamed = await req.send().timeout(const Duration(seconds: 20));
      final response = await http.Response.fromStream(streamed);
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (response.statusCode == 200 || response.statusCode == 201) {
        return {'success': true, ...data};
      }
      return {
        'success': false,
        'message': data['detail'] ?? 'خطا',
        'status': response.statusCode,
      };
    } catch (_) { return {'success': false, 'message': 'خطا در اتصال'}; }
  }

  Future<Map<String, dynamic>> getMyPredictions() async {
    try {
      final r = await http.get(Uri.parse('$_baseUrl/earn/my-predictions'),
          headers: await _authHeaders()).timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) return jsonDecode(utf8.decode(r.bodyBytes));
      return {'predictions': []};
    } catch (_) { return {'predictions': []}; }
  }

  Future<Map<String, dynamic>> getLeaderboard() async {
    try {
      final r = await http.get(Uri.parse('$_baseUrl/earn/leaderboard'),
          headers: _baseHeaders).timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) return jsonDecode(utf8.decode(r.bodyBytes));
      return {'leaderboard': []};
    } catch (_) { return {'leaderboard': []}; }
  }

  Future<Map<String, dynamic>> getUserPredictions(int userId) async {
    try {
      final r = await http.get(
          Uri.parse('$_baseUrl/earn/users/$userId/predictions'),
          headers: await _authHeaders()).timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) return jsonDecode(utf8.decode(r.bodyBytes));
      return {'predictions': [], 'username': ''};
    } catch (_) { return {'predictions': [], 'username': ''}; }
  }

  // ==================== کیف پول ====================

  /// موجودی کیف پول + تاریخچه تراکنش‌ها
  Future<Map<String, dynamic>> getWallet() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/wallet'),
        headers: await _authHeaders(),
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      }
      return {'balance': 0, 'logs': [], 'charges': []};
    } catch (e) {
      return {'balance': 0, 'logs': [], 'charges': []};
    }
  }

  /// ثبت درخواست شارژ کیف پول (نیاز به تایید ادمین)
  Future<Map<String, dynamic>> requestWalletCharge(
      int amount, String note, String? receiptPath,
      {String cardNumber = '', String transferId = ''}) async {
    try {
      final token = await _getToken();
      final req = http.MultipartRequest(
          'POST', Uri.parse('$_baseUrl/wallet/charge'));
      if (token != null) req.headers['Authorization'] = 'Bearer $token';
      req.fields['amount']      = amount.toString();
      req.fields['note']        = note;
      req.fields['card_number'] = cardNumber;
      req.fields['transfer_id'] = transferId;
      if (receiptPath != null && receiptPath.isNotEmpty) {
        req.files.add(await http.MultipartFile.fromPath('receipt', receiptPath));
      }
      final streamed = await req.send().timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamed);
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (response.statusCode == 200 || response.statusCode == 201) {
        return {'success': true, 'message': data['message']};
      }
      return {'success': false, 'message': data['detail'] ?? 'خطا'};
    } catch (e) {
      return {'success': false, 'message': 'خطا در اتصال به سرور'};
    }
  }

  // ==================== اشتراک اضطراری ====================

  Future<Map<String, dynamic>> getEmergencyPlan() async {
    try {
      final r = await http.get(
        Uri.parse('$_baseUrl${AppConstants.emergencyPlanEndpoint}'),
        headers: await _authHeaders(),
      ).timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) return jsonDecode(utf8.decode(r.bodyBytes));
      return {};
    } catch (_) { return {}; }
  }

  Future<Map<String, dynamic>> purchaseEmergencyPlan() async {
    try {
      final r = await http.post(
        Uri.parse('$_baseUrl${AppConstants.emergencyPurchaseEndpoint}'),
        headers: await _authHeaders(),
      ).timeout(const Duration(seconds: 20));
      final data = jsonDecode(utf8.decode(r.bodyBytes));
      if (r.statusCode == 200) {
        return {'success': true, 'message': data['message'], 'user': data['user']};
      }
      return {'success': false, 'message': data['detail'] ?? data['message'] ?? 'خطا'};
    } catch (_) { return {'success': false, 'message': 'خطا در اتصال'}; }
  }

  // ==================== ادمین ====================

  Future<Map<String, dynamic>> adminGetUsers({int page = 1, bool expired = false}) async {
    try {
      final url = '$_baseUrl${AppConstants.adminUsersEndpoint}?page=$page&expired=${expired ? 1 : 0}';
      final r = await http.get(Uri.parse(url), headers: await _authHeaders())
          .timeout(const Duration(seconds: 15));
      if (r.statusCode == 200) return jsonDecode(utf8.decode(r.bodyBytes));
      return {'users': [], 'total': 0, 'pages': 1};
    } catch (_) { return {'users': [], 'total': 0, 'pages': 1}; }
  }

  Future<Map<String, dynamic>> adminGetStats() async {
    try {
      final r = await http.get(
        Uri.parse('$_baseUrl${AppConstants.adminStatsEndpoint}'),
        headers: await _authHeaders(),
      ).timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) return jsonDecode(utf8.decode(r.bodyBytes));
      return {};
    } catch (_) { return {}; }
  }

  Future<Map<String, dynamic>> adminBroadcast(String title, String body) async {
    try {
      final r = await http.post(
        Uri.parse('$_baseUrl${AppConstants.adminBroadcastEndpoint}'),
        headers: await _authHeaders(),
        body: jsonEncode({'title': title, 'body': body}),
      ).timeout(const Duration(seconds: 20));
      final data = jsonDecode(utf8.decode(r.bodyBytes));
      if (r.statusCode == 200) return {'success': true, 'message': data['message']};
      return {'success': false, 'message': data['detail'] ?? 'خطا'};
    } catch (_) { return {'success': false, 'message': 'خطا در اتصال'}; }
  }

  Future<Map<String, dynamic>> adminSendMessage(int userId, String title, String body) async {
    try {
      final r = await http.post(
        Uri.parse('$_baseUrl${AppConstants.adminMessageEndpoint}'),
        headers: await _authHeaders(),
        body: jsonEncode({'user_id': userId, 'title': title, 'body': body}),
      ).timeout(const Duration(seconds: 20));
      final data = jsonDecode(utf8.decode(r.bodyBytes));
      if (r.statusCode == 200) return {'success': true, 'message': data['message']};
      return {'success': false, 'message': data['detail'] ?? 'خطا'};
    } catch (_) { return {'success': false, 'message': 'خطا در اتصال'}; }
  }

  Future<Map<String, dynamic>> adminGetSettings() async {
    try {
      final r = await http.get(
        Uri.parse('$_baseUrl${AppConstants.adminSettingsEndpoint}'),
        headers: await _authHeaders(),
      ).timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) return jsonDecode(utf8.decode(r.bodyBytes));
      return {};
    } catch (_) { return {}; }
  }

  Future<Map<String, dynamic>> adminSaveSettings(Map<String, dynamic> settings) async {
    try {
      final r = await http.post(
        Uri.parse('$_baseUrl${AppConstants.adminSettingsEndpoint}'),
        headers: await _authHeaders(),
        body: jsonEncode(settings),
      ).timeout(const Duration(seconds: 15));
      final data = jsonDecode(utf8.decode(r.bodyBytes));
      if (r.statusCode == 200) return {'success': true, 'message': data['message']};
      return {'success': false, 'message': data['detail'] ?? 'خطا'};
    } catch (_) { return {'success': false, 'message': 'خطا در اتصال'}; }
  }

  /// خرید پلن مستقیم از کیف پول (فعال‌سازی فوری)
  Future<Map<String, dynamic>> purchaseWithWallet(int planId) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/wallet/purchase/$planId'),
        headers: await _authHeaders(),
      ).timeout(const Duration(seconds: 15));
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': data['message'],
          'user': data['user'],
        };
      }
      return {'success': false, 'message': data['detail'] ?? 'خطا'};
    } catch (e) {
      return {'success': false, 'message': 'خطا در اتصال به سرور'};
    }
  }
}
