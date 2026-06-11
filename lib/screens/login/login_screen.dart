import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/auth_controller.dart';
import '../../core/theme/app_theme.dart';
import '../support/support_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final AuthController _auth = Get.find<AuthController>();
  final TextEditingController _user = TextEditingController();
  final TextEditingController _pass = TextEditingController();
  bool _showPass = false;

  @override
  void dispose() {
    _user.dispose();
    _pass.dispose();
    super.dispose();
  }

  void _login() {
    _auth.login(_user.text.trim(), _pass.text);
  }

  void _showReferralDialog() {
    final codeCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.darkCard,
        title: const Text('ورود با کد دعوت',
            style: TextStyle(color: Colors.white, fontSize: 16)),
        content: TextField(
          controller: codeCtrl,
          textCapitalization: TextCapitalization.characters,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'کد دعوت دوستت را وارد کن',
            hintStyle: TextStyle(color: AppTheme.textSecondary),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(),
              child: const Text('انصراف', style: TextStyle(color: AppTheme.textSecondary))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor),
            onPressed: () {
              final code = codeCtrl.text.trim();
              if (code.isEmpty) return;
              Get.back();
              _auth.referralLogin(code);
            },
            child: const Text('ورود', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // لوگو
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: const Icon(
                    Icons.vpn_lock_rounded,
                    color: Colors.white,
                    size: 44,
                  ),
                ),
                const SizedBox(height: 20),

                const Text(
                  'NetboxVPN',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'برای استفاده از VPN وارد شوید',
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
                ),
                const SizedBox(height: 36),

                // فیلد نام کاربری
                TextField(
                  controller: _user,
                  style: const TextStyle(color: Colors.white),
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    labelText: 'نام کاربری',
                    hintText: 'username',
                    prefixIcon: const Icon(Icons.person_outline_rounded),
                    filled: true,
                    fillColor: AppTheme.darkCard,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppTheme.primaryColor, width: 2),
                    ),
                    labelStyle: const TextStyle(color: AppTheme.textSecondary),
                    hintStyle: const TextStyle(color: AppTheme.textSecondary),
                  ),
                ),
                const SizedBox(height: 16),

                // فیلد رمز عبور
                StatefulBuilder(
                  builder: (context, setLocalState) => TextField(
                    controller: _pass,
                    obscureText: !_showPass,
                    style: const TextStyle(color: Colors.white),
                    textDirection: TextDirection.ltr,
                    onSubmitted: (_) => _login(),
                    decoration: InputDecoration(
                      labelText: 'رمز عبور',
                      hintText: '••••••••',
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _showPass ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                          color: AppTheme.textSecondary,
                        ),
                        onPressed: () => setLocalState(() => _showPass = !_showPass),
                      ),
                      filled: true,
                      fillColor: AppTheme.darkCard,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppTheme.primaryColor, width: 2),
                      ),
                      labelStyle: const TextStyle(color: AppTheme.textSecondary),
                      hintStyle: const TextStyle(color: AppTheme.textSecondary),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // پیام خطا
                Obx(() {
                  final msg = _auth.errorMessage.value;
                  if (msg.isEmpty) return const SizedBox.shrink();
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: AppTheme.errorColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.errorColor.withOpacity(0.4)),
                    ),
                    child: Text(
                      msg,
                      style: const TextStyle(color: AppTheme.errorColor, fontSize: 13),
                      textAlign: TextAlign.center,
                    ),
                  );
                }),
                const SizedBox(height: 8),

                // دکمه ورود
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: Obx(() => ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _auth.isLoading.value ? null : _login,
                    child: _auth.isLoading.value
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : const Text(
                            'ورود',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                  )),
                ),
                const SizedBox(height: 16),

                // جداکننده
                Row(children: const [
                  Expanded(child: Divider(color: AppTheme.darkCard2)),
                  Padding(padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Text('یا', style: TextStyle(color: AppTheme.textSecondary))),
                  Expanded(child: Divider(color: AppTheme.darkCard2)),
                ]),
                const SizedBox(height: 16),

                // دکمه ورود مهمان
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: Obx(() => OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppTheme.primaryColor),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: _auth.isLoading.value ? null : () => _auth.guestLogin(),
                    icon: const Icon(Icons.person_outline, color: AppTheme.primaryColor),
                    label: const Text('ورود به عنوان مهمان (حجم رایگان)',
                      style: TextStyle(color: AppTheme.primaryColor, fontSize: 14)),
                  )),
                ),
                const SizedBox(height: 10),

                // دکمه ورود با کد رفرال
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: Obx(() => OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppTheme.successColor),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: _auth.isLoading.value ? null : _showReferralDialog,
                    icon: const Icon(Icons.card_giftcard_rounded, color: AppTheme.successColor, size: 18),
                    label: const Text('ورود با کد رفرال (حجم رایگان)',
                      style: TextStyle(color: AppTheme.successColor, fontSize: 13)),
                  )),
                ),
                const SizedBox(height: 14),

                TextButton(
                  onPressed: () => Get.to(() => const SupportScreen()),
                  child: const Text(
                    'نیاز به کمک؟ تماس با پشتیبانی',
                    style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
