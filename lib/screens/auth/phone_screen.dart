import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:country_code_picker/country_code_picker.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_routes.dart';
import '../../core/constants/app_strings.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/glass_card.dart';

class PhoneScreen extends ConsumerStatefulWidget {
  const PhoneScreen({super.key});

  @override
  ConsumerState<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends ConsumerState<PhoneScreen>
    with SingleTickerProviderStateMixin {
  final _phoneController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  String _countryCode = '+91';
  late AnimationController _bgController;
  late Animation<double> _bgAnim;

  @override
  void initState() {
    super.initState();
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);
    _bgAnim = Tween<double>(begin: 0.0, end: 1.0).animate(_bgController);
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _bgController.dispose();
    super.dispose();
  }

  void _sendOtp() {
    if (!_formKey.currentState!.validate()) return;
    final rawPhone = '$_countryCode${_phoneController.text.trim()}';
    // Sanitize: remove any spaces, dashes, or parentheses
    final sanitizedPhone = rawPhone.replaceAll(RegExp(r'[\s\-\(\)]'), '');
    ref.read(phoneAuthProvider.notifier).sendOtp(sanitizedPhone);
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(phoneAuthProvider);

    // Navigate to OTP screen when code is sent
    ref.listen(phoneAuthProvider, (prev, next) {
      if (next.step == PhoneAuthStep.codeSent) {
        Navigator.pushNamed(
          context,
          AppRoutes.otp,
          arguments: '$_countryCode${_phoneController.text.trim()}',
        );
      }
      if (next.step == PhoneAuthStep.success) {
        Navigator.pushReplacementNamed(context, AppRoutes.home);
      }
      if (next.step == PhoneAuthStep.error && next.errorMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.errorMessage!),
            backgroundColor: AppColors.error,
          ),
        );
        ref.read(phoneAuthProvider.notifier).reset();
      }
    });

    return Scaffold(
      body: AnimatedBuilder(
        animation: _bgAnim,
        builder: (_, child) {
          return Container(
            decoration: BoxDecoration(
              gradient: AppColors.lightSplashGradient,
            ),
            child: child,
          );
        },
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 60),

                  Text(
                    'Welcome to',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: AppColors.textSecondaryLight,
                        ),
                  ),
                  Text(
                    'NavFlow',
                    style: Theme.of(context).textTheme.displayMedium?.copyWith(
                          color: AppColors.textPrimaryLight,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    AppStrings.enterPhone,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondaryLight,
                        ),
                  ),
                  const SizedBox(height: 36),

                  // Phone field card
                  GlassCard(
                    padding: const EdgeInsets.all(4),
                    child: Row(
                      children: [
                        // Country picker
                        CountryCodePicker(
                          onChanged: (code) {
                            setState(() => _countryCode = code.dialCode ?? '+91');
                          },
                          initialSelection: 'IN',
                          showFlagDialog: true,
                          dialogSize: const Size(300, 400),
                          textStyle: const TextStyle(
                            color: AppColors.textPrimaryLight,
                            fontSize: 15,
                            fontFamily: 'Poppins',
                          ),
                          dialogTextStyle: const TextStyle(
                            color: Colors.black87,
                            fontFamily: 'Poppins',
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 24,
                          color: Theme.of(context).dividerColor.withOpacity(0.1),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(12),
                            ],
                            style: const TextStyle(
                              color: AppColors.textPrimaryLight,
                              fontSize: 17,
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w500,
                            ),
                            decoration: const InputDecoration(
                              hintText: '9876543210',
                              hintStyle: TextStyle(color: Colors.black26),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              contentPadding: EdgeInsets.zero,
                            ),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return AppStrings.phoneRequired;
                              }
                              if (v.trim().length < 8) {
                                return AppStrings.phoneInvalid;
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Send OTP button
                  AppButton(
                    label: AppStrings.sendOtp,
                    icon: Icons.send_rounded,
                    isLoading: authState.step == PhoneAuthStep.loading,
                    onPressed: authState.step == PhoneAuthStep.loading
                        ? null
                        : _sendOtp,
                  ),
                  const SizedBox(height: 24),

                  // Footer note
                  Center(
                    child: Text(
                      'We\'ll send a 6-digit verification code to your number.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondaryLight,
                          ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
