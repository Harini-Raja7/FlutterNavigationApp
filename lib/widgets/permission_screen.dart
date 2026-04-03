import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_strings.dart';
import 'app_button.dart';
import 'glass_card.dart';

/// Shown when location permission is denied
class PermissionScreen extends StatelessWidget {
  final VoidCallback onAllow;
  final VoidCallback onOpenSettings;
  final bool isPermanentlyDenied;

  const PermissionScreen({
    super.key,
    required this.onAllow,
    required this.onOpenSettings,
    this.isPermanentlyDenied = false,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.splashGradient),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Icon
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, AppColors.secondary],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withOpacity(0.4),
                        blurRadius: 30,
                        offset: const Offset(0, 10),
                      )
                    ],
                  ),
                  child: const Icon(
                    Icons.location_on_rounded,
                    color: Colors.white,
                    size: 50,
                  ),
                ),
                const SizedBox(height: 36),
                Text(
                  AppStrings.locationPermissionTitle,
                  style: Theme.of(context)
                      .textTheme
                      .headlineMedium
                      ?.copyWith(color: Colors.white),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                GlassCard(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    AppStrings.locationPermissionBody,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: Colors.white70),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 40),
                AppButton(
                  label: isPermanentlyDenied
                      ? AppStrings.openSettings
                      : AppStrings.allowLocation,
                  icon: Icons.location_on_rounded,
                  onPressed: isPermanentlyDenied ? onOpenSettings : onAllow,
                ),
                if (!isPermanentlyDenied) ...[
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: onOpenSettings,
                    child: Text(
                      AppStrings.openSettings,
                      style: TextStyle(
                        color: AppColors.accent,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ]
              ],
            ),
          ),
        ),
      ),
    );
  }
}
