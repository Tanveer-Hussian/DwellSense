// lib/views/student/StudentAllHostelsScreen.dart
// ─────────────────────────────────────────────────────────────────────────────
// StudentAllHostelsScreen — Browse and search verified hostels.
// On Mobile: Classic AppBar + search and list.
// On Web: Integrated desktop sidebar shell, breadcrumbs, live search toolbar,
//         and responsive interactive hostel cards.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:fyp/controllers/AuthController.dart';
import 'package:fyp/controllers/HostelController.dart';
import 'package:fyp/controllers/NotificationController.dart';
import 'package:fyp/routes/AppRoutes.dart';
import 'package:fyp/utils/AppColors.dart';
import 'package:fyp/utils/AppConstants.dart';
import 'package:fyp/utils/Responsive.dart';
import 'package:fyp/views/shared Widgets/AnimatedStates.dart';
import 'package:fyp/views/shared Widgets/HostelCardSkeleton.dart';
import 'package:fyp/views/shared Widgets/ResponsiveHostelGrid.dart';
import 'package:fyp/views/shared Widgets/WebSidebarShell.dart';
import 'package:get/get.dart';

class StudentAllHostelsScreen extends StatelessWidget {
  const StudentAllHostelsScreen({super.key});

  static const _webNavItems = [
    SidebarNavItem(icon: Icons.home_outlined, activeIcon: Icons.home, label: 'Home'),
    SidebarNavItem(icon: Icons.book_outlined, activeIcon: Icons.book, label: 'My Bookings'),
    SidebarNavItem(icon: Icons.chat_bubble_outline, activeIcon: Icons.chat_bubble, label: 'Messages'),
    SidebarNavItem(icon: Icons.report_outlined, activeIcon: Icons.report, label: 'Complaints'),
    SidebarNavItem(icon: Icons.person_outline, activeIcon: Icons.person, label: 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final HostelController hostelCtrl = Get.find<HostelController>();
    final NotificationController notifCtrl = Get.find<NotificationController>();
    final AuthController authCtrl = Get.find<AuthController>();
    final isWide = Responsive.isWide(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // ── On Web / Desktop: Integrated Web Shell ──────────────────────────────
    if (isWide) {
      return Obx(() => WebSidebarShell(
            currentIndex: 0,
            onTap: (i) => Get.offNamed(AppRoutes.studentHome),
            items: _webNavItems,
            userName: authCtrl.currentUser.value?.name ?? 'Student',
            roleLabel: 'Student Portal',
            notificationCount: notifCtrl.unreadCount.value,
            body: _buildWebBody(context, hostelCtrl, isDark),
          ));
    }

    // ── On Mobile: 100% Original Mobile Layout Unchanged ────────────────────
    return Scaffold(
      appBar: AppBar(
        title: const Text('All Hostels'),
        actions: [
          Obx(() {
            final count = notifCtrl.unreadCount.value;
            return Stack(
              children: [
                IconButton(
                  icon: const Icon(Icons.notifications_outlined),
                  onPressed: () => Get.toNamed(AppRoutes.notifications),
                ),
                if (count > 0)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                      child: Text(
                        count > 9 ? '9+' : '$count',
                        style: const TextStyle(color: Colors.white, fontSize: 10),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            );
          }),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1140),
          child: Column(
            children: [
              // Search & Filter Header
              Container(
                color: AppColors.primary,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: () => Get.toNamed(AppRoutes.hostelSearch),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.search, color: AppColors.textSecondary),
                            SizedBox(width: 10),
                            Text(
                              'Search hostels by city...',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 36,
                      child: Obx(() => ListView(
                            scrollDirection: Axis.horizontal,
                            children: [
                              _CityChip(
                                label: 'All',
                                isSelected: hostelCtrl.selectedCity.value.isEmpty,
                                onTap: () => hostelCtrl.applyFilters(city: ''),
                              ),
                              ...AppConstants.supportedCities.map(
                                (city) => _CityChip(
                                  label: city,
                                  isSelected: hostelCtrl.selectedCity.value == city,
                                  onTap: () => hostelCtrl.applyFilters(city: city),
                                ),
                              ),
                            ],
                          )),
                    ),
                  ],
                ),
              ),

              // Sort Mode Selector
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    const Icon(Icons.sort_rounded, size: 16, color: AppColors.textSecondary),
                    const SizedBox(width: 6),
                    const Text(
                      'Sort:',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildMobileSortDropdown(hostelCtrl),
                    const Spacer(),
                    _buildMobileFilterPill(context, hostelCtrl),
                  ],
                ),
              ),

              // Hostel List
              Expanded(
                child: Obx(() {
                  if (hostelCtrl.approvedHostels.isEmpty && hostelCtrl.isLoading.value) {
                    return const HostelListSkeleton();
                  }

                  if (hostelCtrl.approvedHostels.isEmpty) {
                    return const AnimatedEmptyState(
                      message: 'No hostels found.\nTry a different city or filter.',
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: () async => hostelCtrl.loadApprovedHostels(),
                    child: ResponsiveHostelGrid(
                      hostels: hostelCtrl.approvedHostels,
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Web Desktop Content ───────────────────────────────────────────────────
  Widget _buildWebBody(BuildContext context, HostelController hostelCtrl, bool isDark) {
    final surfaceColor = isDark ? const Color(0xFF1E242B) : Colors.white;
    final borderColor = isDark ? const Color(0xFF2C3238) : const Color(0xFFE2E8F0);
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subTextColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return Container(
      color: isDark ? AppColors.darkBackground : const Color(0xFFF3F6F9),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1240),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Breadcrumbs & Back Button ──
                Row(
                  children: [
                    MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        onTap: () => Get.back(),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: surfaceColor,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: borderColor),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.arrow_back_rounded, size: 14, color: subTextColor),
                              const SizedBox(width: 6),
                              Text('Dashboard',
                                  style: TextStyle(
                                      fontSize: 12, fontWeight: FontWeight.w600, color: subTextColor)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text('/', style: TextStyle(color: subTextColor, fontSize: 13)),
                    const SizedBox(width: 10),
                    Text('All Hostels',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: textColor)),
                  ],
                ),
                const SizedBox(height: 18),

                // ── Header Title & Verified Counter ──
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Explore Student Hostels',
                            style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                color: textColor,
                                letterSpacing: -0.5)),
                        const SizedBox(height: 4),
                        Text('Discover verified accommodations, compare prices and check live room vacancies.',
                            style: TextStyle(fontSize: 13.5, color: subTextColor)),
                      ],
                    ),
                    Obx(() => Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.verified_rounded, size: 15, color: AppColors.primary),
                              const SizedBox(width: 6),
                              Text(
                                '${hostelCtrl.approvedHostels.length} Verified Hostels',
                                style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary),
                              ),
                            ],
                          ),
                        )),
                  ],
                ),
                const SizedBox(height: 20),

                // ── Unified Desktop Filter & Search Toolbar ──
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderColor),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Top Row: Interactive Search Input + Sort Dropdown + Filter Button
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 44,
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF14191E) : const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: borderColor),
                              ),
                              child: TextField(
                                onChanged: hostelCtrl.searchHostels,
                                style: TextStyle(fontSize: 14, color: textColor),
                                decoration: InputDecoration(
                                  hintText: 'Search by hostel name, city, or address...',
                                  hintStyle: TextStyle(fontSize: 13.5, color: subTextColor),
                                  prefixIcon: Icon(Icons.search_rounded, size: 20, color: subTextColor),
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          _buildWebSortDropdown(context, hostelCtrl, isDark, surfaceColor, borderColor, textColor, subTextColor),
                          const SizedBox(width: 10),
                          _buildWebFilterButton(context, hostelCtrl, isDark, borderColor, textColor),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Divider(color: borderColor.withValues(alpha: 0.6), height: 1),
                      const SizedBox(height: 12),

                      // Bottom Row: City Quick Filter Pills
                      Row(
                        children: [
                          Text('City:',
                              style: TextStyle(
                                  fontSize: 12.5, fontWeight: FontWeight.w600, color: subTextColor)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: SizedBox(
                              height: 32,
                              child: Obx(() => ListView(
                                    scrollDirection: Axis.horizontal,
                                    children: [
                                      _WebCityChip(
                                        label: 'All Cities',
                                        isSelected: hostelCtrl.selectedCity.value.isEmpty,
                                        onTap: () => hostelCtrl.applyFilters(city: ''),
                                        isDark: isDark,
                                      ),
                                      ...AppConstants.supportedCities.map(
                                        (city) => _WebCityChip(
                                          label: city,
                                          isSelected: hostelCtrl.selectedCity.value == city,
                                          onTap: () => hostelCtrl.applyFilters(city: city),
                                          isDark: isDark,
                                        ),
                                      ),
                                    ],
                                  )),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // ── Hostels Grid Display ──
                Obx(() {
                  if (hostelCtrl.approvedHostels.isEmpty && hostelCtrl.isLoading.value) {
                    return const HostelListSkeleton();
                  }

                  final displayList = hostelCtrl.searchQuery.value.trim().isNotEmpty
                      ? hostelCtrl.searchResults
                      : hostelCtrl.approvedHostels;

                  if (displayList.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 60),
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.search_off_rounded,
                                size: 54, color: subTextColor.withValues(alpha: 0.5)),
                            const SizedBox(height: 14),
                            Text('No hostels match your criteria',
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w700, color: textColor)),
                            const SizedBox(height: 6),
                            Text('Try searching for another city, adjusting your filters, or clearing search.',
                                style: TextStyle(fontSize: 13, color: subTextColor)),
                            const SizedBox(height: 18),
                            ElevatedButton.icon(
                              icon: const Icon(Icons.refresh_rounded, size: 16),
                              label: const Text('Reset All Filters'),
                              onPressed: () {
                                hostelCtrl.clearFilters();
                                hostelCtrl.searchHostels('');
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return ResponsiveHostelGrid(
                    hostels: displayList,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: EdgeInsets.zero,
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Web Toolbar Sort Dropdown ─────────────────────────────────────────────
  Widget _buildWebSortDropdown(
    BuildContext context,
    HostelController hostelCtrl,
    bool isDark,
    Color surfaceColor,
    Color borderColor,
    Color textColor,
    Color subTextColor,
  ) {
    const labels = {
      'smart': 'Smart Ranking',
      'rating': 'Highest Rating',
      'priceLow': 'Price: Low to High',
      'priceHigh': 'Price: High to Low',
      'newest': 'Newest First',
    };
    const icons = {
      'smart': Icons.leaderboard_rounded,
      'rating': Icons.star_rounded,
      'priceLow': Icons.trending_up_rounded,
      'priceHigh': Icons.trending_down_rounded,
      'newest': Icons.schedule_rounded,
    };

    return Obx(() {
      final current = hostelCtrl.sortMode.value;
      return PopupMenuButton<String>(
        onSelected: hostelCtrl.applySortMode,
        color: surfaceColor,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: borderColor),
        ),
        offset: const Offset(0, 48),
        itemBuilder: (_) => labels.entries.map((e) {
          final isActive = e.key == current;
          return PopupMenuItem<String>(
            value: e.key,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                Icon(icons[e.key], size: 16, color: isActive ? AppColors.primary : subTextColor),
                const SizedBox(width: 10),
                Text(
                  e.value,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w400,
                    color: isActive ? AppColors.primary : textColor,
                  ),
                ),
                if (isActive) ...[
                  const Spacer(),
                  const Icon(Icons.check_rounded, size: 16, color: AppColors.primary),
                ],
              ],
            ),
          );
        }).toList(),
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF14191E) : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icons[current] ?? Icons.sort_rounded, size: 16, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                labels[current] ?? 'Sort',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: textColor),
              ),
              const SizedBox(width: 6),
              Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: subTextColor),
            ],
          ),
        ),
      );
    });
  }

  // ── Web Toolbar Filter Button ─────────────────────────────────────────────
  Widget _buildWebFilterButton(
    BuildContext context,
    HostelController hostelCtrl,
    bool isDark,
    Color borderColor,
    Color textColor,
  ) {
    return Obx(() {
      final activeCount = [
        hostelCtrl.selectedCity.value.isNotEmpty,
        hostelCtrl.selectedGender.value.isNotEmpty,
        hostelCtrl.minRent.value > 0 || hostelCtrl.maxRent.value < 50000,
      ].where((v) => v).length;

      return MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: () => _showFilterSheet(context, hostelCtrl),
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: activeCount > 0
                  ? AppColors.primary
                  : (isDark ? const Color(0xFF14191E) : const Color(0xFFF8FAFC)),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: activeCount > 0 ? Colors.transparent : borderColor,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.tune_rounded,
                  size: 16,
                  color: activeCount > 0 ? Colors.white : textColor,
                ),
                const SizedBox(width: 8),
                Text(
                  activeCount > 0 ? 'Filter ($activeCount)' : 'More Filters',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: activeCount > 0 ? Colors.white : textColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }

  // ── Mobile Components ─────────────────────────────────────────────────────
  Widget _buildMobileSortDropdown(HostelController hostelCtrl) {
    const labels = {
      'smart': 'Smart Ranking',
      'rating': 'Highest Rating',
      'priceLow': 'Price ↑',
      'priceHigh': 'Price ↓',
      'newest': 'Newest First',
    };
    const icons = {
      'smart': Icons.leaderboard_rounded,
      'rating': Icons.star_rounded,
      'priceLow': Icons.trending_up_rounded,
      'priceHigh': Icons.trending_down_rounded,
      'newest': Icons.schedule_rounded,
    };

    return Obx(() {
      final current = hostelCtrl.sortMode.value;
      return PopupMenuButton<String>(
        onSelected: hostelCtrl.applySortMode,
        color: Colors.white,
        elevation: 8,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        offset: const Offset(0, 36),
        itemBuilder: (_) => labels.entries.map((e) {
          final isActive = e.key == current;
          return PopupMenuItem<String>(
            value: e.key,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                Icon(icons[e.key],
                    size: 16, color: isActive ? AppColors.primary : AppColors.textSecondary),
                const SizedBox(width: 10),
                Text(
                  e.value,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w400,
                    color: isActive ? AppColors.primary : AppColors.textPrimary,
                  ),
                ),
                if (isActive) ...[
                  const Spacer(),
                  const Icon(Icons.check_rounded, size: 16, color: AppColors.primary),
                ],
              ],
            ),
          );
        }).toList(),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icons[current], size: 13, color: Colors.white),
              const SizedBox(width: 5),
              Text(
                labels[current] ?? 'Sort',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.keyboard_arrow_down_rounded, size: 14, color: Colors.white),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildMobileFilterPill(BuildContext context, HostelController hostelCtrl) {
    return Obx(() {
      final bool hasFilters = hostelCtrl.minRent.value > 0 ||
          hostelCtrl.maxRent.value < 50000 ||
          hostelCtrl.selectedGender.value != 'Any';

      return GestureDetector(
        onTap: () => _showFilterSheet(context, hostelCtrl),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            gradient: hasFilters
                ? const LinearGradient(colors: [AppColors.primary, AppColors.accent])
                : null,
            color: hasFilters ? null : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: hasFilters ? Colors.transparent : Colors.grey.shade300,
            ),
          ),
          child: Row(
            children: [
              Icon(Icons.tune_rounded,
                  size: 15, color: hasFilters ? Colors.white : AppColors.textPrimary),
              const SizedBox(width: 6),
              Text(
                'Filter',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: hasFilters ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  // ── Filter Bottom Sheet (Reusable) ────────────────────────────────────────
  void _showFilterSheet(BuildContext context, HostelController ctrl) {
    double tempMin = ctrl.minRent.value;
    double tempMax = ctrl.maxRent.value;
    String tempGender = ctrl.selectedGender.value;
    final isWide = Responsive.isWide(context);

    Get.bottomSheet(
      StatefulBuilder(
        builder: (ctx, setState) {
          final isDark = Theme.of(context).brightness == Brightness.dark ||
              Theme.of(ctx).brightness == Brightness.dark ||
              Get.isDarkMode;
          final sheetBg = isDark ? const Color(0xFF1E242B) : Colors.white;
          final borderColor = isDark ? const Color(0xFF2C3238) : const Color(0xFFE2E8F0);
          final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
          final textColor = isDark ? const Color(0xFFE2E8F0) : const Color(0xFF1E293B);
          final subTextColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
          final chipUnselectedBg = isDark ? const Color(0xFF14191E) : const Color(0xFFF8FAFC);

          return Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: isWide ? 500 : double.infinity),
              child: Container(
                margin: isWide ? const EdgeInsets.all(24) : EdgeInsets.zero,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: sheetBg,
                  borderRadius: isWide
                      ? BorderRadius.circular(20)
                      : const BorderRadius.vertical(top: Radius.circular(20)),
                  border: Border.all(color: borderColor),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.1),
                      blurRadius: 24,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!isWide)
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 20),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF2C3238) : AppColors.divider,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Filter Hostels',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: titleColor,
                          ),
                        ),
                        if (isWide)
                          IconButton(
                            icon: Icon(Icons.close_rounded, size: 20, color: subTextColor),
                            onPressed: () => Get.back(),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Rent Range
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Rent Range',
                            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: textColor)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
                          ),
                          child: Text(
                            'PKR ${tempMin.round()} – ${tempMax.round()}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SliderTheme(
                      data: SliderThemeData(
                        activeTrackColor: AppColors.primary,
                        inactiveTrackColor: isDark ? const Color(0xFF2C3238) : const Color(0xFFE2E8F0),
                        thumbColor: AppColors.primary,
                        overlayColor: AppColors.primary.withValues(alpha: 0.15),
                        trackHeight: 4,
                        rangeThumbShape: const RoundRangeSliderThumbShape(enabledThumbRadius: 9),
                      ),
                      child: RangeSlider(
                        values: RangeValues(tempMin, tempMax),
                        min: 0,
                        max: 50000,
                        divisions: 50,
                        onChanged: (v) => setState(() {
                          tempMin = v.start;
                          tempMax = v.end;
                        }),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Gender Preference
                    Text('Gender Preference',
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: textColor)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ['All', ...AppConstants.genderOptions].map((g) {
                        final selected = tempGender == (g == 'All' ? '' : g);
                        return InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => setState(() {
                            tempGender = g == 'All' ? '' : g;
                          }),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: selected ? AppColors.primary : chipUnselectedBg,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: selected ? AppColors.primary : borderColor,
                                width: selected ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (selected) ...[
                                  const Icon(Icons.check_rounded, size: 14, color: Colors.white),
                                  const SizedBox(width: 6),
                                ],
                                Text(
                                  g,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                                    color: selected
                                        ? Colors.white
                                        : (isDark ? const Color(0xFFE2E8F0) : const Color(0xFF334155)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 24),

                    // Actions
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              ctrl.clearFilters();
                              Get.back();
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: isDark ? const Color(0xFFE2E8F0) : const Color(0xFF475569),
                              backgroundColor: isDark ? const Color(0xFF14191E) : const Color(0xFFF8FAFC),
                              side: BorderSide(color: borderColor),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: const Text('Clear All', style: TextStyle(fontWeight: FontWeight.w600)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              ctrl.applyFilters(
                                gender: tempGender,
                                min: tempMin,
                                max: tempMax,
                              );
                              Get.back();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              elevation: 0,
                            ),
                            child: const Text('Apply', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }
}

// ── Mobile City Chip ────────────────────────────────────────────────────────
class _CityChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _CityChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.white24,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? AppColors.primary : Colors.white,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

// ── Web City Chip ───────────────────────────────────────────────────────────
class _WebCityChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final bool isDark;

  const _WebCityChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primary
                : (isDark ? const Color(0xFF14191E) : const Color(0xFFF1F5F9)),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected
                  ? AppColors.primary
                  : (isDark ? const Color(0xFF2C3238) : const Color(0xFFE2E8F0)),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: isSelected
                  ? Colors.white
                  : (isDark ? AppColors.darkTextPrimary : const Color(0xFF334155)),
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }
}
