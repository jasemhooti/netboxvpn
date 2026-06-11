import 'dart:convert';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/app_constants.dart';
import '../models/user_model.dart';
import '../models/server_model.dart';

class StorageService {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  // با retry — اگر channel آماده نبود چند بار تلاش کن
  Future<SharedPreferences> get _prefs async {
    for (int i = 0; i < 4; i++) {
      try {
        return await SharedPreferences.getInstance();
      } catch (e) {
        if (i == 3) rethrow;
        await Future.delayed(const Duration(milliseconds: 300));
      }
    }
    return await SharedPreferences.getInstance();
  }

  // Token
  Future<void> saveToken(String token) async {
    final p = await _prefs;
    await p.setString(AppConstants.keyToken, token);
  }

  Future<String?> getToken() async {
    final p = await _prefs;
    return p.getString(AppConstants.keyToken);
  }

  // User Data
  Future<void> saveUser(UserModel user) async {
    final p = await _prefs;
    await p.setString(AppConstants.keyUserData, jsonEncode(user.toJson()));
    await p.setString(AppConstants.keyUsername, user.username);
    await p.setBool(AppConstants.keyIsLoggedIn, true);
  }

  Future<UserModel?> getUser() async {
    final p = await _prefs;
    final data = p.getString(AppConstants.keyUserData);
    if (data == null) return null;
    try {
      return UserModel.fromJson(jsonDecode(data));
    } catch (e) {
      return null;
    }
  }

  Future<bool> isLoggedIn() async {
    final p = await _prefs;
    return p.getBool(AppConstants.keyIsLoggedIn) ?? false;
  }

  Future<void> logout() async {
    final p = await _prefs;
    await p.remove(AppConstants.keyToken);
    await p.remove(AppConstants.keyUserData);
    await p.remove(AppConstants.keyUsername);
    await p.setBool(AppConstants.keyIsLoggedIn, false);
  }

  // Device UUID — یکتا و ثابت برای هر نصب (مستقل از androidInfo.id)
  Future<String> getOrCreateDeviceId() async {
    final p = await _prefs;
    final existing = p.getString('device_uuid');
    if (existing != null && existing.isNotEmpty) return existing;
    final uuid = _generateUUID();
    await p.setString('device_uuid', uuid);
    return uuid;
  }

  String _generateUUID() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int b) => b.toRadixString(16).padLeft(2, '0');
    return '${hex(bytes[0])}${hex(bytes[1])}${hex(bytes[2])}${hex(bytes[3])}'
        '-${hex(bytes[4])}${hex(bytes[5])}'
        '-${hex(bytes[6])}${hex(bytes[7])}'
        '-${hex(bytes[8])}${hex(bytes[9])}'
        '-${hex(bytes[10])}${hex(bytes[11])}${hex(bytes[12])}${hex(bytes[13])}${hex(bytes[14])}${hex(bytes[15])}';
  }

  // Selected Server
  Future<void> saveSelectedServer(ServerModel server) async {
    final p = await _prefs;
    await p.setString(AppConstants.keySelectedServer, jsonEncode(server.toJson()));
  }

  Future<ServerModel?> getSelectedServer() async {
    final p = await _prefs;
    final data = p.getString(AppConstants.keySelectedServer);
    if (data == null) return null;
    try {
      return ServerModel.fromJson(jsonDecode(data));
    } catch (e) {
      return null;
    }
  }
}
