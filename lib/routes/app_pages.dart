import 'package:get/get.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/login/login_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/servers/servers_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/news/news_screen.dart';
import '../screens/profile/plans_screen.dart';
import '../screens/profile/purchase_screen.dart';
import '../screens/tickets/tickets_screen.dart';
import '../screens/usage/usage_screen.dart';
import '../screens/profile/my_devices_screen.dart';
import '../screens/update/update_screen.dart';
import '../screens/wallet/wallet_screen.dart';
import '../screens/earn/earn_screen.dart';
import '../screens/earn/games_screen.dart';
import '../screens/earn/my_predictions_screen.dart';
import '../screens/earn/leaderboard_screen.dart';
import '../screens/earn/user_predictions_screen.dart';
import '../screens/admin/admin_screen.dart';
import '../screens/admin/admin_users_screen.dart';
import '../screens/admin/admin_broadcast_screen.dart';
import '../screens/admin/admin_settings_screen.dart';
import 'app_routes.dart';

class AppPages {
  static final pages = [
    GetPage(name: AppRoutes.splash, page: () => const SplashScreen()),
    GetPage(name: AppRoutes.login, page: () => const LoginScreen()),
    GetPage(name: AppRoutes.home, page: () => const HomeScreen()),
    GetPage(name: AppRoutes.servers, page: () => const ServersScreen()),
    GetPage(name: AppRoutes.profile, page: () => const ProfileScreen()),
    GetPage(name: AppRoutes.news, page: () => const NewsScreen()),
    GetPage(name: AppRoutes.plans, page: () => const PlansScreen()),
    GetPage(name: AppRoutes.purchase, page: () => const PurchaseScreen()),
    GetPage(name: AppRoutes.tickets, page: () => const TicketsScreen()),
    GetPage(name: AppRoutes.usage, page: () => const UsageScreen()),
    GetPage(name: AppRoutes.devices, page: () => const MyDevicesScreen()),
    GetPage(name: AppRoutes.update, page: () => const UpdateScreen()),
    GetPage(name: AppRoutes.wallet, page: () => const WalletScreen()),
    GetPage(name: AppRoutes.earn, page: () => const EarnScreen()),
    GetPage(name: AppRoutes.earnGames, page: () => const GamesScreen()),
    GetPage(name: AppRoutes.earnMyPredictions, page: () => const MyPredictionsScreen()),
    GetPage(name: AppRoutes.earnLeaderboard, page: () => const LeaderboardScreen()),
    GetPage(name: AppRoutes.earnUserPredictions, page: () => const UserPredictionsScreen()),
    // ادمین
    GetPage(name: AppRoutes.admin, page: () => const AdminScreen()),
    GetPage(name: AppRoutes.adminUsers, page: () => const AdminUsersScreen()),
    GetPage(name: AppRoutes.adminBroadcast, page: () => const AdminBroadcastScreen()),
    GetPage(name: AppRoutes.adminExpired, page: () => const AdminUsersScreen(showExpired: true)),
    GetPage(name: AppRoutes.adminSettings, page: () => const AdminSettingsScreen()),
  ];
}
