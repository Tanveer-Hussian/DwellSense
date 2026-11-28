// lib/utils/Responsive.dart
// ─────────────────────────────────────────────────────────────────────────────
// Responsive & Adaptive layout utilities for Mobile & Web.
// Provides breakpoint checks, content constraint wrappers, and responsive dimensions.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';

class Responsive {
  Responsive._();

  // ── Breakpoints ────────────────────────────────────────────────────────────
  static const double mobileBreakpoint = 650.0;
  static const double tabletBreakpoint = 1050.0;
  static const double maxContentWidth  = 1140.0;
  static const double maxAuthCardWidth = 460.0;

  static bool isMobile(BuildContext context) =>
      MediaQuery.sizeOf(context).width < mobileBreakpoint;

  static bool isTablet(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return width >= mobileBreakpoint && width < tabletBreakpoint;
  }

  static bool isDesktop(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= tabletBreakpoint;

  static bool isWide(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= mobileBreakpoint;

  // ── Adaptive Sizing Values ─────────────────────────────────────────────────
  /// Returns a smaller, sleeker button height on web/desktop and comfortable touch target on mobile
  static double buttonHeight(BuildContext context, {double mobile = 50.0, double web = 44.0}) =>
      isWide(context) ? web : mobile;

  /// Returns smaller font size for buttons on web vs mobile
  static double buttonFontSize(BuildContext context, {double mobile = 15.0, double web = 13.5}) =>
      isWide(context) ? web : mobile;

  /// Returns responsive icon size
  static double iconSize(BuildContext context, {double mobile = 24.0, double web = 20.0}) =>
      isWide(context) ? web : mobile;

  // ── Wrappers ───────────────────────────────────────────────────────────────
  /// Centers and limits content width for forms, auth cards, dialogs, etc.
  static Widget authCard({
    required Widget child,
    double maxWidth = maxAuthCardWidth,
  }) {
    return Builder(
      builder: (context) {
        if (!isWide(context)) return child;
        return Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: child,
          ),
        );
      },
    );
  }

  /// Centers and limits content width on web/desktop (dashboards, listviews, details)
  static Widget constrained({
    required Widget child,
    double maxWidth = maxContentWidth,
    EdgeInsetsGeometry? padding,
  }) {
    return Builder(
      builder: (context) {
        if (!isWide(context)) {
          return padding != null ? Padding(padding: padding, child: child) : child;
        }
        return Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: padding != null ? Padding(padding: padding, child: child) : child,
          ),
        );
      },
    );
  }
}
