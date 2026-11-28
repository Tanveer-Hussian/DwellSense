// lib/views/shared Widgets/AppBanner.dart
// ─────────────────────────────────────────────────────────────────────────────
// Beautiful, animated top notification banner for Android & Web.
// Displays success / approval banners for 2 to 3 seconds with responsive styling,
// smooth enter/exit animations, progress timer, and swipe-to-dismiss gesture.
// ─────────────────────────────────────────────────────────────────────────────

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:fyp/utils/AppColors.dart';
import 'package:fyp/utils/Responsive.dart';
import 'package:get/get.dart';

class AppBanner {
  AppBanner._();

  static OverlayEntry? _currentEntry;
  static Timer? _dismissTimer;

  /// Displays a beautiful success banner for 2 or 3 seconds (default 3 seconds).
  /// Responsive for both Android and Web platforms.
  static void showSuccess({
    BuildContext? context,
    required String title,
    required String message,
    Duration duration = const Duration(seconds: 3),
    IconData icon = Icons.check_circle_rounded,
    VoidCallback? onDismissed,
  }) {
    show(
      context: context,
      title: title,
      message: message,
      duration: duration,
      icon: icon,
      isSuccess: true,
      onDismissed: onDismissed,
    );
  }

  /// Displays an info or approval banner
  static void show({
    BuildContext? context,
    required String title,
    required String message,
    Duration duration = const Duration(seconds: 3),
    IconData icon = Icons.check_circle_rounded,
    bool isSuccess = true,
    VoidCallback? onDismissed,
  }) {
    // Dismiss any existing banner before presenting the new one
    dismiss();

    final overlayState = context != null
        ? Overlay.maybeOf(context, rootOverlay: true)
        : (Get.key.currentState?.overlay ??
            (Get.overlayContext != null
                ? Overlay.maybeOf(Get.overlayContext!)
                : null));

    if (overlayState == null) {
      // Fallback if overlay is not currently available
      if (Get.context != null) {
        Get.rawSnackbar(
          title: title,
          message: message,
          duration: duration,
          snackPosition: SnackPosition.TOP,
          backgroundColor: isSuccess ? AppColors.success : AppColors.primary,
          margin: const EdgeInsets.all(16),
          borderRadius: 12,
        );
      }
      return;
    }

    late OverlayEntry entry;

    entry = OverlayEntry(
      builder: (ctx) => _AppBannerWidget(
        title: title,
        message: message,
        icon: icon,
        isSuccess: isSuccess,
        duration: duration,
        onDismiss: () {
          _removeEntry(entry, onDismissed);
        },
      ),
    );

    _currentEntry = entry;
    overlayState.insert(entry);
  }

  /// Immediately dismisses the current banner
  static void dismiss() {
    _dismissTimer?.cancel();
    _dismissTimer = null;
    if (_currentEntry != null) {
      try {
        _currentEntry!.remove();
      } catch (_) {}
      _currentEntry = null;
    }
  }

  static void _removeEntry(OverlayEntry entry, [VoidCallback? onDismissed]) {
    if (_currentEntry == entry) {
      _currentEntry = null;
    }
    try {
      entry.remove();
    } catch (_) {}
    onDismissed?.call();
  }
}

class _AppBannerWidget extends StatefulWidget {
  final String title;
  final String message;
  final IconData icon;
  final bool isSuccess;
  final Duration duration;
  final VoidCallback onDismiss;

  const _AppBannerWidget({
    required this.title,
    required this.message,
    required this.icon,
    required this.isSuccess,
    required this.duration,
    required this.onDismiss,
  });

  @override
  State<_AppBannerWidget> createState() => _AppBannerWidgetState();
}

