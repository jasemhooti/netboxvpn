class AppConstants {
  static const String appName = 'NetboxVPN';
  static const String baseUrl = 'https://apli.jasemhooti1.ir/api';
  static const String appVersion = '1.0.0';

  // SharedPreferences Keys
  static const String keyToken = 'user_token';
  static const String keyUsername = 'username';
  static const String keyUserData = 'user_data';
  static const String keyIsLoggedIn = 'is_logged_in';
  static const String keySelectedServer = 'selected_server';
  static const String keyThemeMode = 'theme_mode';

  // API Endpoints
  static const String loginEndpoint = '/auth/login';
  static const String userInfoEndpoint = '/user/info';
  static const String serversEndpoint = '/servers';
  static const String newsEndpoint = '/news';
  static const String plansEndpoint = '/plans';
  static const String purchaseEndpoint = '/purchase';
  static const String deviceRegisterEndpoint = '/device/register';

  // اشتراک اضطراری
  static const String emergencyPlanEndpoint = '/plans/emergency';
  static const String emergencyPurchaseEndpoint = '/plans/emergency/purchase';

  // ادمین
  static const String adminUsersEndpoint = '/admin/users';
  static const String adminStatsEndpoint = '/admin/stats';
  static const String adminBroadcastEndpoint = '/admin/broadcast';
  static const String adminMessageEndpoint = '/admin/message';
  static const String adminSettingsEndpoint = '/admin/settings';
}
