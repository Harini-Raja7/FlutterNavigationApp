import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_strings.dart';
import '../models/location_model.dart';
import 'app_button.dart';
import 'glass_card.dart';

/// Floating bottom card shown after a location is selected on the map
class LocationBottomSheet extends StatelessWidget {
  final LocationModel location;
  final VoidCallback onConfirm;
  final VoidCallback? onClear;

  const LocationBottomSheet({
    super.key,
    required this.location,
    required this.onConfirm,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final isLoading = location.address == 'Fetching address...';

    return GlassCard(
      blur: 20,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      borderRadius: 28,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.1),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 18),

          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.secondary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Icon(
                  Icons.location_pin,
                  color: Theme.of(context).colorScheme.onPrimary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.selectLocation,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                            letterSpacing: 0.5,
                          ),
                    ),
                    const SizedBox(height: 3),
                    isLoading
                        ? _buildShimmerAddress(context)
                        : Text(
                            location.address,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(color: Theme.of(context).colorScheme.onSurface),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                  ],
                ),
              ),

              if (onClear != null)
                IconButton(
                  onPressed: onClear,
                  icon: Icon(Icons.close_rounded,
                      color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5), size: 20),
                ),
            ],
          ),

          const SizedBox(height: 20),
          AppButton(
            label: AppStrings.confirmLocation,
            icon: Icons.check_circle_outline_rounded,
            onPressed: isLoading ? null : onConfirm,
            isLoading: isLoading,
          ),
        ],
      ),
    );
  }

  Widget _buildShimmerAddress(BuildContext context) {
    return Container(
      height: 14,
      width: 180,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.12),
        borderRadius: BorderRadius.circular(7),
      ),
    );
  }
}
