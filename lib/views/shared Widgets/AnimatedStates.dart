import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:fyp/utils/AppColors.dart';

/// Animated Empty State replacing the static icon with a Lottie animation
class AnimatedEmptyState extends StatelessWidget {
  final String message;
  final String lottieUrl;

  const AnimatedEmptyState({
    super.key,
    required this.message,
    this.lottieUrl = 'https://raw.githubusercontent.com/xvrh/lottie-flutter/master/example/assets/tent.json',
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Lottie.network(
            lottieUrl,
            width: 180,
            height: 180,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              // Fallback to static icon if network fails
              return const Icon(Icons.home_work_outlined, size: 72, color: AppColors.divider);
            },
          ),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }
}

/// Success Celebration Dialog or Widget
class SuccessCelebration extends StatelessWidget {
  final String title;
  final String message;
  final String lottieUrl;

  const SuccessCelebration({
    super.key,
    required this.title,
    required this.message,
    this.lottieUrl = 'https://raw.githubusercontent.com/xvrh/lottie-flutter/master/example/assets/14595-thumbs-up.json',
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Lottie.network(
          lottieUrl,
          width: 150,
          height: 150,
          repeat: false, // Play only once for success
          errorBuilder: (context, error, stackTrace) {
            return const Icon(Icons.check_circle_outline, size: 80, color: AppColors.primary);
          },
        ),
        const SizedBox(height: 16),
        Text(
          title,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
        ),
      ],
    );
  }
}
