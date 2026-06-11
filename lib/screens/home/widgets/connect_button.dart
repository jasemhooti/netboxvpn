import 'package:flutter/material.dart';
import '../../../controllers/vpn_controller.dart';
import '../../../core/theme/app_theme.dart';

class ConnectButton extends StatefulWidget {
  final VpnStatus status;
  final String connectionTime;
  final VoidCallback onTap;

  const ConnectButton({
    super.key,
    required this.status,
    required this.connectionTime,
    required this.onTap,
  });

  @override
  State<ConnectButton> createState() => _ConnectButtonState();
}

class _ConnectButtonState extends State<ConnectButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Color get _buttonColor {
    switch (widget.status) {
      case VpnStatus.connected:
        return AppTheme.successColor;
      case VpnStatus.connecting:
      case VpnStatus.disconnecting:
        return AppTheme.warningColor;
      case VpnStatus.disconnected:
        return AppTheme.primaryColor;
    }
  }

  String get _statusText {
    switch (widget.status) {
      case VpnStatus.connected:
        return 'متصل';
      case VpnStatus.connecting:
        return 'در حال اتصال...';
      case VpnStatus.disconnecting:
        return 'در حال قطع...';
      case VpnStatus.disconnected:
        return 'متصل نیست';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // وضعیت
        Text(
          _statusText,
          style: TextStyle(
            color: _buttonColor,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),

        // تایمر
        if (widget.status == VpnStatus.connected)
          Text(
            widget.connectionTime,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 13,
              fontFamily: 'monospace',
            ),
          ),
        const SizedBox(height: 20),

        // دکمه
        GestureDetector(
          onTap: widget.onTap,
          child: AnimatedBuilder(
            animation: _pulseAnim,
            builder: (context, child) {
              final scale = widget.status == VpnStatus.connected
                  ? _pulseAnim.value
                  : 1.0;
              return Transform.scale(
                scale: scale,
                child: child,
              );
            },
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _buttonColor.withOpacity(0.15),
                border: Border.all(color: _buttonColor.withOpacity(0.3), width: 2),
                boxShadow: [
                  BoxShadow(
                    color: _buttonColor.withOpacity(0.3),
                    blurRadius: 30,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: Center(
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _buttonColor.withOpacity(0.2),
                  ),
                  child: Center(
                    child: widget.status == VpnStatus.connecting ||
                            widget.status == VpnStatus.disconnecting
                        ? SizedBox(
                            width: 50,
                            height: 50,
                            child: CircularProgressIndicator(
                              color: _buttonColor,
                              strokeWidth: 3,
                            ),
                          )
                        : Icon(
                            widget.status == VpnStatus.connected
                                ? Icons.power_settings_new_rounded
                                : Icons.power_settings_new_rounded,
                            color: _buttonColor,
                            size: 56,
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