class _AppBannerWidgetState extends State<_AppBannerWidget>
    with TickerProviderStateMixin {
  late final AnimationController _animCtrl;
  late final Animation<double> _slideAnim;
  late final Animation<double> _fadeAnim;
  late final AnimationController _progressCtrl;
  Timer? _timer;
  bool _isDismissing = false;
  bool _isVisible = true;

  @override
  void initState() {
    super.initState();

    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );

    _slideAnim = Tween<double>(begin: -1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _animCtrl,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeInCubic,
      ),
    );

    _fadeAnim = CurvedAnimation(
      parent: _animCtrl,
      curve: Curves.easeOut,
      reverseCurve: Curves.easeIn,
    );

    _animCtrl.addStatusListener((status) {
      if (status == AnimationStatus.dismissed && _isDismissing) {
        if (mounted) {
          setState(() {
            _isVisible = false;
          });
          widget.onDismiss();
        }
      }
    });

    _progressCtrl = AnimationController(
      vsync: this,
      duration: widget.duration,
    );

    _animCtrl.forward();
    _progressCtrl.forward();

    // Auto dismiss after specified duration
    _timer = Timer(widget.duration, () {
      dismissWithAnimation();
    });
  }

  void dismissWithAnimation() {
    if (_isDismissing) return;
    _isDismissing = true;
    _timer?.cancel();
    _progressCtrl.stop();
    _animCtrl.reverse();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _animCtrl.dispose();
    _progressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isVisible) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isWide = Responsive.isWide(context);
    final primaryColor =
        widget.isSuccess ? AppColors.success : AppColors.primary;

    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: isWide ? 24 : 16,
            vertical: isWide ? 16 : 10,
          ),
          child: AnimatedBuilder(
            animation: _animCtrl,
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(0, _slideAnim.value * 60),
                child: Opacity(
                  opacity: _fadeAnim.value.clamp(0.0, 1.0),
                  child: child,
                ),
              );
            },
            child: GestureDetector(
              onVerticalDragEnd: (details) {
                if (details.primaryVelocity != null &&
                    details.primaryVelocity! < 0) {
                  // Swiped up to dismiss
                  dismissWithAnimation();
                }
              },
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 480,
                  minHeight: 64,
                ),
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isDark
                            ? [
                                const Color(0xFF1E2822),
                                const Color(0xFF151C18),
                              ]
                            : [
                                Colors.white,
                                const Color(0xFFF3FBF6),
                              ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: primaryColor.withOpacity(isDark ? 0.45 : 0.28),
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(isDark ? 0.4 : 0.08),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                          spreadRadius: 1,
                        ),
                        BoxShadow(
                          color: primaryColor.withOpacity(isDark ? 0.25 : 0.12),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(14, 12, 10, 10),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                // Distinctive Success Badge
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: widget.isSuccess
                                          ? [
                                              const Color(0xFF34C759),
                                              const Color(0xFF248A3D),
                                            ]
                                          : [
                                              AppColors.primary,
                                              AppColors.primaryDark,
                                            ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: [
                                      BoxShadow(
                                        color: primaryColor.withOpacity(0.35),
                                        blurRadius: 6,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    widget.icon,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                // Title and Message
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        widget.title,
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                          color: isDark
                                              ? AppColors.darkTextPrimary
                                              : AppColors.textPrimary,
                                          letterSpacing: -0.2,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        widget.message,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w400,
                                          color: isDark
                                              ? AppColors.darkTextSecondary
                                              : AppColors.textSecondary,
                                          height: 1.3,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 6),
                                // Dismiss Button
                                IconButton(
                                  key: const Key('app_banner_close_button'),
                                  tooltip: 'Dismiss',
                                  splashRadius: 18,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 32,
                                    minHeight: 32,
                                  ),
                                  icon: Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: isDark
                                        ? AppColors.darkTextSecondary
                                        : AppColors.textSecondary,
                                  ),
                                  onPressed: dismissWithAnimation,
                                ),
                              ],
                            ),
                          ),
                          // Sleek progress bar countdown indicator
                          AnimatedBuilder(
                            animation: _progressCtrl,
                            builder: (context, _) {
                              final progress =
                                  (1.0 - _progressCtrl.value).clamp(0.0, 1.0);
                              return Container(
                                height: 2.5,
                                width: double.infinity,
                                color: primaryColor.withOpacity(0.1),
                                alignment: Alignment.centerLeft,
                                child: FractionallySizedBox(
                                  widthFactor: progress,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          primaryColor.withOpacity(0.6),
                                          primaryColor,
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
