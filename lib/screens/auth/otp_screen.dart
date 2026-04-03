import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pinput/pinput.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_routes.dart';
import '../../core/constants/app_strings.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/glass_card.dart';

class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key});

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen>
    with SingleTickerProviderStateMixin {
  final _pinController = TextEditingController();
  late AnimationController _successController;
  late Animation<double> _successScale;
  late Animation<double> _successFade;
  Timer? _resendTimer;
  Timer? _mockAutofillTimer;
  int _resendCountdown = 60;
  bool _canResend = false;

  @override
  void initState() {
    super.initState();
    _successController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _successScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _successController, curve: Curves.elasticOut),
    );
    _successFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _successController, curve: Curves.easeIn),
    );
    _startResendTimer();
    _handleMockAutofill();
  }

  void _startResendTimer() {
    _resendCountdown = 60;
    _canResend = false;
    _resendTimer?.cancel();
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() {
        _resendCountdown--;
        if (_resendCountdown <= 0) {
          _canResend = true;
          t.cancel();
        }
      });
    });
  }

  // ─── MOCK AUTO-FILL SIMULATION ───────────────────────────────────────────
  // If the app is in 'Mock Auth Mode', we simulate an incoming SMS.
  void _handleMockAutofill() {
    final authService = ref.read(authServiceProvider);
    if (authService.useMockAuth) {
      _mockAutofillTimer = Timer(const Duration(seconds: 2), () {
        if (!mounted) return;
        final mockCode = authService.lastMockCode;
        if (mockCode != null) {
          _pinController.text = mockCode;
          _verify(mockCode);
        }
      });
    }
  }

  @override
  void dispose() {
    _pinController.dispose();
    _successController.dispose();
    _resendTimer?.cancel();
    _mockAutofillTimer?.cancel();
    super.dispose();
  }

  void _verify(String code) {
    if (code.length == 6) {
      ref.read(phoneAuthProvider.notifier).verifyOtp(code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final phoneNumber =
        ModalRoute.of(context)?.settings.arguments as String? ?? '';
    final authState = ref.watch(phoneAuthProvider);
    final isVerifying = authState.step == PhoneAuthStep.verifying;
    final isSuccess = authState.step == PhoneAuthStep.success;

    // Listen for success / error
    ref.listen(phoneAuthProvider, (_, next) {
      if (next.step == PhoneAuthStep.success) {
        _successController.forward().then((_) {
          Future.delayed(const Duration(milliseconds: 800), () {
            if (mounted) {
              Navigator.pushReplacementNamed(context, AppRoutes.home);
            }
          });
        });
      }
      if (next.step == PhoneAuthStep.error && next.errorMessage != null) {
        _pinController.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.errorMessage!),
            backgroundColor: AppColors.error,
          ),
        );
        ref.read(phoneAuthProvider.notifier).reset();
      }
    });

    final defaultPinTheme = PinTheme(
      width: 52,
      height: 60,
      textStyle: const TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimaryLight,
      ),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.otpBorderLight),
      ),
    );

    final focusedPinTheme = defaultPinTheme.copyDecorationWith(
      border: Border.all(color: AppColors.primary, width: 2),
      color: AppColors.primary.withOpacity(0.1),
    );

    final filledPinTheme = defaultPinTheme.copyDecorationWith(
      border: Border.all(color: AppColors.primary),
      color: AppColors.primary.withOpacity(0.15),
    );

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded,
              color: AppColors.textPrimaryLight),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Container(
        decoration:
            const BoxDecoration(gradient: AppColors.lightSplashGradient),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),
                Text(
                  AppStrings.verifyOtp,
                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                        color: AppColors.textPrimaryLight,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${AppStrings.otpSentTo}$phoneNumber',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondaryLight,
                      ),
                ),
                const SizedBox(height: 48),
                if (isSuccess)
                  // Success animation
                  Center(
                    child: FadeTransition(
                      opacity: _successFade,
                      child: ScaleTransition(
                        scale: _successScale,
                        child: Column(
                          children: [
                            Container(
                              width: 90,
                              height: 90,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.success.withOpacity(0.15),
                                border: Border.all(
                                    color: AppColors.success, width: 2),
                              ),
                              child: const Icon(
                                Icons.check_rounded,
                                color: AppColors.success,
                                size: 50,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              AppStrings.verified,
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineMedium
                                  ?.copyWith(
                                    color: AppColors.success,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else ...[
                  // PIN input
                  Center(
                    child: Pinput(
                      controller: _pinController,
                      length: 6,
                      defaultPinTheme: defaultPinTheme,
                      focusedPinTheme: focusedPinTheme,
                      submittedPinTheme: filledPinTheme,
                      enabled: !isVerifying,
                      autofocus: true,
                      onCompleted: _verify,
                      hapticFeedbackType: HapticFeedbackType.lightImpact,
                    ),
                  ),
                  const SizedBox(height: 36),

                  // Verify button
                  AppButton(
                    label: isVerifying
                        ? AppStrings.verifying
                        : AppStrings.verifyOtp,
                    isLoading: isVerifying,
                    onPressed: isVerifying
                        ? null
                        : () => _verify(_pinController.text),
                  ),
                  const SizedBox(height: 20),

                  // Resend
                  Center(
                    child: _canResend
                        ? TextButton(
                            onPressed: () {
                              ref
                                  .read(phoneAuthProvider.notifier)
                                  .sendOtp(phoneNumber);
                              _startResendTimer();
                            },
                            child: const Text(
                              AppStrings.resendOtp,
                              style: TextStyle(
                                color: AppColors.accent,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          )
                        : Text(
                            '${AppStrings.resendIn}${_resendCountdown}s',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                    color: AppColors.textSecondaryLight),
                          ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
