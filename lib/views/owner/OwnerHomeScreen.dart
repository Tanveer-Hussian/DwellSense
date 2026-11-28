// lib/views/owner/owner_home_screen.dart
// ─────────────────────────────────────────────────────────────────────────────
// Hostel owner's shell screen with:
//   • Persistent left WebSidebarShell on Web / Desktop
//   • Persistent bottom navigation bar on Mobile
// Tab 0: Listings   Tab 1: Bookings   Tab 2: Complaints
// Tab 3: Messages   Tab 4: Profile
// FR-3.x, FR-5.2, FR-7.2
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:fyp/routes/AppRoutes.dart';
import 'package:fyp/utils/AppColors.dart';
import 'package:fyp/utils/AppConstants.dart';
import 'package:fyp/utils/Responsive.dart';
import 'package:fyp/views/shared Widgets/WebSidebarShell.dart';
import 'package:get/get.dart';
import 'package:fyp/controllers/AuthController.dart';
import 'package:fyp/controllers/HostelController.dart';
import 'package:fyp/controllers/BookingController.dart';
import 'package:fyp/controllers/NotificationController.dart';
import 'package:fyp/models/HostelModel.dart';
import 'package:fyp/views/owner/OwnerBookingsScreen.dart';
import 'package:fyp/views/owner/OwnerComplaintsScreen.dart';
import 'package:fyp/views/owner/OwnerStudentChatListScreen.dart';
import 'package:fyp/views/owner/OwnerSettingsScreen.dart';
import 'package:fyp/views/shared%20Widgets/FloatingBottomNavBar.dart';
import 'package:fyp/views/SharedScreens/ProfileScreen.dart';

class OwnerHomeScreen extends StatefulWidget {
  final int initialTab;
  const OwnerHomeScreen({super.key, this.initialTab = 0});

  @override
  State<OwnerHomeScreen> createState() => _OwnerHomeScreenState();
}

class _OwnerHomeScreenState extends State<OwnerHomeScreen> {
  late int _currentIndex;

  static const _webNavItems = [
    SidebarNavItem(
      icon: Icons.dashboard_outlined,
      activeIcon: Icons.dashboard_rounded,
      label: 'Dashboard',
    ),
    SidebarNavItem(
      icon: Icons.book_outlined,
      activeIcon: Icons.book_rounded,
      label: 'Bookings',
    ),
    SidebarNavItem(
      icon: Icons.report_problem_outlined,
      activeIcon: Icons.report_problem_rounded,
      label: 'Complaints',
    ),
    SidebarNavItem(
      icon: Icons.chat_bubble_outline_rounded,
      activeIcon: Icons.chat_bubble_rounded,
      label: 'Messages',
    ),
    SidebarNavItem(
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      label: 'Profile',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex =
        (Get.arguments is int) ? (Get.arguments as int) : widget.initialTab;
  }

  @override
  Widget build(BuildContext context) {
    final isWide = Responsive.isWide(context);
    final authCtrl = Get.find<AuthController>();
    final notifCtrl = Get.isRegistered<NotificationController>()
        ? Get.find<NotificationController>()
        : null;

    final List<Widget> tabs = [
      _OwnerListingsTab(
        onNavigateTab: (index) {
          setState(() => _currentIndex = index);
        },
      ),
      const OwnerBookingsScreen(isTab: true),
      const OwnerComplaintsScreen(isTab: true),
      const OwnerStudentChatListScreen(isTab: true),
      kIsWeb
          ? const ProfileScreen()
          : OwnerSettingsScreen(
              onBackToHome: () => setState(() => _currentIndex = 0),
            ),
    ];

    // ── Web layout: sidebar shell (matching Student & Admin panels) ────────
    if (isWide) {
      return Obx(() => WebSidebarShell(
            currentIndex: _currentIndex,
            onTap: (i) => setState(() => _currentIndex = i),
            items: _webNavItems,
            userName: authCtrl.currentUser.value?.name ?? 'Hostel Owner',
            roleLabel: 'Owner Panel',
            notificationCount: notifCtrl?.unreadCount.value ?? 0,
            body: IndexedStack(
              index: _currentIndex,
              children: tabs,
            ),
          ));
    }

    // ── Mobile layout (100% preserved as-is for App) ───────────────────────
    return Scaffold(
      body: PopScope(
        canPop: _currentIndex == 0,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop && _currentIndex != 0) {
            setState(() => _currentIndex = 0);
          }
        },
        child: IndexedStack(
          index: _currentIndex,
          children: tabs,
        ),
      ),
      bottomNavigationBar: FloatingBottomNavBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        items: const [
          FloatingNavItem(
            icon: Icons.home_outlined,
            activeIcon: Icons.home_rounded,
            label: 'Listings',
          ),
          FloatingNavItem(
            icon: Icons.book_outlined,
            activeIcon: Icons.book_rounded,
            label: 'Bookings',
          ),
          FloatingNavItem(
            icon: Icons.report_outlined,
            activeIcon: Icons.report_rounded,
            label: 'Complaints',
          ),
          FloatingNavItem(
            icon: Icons.chat_outlined,
            activeIcon: Icons.chat_rounded,
            label: 'Messages',
          ),
          FloatingNavItem(
            icon: Icons.settings_outlined,
            activeIcon: Icons.settings_rounded,
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

// ── Tab 0: Listings Tab ────────────────────────────────────────────────────
class _OwnerListingsTab extends StatefulWidget {
  final ValueChanged<int>? onNavigateTab;
  const _OwnerListingsTab({this.onNavigateTab});

  @override
  State<_OwnerListingsTab> createState() => _OwnerListingsTabState();
}

class _OwnerListingsTabState extends State<_OwnerListingsTab> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _selectedFilter = 'all'; // 'all' | 'approved' | 'pending' | 'available'

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isWide = Responsive.isWide(context);
    if (isWide) {
      return _buildWebLayout(context);
    }
    return _buildMobileLayout(context);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // WEB REDESIGN: Professional, Non-distorted Dashboard
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildWebLayout(BuildContext context) {
    final AuthController authCtrl = Get.find<AuthController>();
    final HostelController hostelCtrl = Get.find<HostelController>();
    final BookingController bookingCtrl = Get.put(BookingController());

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final webBg = isDark ? const Color(0xFF0F171E) : const Color(0xFFF6F8FA);

    return Container(
      color: webBg,
      child: RefreshIndicator(
        onRefresh: () async => hostelCtrl.loadOwnerHostels(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Obx(() {
                final hostels = hostelCtrl.ownerHostels;
                final totalCount = hostels.length;
                final approvedCount = hostels
                    .where((h) => h.status == AppConstants.statusApproved)
                    .length;
                final pendingCount = hostels
                    .where((h) => h.status == AppConstants.statusPending)
                    .length;
                final availableCount =
                    hostels.where((h) => h.isAvailable).length;
                final pendingBookings = bookingCtrl.pendingBookingsCount;

                int totalRooms = 0;
                int availableRooms = 0;
                for (final h in hostels) {
                  totalRooms += h.totalRooms;
                  availableRooms += h.availableRooms;
                }

                // Filter hostels based on search text & filter chip
                final query = _searchCtrl.text.toLowerCase().trim();
                final filtered = hostels.where((h) {
                  final matchesQuery = query.isEmpty ||
                      h.name.toLowerCase().contains(query) ||
                      h.city.toLowerCase().contains(query) ||
                      h.address.toLowerCase().contains(query);
                  if (!matchesQuery) return false;

                  if (_selectedFilter == 'approved') {
                    return h.status == AppConstants.statusApproved;
                  } else if (_selectedFilter == 'pending') {
                    return h.status == AppConstants.statusPending;
                  } else if (_selectedFilter == 'available') {
                    return h.isAvailable;
                  }
                  return true;
                }).toList();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── 1. Web Hero Welcome Banner ─────────────────────────
                    _buildWebHeroBanner(context, isDark, authCtrl, totalCount),
                    const SizedBox(height: 24),

                    // ── 2. Modern 4-Card KPI Metrics Grid ──────────────────
                    _buildWebMetricsRow(
                      isDark,
                      totalCount: totalCount,
                      approvedCount: approvedCount,
                      pendingBookings: pendingBookings,
                      totalRooms: totalRooms,
                      availableRooms: availableRooms,
                    ),
                    const SizedBox(height: 28),

                    // ── 3. Search & Status Filter Controls Toolbar ─────────
                    _buildWebFilterToolbar(
                      isDark,
                      totalCount: totalCount,
                      approvedCount: approvedCount,
                      pendingCount: pendingCount,
                      availableCount: availableCount,
                      onRefresh: () => hostelCtrl.loadOwnerHostels(),
                    ),
                    const SizedBox(height: 20),

                    // ── 4. Hostels Grid / Empty State ──────────────────────
                    _buildWebHostelsGrid(context, filtered, isDark, hostelCtrl),
                    const SizedBox(height: 40),
                  ],
                );
              }),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWebHeroBanner(
    BuildContext context,
    bool isDark,
    AuthController authCtrl,
    int totalCount,
  ) {
    final userName = authCtrl.currentUser.value?.name ?? 'Hostel Owner';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF004D56),
            Color(0xFF006D77),
            Color(0xFF0E7A81),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF004D56).withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.3),
                width: 1.5,
              ),
            ),
            child: const Icon(
              Icons.holiday_village_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Welcome back, $userName',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'Owner Portal',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Manage your properties, monitor student booking requests, and track real-time occupancy.',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          ElevatedButton.icon(
            onPressed: () => Get.toNamed(AppRoutes.addHostel),
            icon: const Icon(Icons.add_home_work_rounded, size: 18),
            label: const Text(
              'Add New Hostel',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF004D56),
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWebMetricsRow(
    bool isDark, {
    required int totalCount,
    required int approvedCount,
    required int pendingBookings,
    required int totalRooms,
    required int availableRooms,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 800;

        final cards = [
          _WebMetricCard(
            title: 'Total Listings',
            value: '$totalCount',
            subtitle: '$approvedCount active on marketplace',
            icon: Icons.apartment_rounded,
            iconColor: const Color(0xFF007A85),
            iconBg: const Color(0xFF007A85).withValues(alpha: 0.12),
          ),
          _WebMetricCard(
            title: 'Pending Bookings',
            value: '$pendingBookings',
            subtitle: pendingBookings > 0
                ? 'Requests awaiting your response'
                : 'All requests processed',
            icon: Icons.pending_actions_rounded,
            iconColor: const Color(0xFFEA580C),
            iconBg: const Color(0xFFEA580C).withValues(alpha: 0.12),
            onTap: () => widget.onNavigateTab?.call(1),
          ),
          _WebMetricCard(
            title: 'Approved Hostels',
            value: '$approvedCount',
            subtitle: 'Verified by DwellSense Admin',
            icon: Icons.verified_rounded,
            iconColor: const Color(0xFF059669),
            iconBg: const Color(0xFF059669).withValues(alpha: 0.12),
          ),
          _WebMetricCard(
            title: 'Room Occupancy',
            value: '$availableRooms / $totalRooms',
            subtitle: 'Available rooms / total capacity',
            icon: Icons.king_bed_rounded,
            iconColor: const Color(0xFF6366F1),
            iconBg: const Color(0xFF6366F1).withValues(alpha: 0.12),
          ),
        ];

        if (isNarrow) {
          return GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 14,
            crossAxisSpacing: 14,
            childAspectRatio: 1.8,
            children: cards,
          );
        }

        return Row(
          children: [
            for (int i = 0; i < cards.length; i++) ...[
              if (i > 0) const SizedBox(width: 14),
              Expanded(child: cards[i]),
            ],
          ],
        );
      },
    );
  }

  Widget _buildWebFilterToolbar(
    bool isDark, {
    required int totalCount,
    required int approvedCount,
    required int pendingCount,
    required int availableCount,
    required VoidCallback onRefresh,
  }) {
    return Row(
      children: [
        // Left side: Section heading + Filter Pills
        Text(
          'My Properties',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(width: 16),
        _buildFilterChip('All', 'all', totalCount, isDark),
        const SizedBox(width: 8),
        _buildFilterChip('Approved', 'approved', approvedCount, isDark),
        const SizedBox(width: 8),
        _buildFilterChip('Pending', 'pending', pendingCount, isDark),
        const SizedBox(width: 8),
        _buildFilterChip('Available', 'available', availableCount, isDark),

        const Spacer(),

        // Right side: Search Box
        Container(
          width: 260,
          height: 40,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF14202E) : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isDark ? const Color(0xFF223242) : const Color(0xFFCBD5E1),
            ),
          ),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            style: TextStyle(
              fontSize: 13,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
            decoration: InputDecoration(
              hintText: 'Search properties...',
              hintStyle: TextStyle(
                fontSize: 13,
                color: isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
              ),
              prefixIcon: Icon(
                Icons.search_rounded,
                size: 18,
                color: isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
              ),
              suffixIcon: _searchCtrl.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 16),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() {});
                      },
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              border: InputBorder.none,
            ),
          ),
        ),
        const SizedBox(width: 10),

        // Reload button
        Container(
          height: 40,
          width: 40,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF14202E) : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isDark ? const Color(0xFF223242) : const Color(0xFFCBD5E1),
            ),
          ),
          child: IconButton(
            icon: const Icon(Icons.refresh_rounded, size: 18),
            tooltip: 'Refresh listings',
            color: const Color(0xFF007A85),
            onPressed: onRefresh,
          ),
        ),
      ],
    );
  }

  Widget _buildFilterChip(
    String label,
    String key,
    int count,
    bool isDark,
  ) {
    final isSelected = _selectedFilter == key;
    return InkWell(
      onTap: () => setState(() => _selectedFilter = key),
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF007A85)
              : (isDark ? const Color(0xFF14202E) : Colors.white),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF007A85)
                : (isDark ? const Color(0xFF223242) : const Color(0xFFE2E8F0)),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected
                    ? Colors.white
                    : (isDark ? Colors.white70 : const Color(0xFF475569)),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.25)
                    : const Color(0xFF007A85).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : const Color(0xFF007A85),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWebHostelsGrid(
    BuildContext context,
    List<HostelModel> hostels,
    bool isDark,
    HostelController hostelCtrl,
  ) {
    if (hostels.isEmpty) {
      return _buildWebEmptyState(isDark);
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 380,
        mainAxisExtent: 395,
        crossAxisSpacing: 20,
        mainAxisSpacing: 20,
      ),
      itemCount: hostels.length,
      itemBuilder: (ctx, i) {
        final hostel = hostels[i];
        return _WebHostelCard(
          hostel: hostel,
          hostelCtrl: hostelCtrl,
          isDark: isDark,
          onDelete: () => _confirmDelete(context, hostel, hostelCtrl),
        );
      },
    );
  }

  Widget _buildWebEmptyState(bool isDark) {
    final hasFilterOrQuery =
        _searchCtrl.text.isNotEmpty || _selectedFilter != 'all';

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 60),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: const Color(0xFF007A85).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.home_work_outlined,
                size: 48,
                color: Color(0xFF007A85),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              hasFilterOrQuery
                  ? 'No matching properties found'
                  : 'No properties listed yet',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : const Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              hasFilterOrQuery
                  ? 'Try adjusting your search query or status filter.'
                  : 'Add your hostel to start receiving student bookings.',
              style: TextStyle(
                fontSize: 13.5,
                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 18),
            if (hasFilterOrQuery)
              OutlinedButton.icon(
                onPressed: () {
                  _searchCtrl.clear();
                  _selectedFilter = 'all';
                  setState(() {});
                },
                icon: const Icon(Icons.clear_all_rounded, size: 16),
                label: const Text('Clear Filters'),
              )
            else
              ElevatedButton.icon(
                onPressed: () => Get.toNamed(AppRoutes.addHostel),
                icon: const Icon(Icons.add, color: Colors.white, size: 18),
                label: const Text(
                  'Add Your First Hostel',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF007A85),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // MOBILE REDESIGN: 100% Unchanged for Mobile App
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildMobileLayout(BuildContext context) {
    final AuthController authCtrl = Get.find<AuthController>();
    final HostelController hostelCtrl = Get.find<HostelController>();
    final BookingController bookingCtrl = Get.put(BookingController());
    final NotificationController? notifCtrl =
        Get.isRegistered<NotificationController>()
            ? Get.find<NotificationController>()
            : null;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF111827) : const Color(0xFFF7FAFB),

      // ── FAB to add new hostel ──────────────────────────────────────────────
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Get.toNamed(AppRoutes.addHostel),
        icon: const Icon(Icons.add_home_work_rounded,
            color: Colors.white, size: 20),
        label: const Text(
          'Add Hostel',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF007A85),
      ),

      body: RefreshIndicator(
        onRefresh: () async => hostelCtrl.loadOwnerHostels(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── 1. Top Curved Hero Header ─────────────────────────────────
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF00585E), Color(0xFF007A85)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(28),
                    bottomRight: Radius.circular(28),
                  ),
                ),
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
                    child: Row(
                      children: [
                        // Profile Avatar
                        Obx(() {
                          final user = authCtrl.currentUser.value;
                          final img = user?.profileImage;
                          return Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                              color: Colors.white,
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: (img != null && img.isNotEmpty)
                                ? CachedNetworkImage(
                                    imageUrl: img,
                                    fit: BoxFit.cover,
                                    placeholder: (_, __) => const Center(
                                      child: SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2),
                                      ),
                                    ),
                                    errorWidget: (_, __, ___) => const Icon(
                                      Icons.person,
                                      color: Color(0xFF007A85),
                                      size: 34,
                                    ),
                                  )
                                : const Icon(
                                    Icons.person,
                                    color: Color(0xFF007A85),
                                    size: 34,
                                  ),
                          );
                        }),
                        const SizedBox(width: 14),

                        // Name & Owner Dashboard title
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Obx(() => Text(
                                    authCtrl.currentUser.value?.name ?? 'Owner',
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      color: Colors.white70,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  )),
                              const SizedBox(height: 2),
                              const Text(
                                'Owner Dashboard',
                                style: TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  letterSpacing: -0.3,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Notification bell with unread badge
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            IconButton(
                              icon: const Icon(
                                Icons.notifications_none_rounded,
                                color: Colors.white,
                                size: 28,
                              ),
                              onPressed: () =>
                                  Get.toNamed(AppRoutes.notifications),
                            ),
                            Positioned(
                              top: 8,
                              right: 8,
                              child: Obx(() {
                                final unread =
                                    notifCtrl?.unreadCount.value ?? 0;
                                return unread > 0
                                    ? Container(
                                        width: 9,
                                        height: 9,
                                        decoration: const BoxDecoration(
                                          color: Color(0xFFEF4444),
                                          shape: BoxShape.circle,
                                        ),
                                      )
                                    : const SizedBox.shrink();
                              }),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // ── 2. Top Stats Row (3 Side-by-Side Cards) ────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Obx(() {
                  final totalListings = hostelCtrl.ownerHostels.length;
                  final pendingBookings = bookingCtrl.pendingBookingsCount;
                  final approvedListings = hostelCtrl.ownerHostels
                      .where((h) => h.status == AppConstants.statusApproved)
                      .length;

                  return Row(
                    children: [
                      // Card 1: Total Listings
                      Expanded(
                        child: _OwnerStatsCard(
                          title: 'Total Listings',
                          count: '$totalListings',
                          icon: Icons.home_rounded,
                          iconColor: const Color(0xFF007882),
                          bgColor: const Color(0xFFE8F6FC),
                          borderColor: const Color(0xFFD0ECFB),
                          watermarkIcon: Icons.home_rounded,
                        ),
                      ),
                      const SizedBox(width: 10),

                      // Card 2: Pending Bookings (tappable to jump to Bookings tab)
                      Expanded(
                        child: GestureDetector(
                          onTap: () => widget.onNavigateTab?.call(1),
                          child: _OwnerStatsCard(
                            title: 'Pending\nBookings',
                            count: '$pendingBookings',
                            icon: Icons.access_time_rounded,
                            iconColor: const Color(0xFFEA580C),
                            bgColor: const Color(0xFFFFF4EB),
                            borderColor: const Color(0xFFFFE3D1),
                            watermarkIcon: Icons.calendar_month_rounded,
                            countColor: const Color(0xFFEA580C),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),

                      // Card 3: Approved
                      Expanded(
                        child: _OwnerStatsCard(
                          title: 'Approved',
                          count: '$approvedListings',
                          icon: Icons.check_circle_outline_rounded,
                          iconColor: const Color(0xFF059669),
                          bgColor: const Color(0xFFEAF8F1),
                          borderColor: const Color(0xFFD1F2E2),
                          watermarkIcon: Icons.check_circle_rounded,
                          countColor: const Color(0xFF059669),
                        ),
                      ),
                    ],
                  );
                }),
              ),

              const SizedBox(height: 22),

              // ── 3. Section Title ("My Listings" + "View All ->") ──────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 4.5,
                          height: 20,
                          decoration: BoxDecoration(
                            color: const Color(0xFF007A85),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'My Listings',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F172A),
                            letterSpacing: -0.3,
                          ),
                        ),
                      ],
                    ),
                    InkWell(
                      onTap: () => hostelCtrl.loadOwnerHostels(),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2F4F5),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'View All',
                              style: TextStyle(
                                color: Color(0xFF007A85),
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(width: 4),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 14,
                              color: Color(0xFF007A85),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // ── 4. Listings List ──────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Obx(() {
                  if (hostelCtrl.ownerHostels.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 40),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: const Color(0xFF007A85).withOpacity(0.1),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.home_work_outlined,
                                size: 54,
                                color: Color(0xFF007A85),
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'No listings yet.',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF334155),
                              ),
                            ),
                            const SizedBox(height: 8),
                            ElevatedButton.icon(
                              onPressed: () =>
                                  Get.toNamed(AppRoutes.addHostel),
                              icon: const Icon(Icons.add, color: Colors.white),
                              label: const Text(
                                'Add Your First Hostel',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF007A85),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    shrinkWrap: true,
                    itemCount: hostelCtrl.ownerHostels.length,
                    itemBuilder: (_, i) {
                      return _OwnerHostelCard(
                        hostel: hostelCtrl.ownerHostels[i],
                        hostelCtrl: hostelCtrl,
                      );
                    },
                  );
                }),
              ),

              // Spacer for FAB clearance
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Shared Delete Confirmation Dialog ──────────────────────────────────────
void _confirmDelete(
  BuildContext ctx,
  HostelModel hostel,
  HostelController hostelCtrl,
) {
  showDialog(
    context: ctx,
    builder: (_) => AlertDialog(
      title: const Text('Delete Listing'),
      content: Text('Delete "${hostel.name}"? This cannot be undone.'),
      actions: [
        TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
        TextButton(
          onPressed: () {
            Get.back();
            hostelCtrl.deleteHostel(hostel.id);
          },
          style: TextButton.styleFrom(foregroundColor: AppColors.error),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
}

// ── Web Hostel Card (Multi-column responsive grid card) ────────────────────
class _WebHostelCard extends StatelessWidget {
  final HostelModel hostel;
  final HostelController hostelCtrl;
  final bool isDark;
  final VoidCallback onDelete;

  const _WebHostelCard({
    required this.hostel,
    required this.hostelCtrl,
    required this.isDark,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isPending = hostel.status == AppConstants.statusPending;
    final cardBg = isDark ? const Color(0xFF14202E) : Colors.white;
    final borderColor =
        isDark ? const Color(0xFF223242) : const Color(0xFFE2E8F0);
    final textPrimary = isDark ? Colors.white : const Color(0xFF0F172A);
    final textSecondary =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Get.toNamed(
          AppRoutes.ownerHostelDetail,
          arguments: hostel,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Image with status & availability overlays ───────────────────
            Stack(
              children: [
                SizedBox(
                  height: 165,
                  width: double.infinity,
                  child: hostel.images.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: hostel.images.first,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(
                            color: isDark
                                ? const Color(0xFF1E2D3D)
                                : const Color(0xFFF1F5F9),
                            child: const Center(
                              child: SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                            ),
                          ),
                          errorWidget: (_, __, ___) => Container(
                            color: isDark
                                ? const Color(0xFF1E2D3D)
                                : const Color(0xFFF1F5F9),
                            child: const Icon(
                              Icons.home_work_outlined,
                              size: 40,
                              color: Colors.grey,
                            ),
                          ),
                        )
                      : Container(
                          color: isDark
                              ? const Color(0xFF1E2D3D)
                              : const Color(0xFFF1F5F9),
                          child: const Icon(
                            Icons.home_work_outlined,
                            size: 40,
                            color: Colors.grey,
                          ),
                        ),
                ),

                // Top Left: Availability Pill
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: hostel.isAvailable
                          ? const Color(0xE6059669)
                          : const Color(0xE6475569),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          hostel.isAvailable
                              ? Icons.check_circle_rounded
                              : Icons.pause_circle_rounded,
                          size: 12,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          hostel.isAvailable ? 'Available' : 'Unavailable',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Top Right: Status Pill
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: isPending
                          ? const Color(0xE67C2D12)
                          : const Color(0xE6064E3B),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isPending
                            ? const Color(0xFFFBBF24).withValues(alpha: 0.5)
                            : const Color(0xFF34D399).withValues(alpha: 0.5),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isPending
                              ? Icons.access_time_rounded
                              : Icons.verified_rounded,
                          size: 12,
                          color: isPending
                              ? const Color(0xFFFBBF24)
                              : const Color(0xFF34D399),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isPending ? 'Pending Approval' : 'Approved',
                          style: TextStyle(
                            color: isPending
                                ? const Color(0xFFFBBF24)
                                : const Color(0xFF34D399),
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Bottom Left Price Overlay
                Positioned(
                  bottom: 8,
                  left: 10,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'PKR ${hostel.rentPerMonth.toStringAsFixed(0)}/mo',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // ── Card Body Details ───────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Text(
                    hostel.name,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),

                  // City & specs
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on,
                        size: 14,
                        color: Color(0xFF007A85),
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          '${hostel.city} · ${hostel.genderPreference} · ${hostel.roomType}',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),

                  // Rooms availability
                  Row(
                    children: [
                      Icon(
                        Icons.king_bed_outlined,
                        size: 14,
                        color: textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${hostel.availableRooms}/${hostel.totalRooms} rooms available',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: textSecondary,
                        ),
                      ),
                    ],
                  ),

                  if (isPending) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEA580C).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color:
                              const Color(0xFFEA580C).withValues(alpha: 0.25),
                        ),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.info_outline_rounded,
                              size: 13, color: Color(0xFFEA580C)),
                          SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              'Awaiting admin verification',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFFEA580C),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 12),
                  Divider(
                    height: 1,
                    color: isDark
                        ? const Color(0xFF223242)
                        : const Color(0xFFE2E8F0),
                  ),
                  const SizedBox(height: 10),

                  // ── Actions Row ───────────────────────────────────────────
                  Row(
                    children: [
                      // View details button
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Get.toNamed(
                            AppRoutes.ownerHostelDetail,
                            arguments: hostel,
                          ),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            side: BorderSide(
                              color: isDark
                                  ? const Color(0xFF334A5E)
                                  : const Color(0xFFCBD5E1),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text(
                            'Manage',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),

                      // Edit button
                      IconButton(
                        tooltip: 'Edit Hostel',
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        color: const Color(0xFF007A85),
                        onPressed: () => Get.toNamed(
                          AppRoutes.editHostel,
                          arguments: hostel,
                        ),
                        padding: const EdgeInsets.all(6),
                        constraints: const BoxConstraints(),
                      ),
                      const SizedBox(width: 4),

                      // Delete button
                      IconButton(
                        tooltip: 'Delete Listing',
                        icon: const Icon(Icons.delete_outline_rounded, size: 18),
                        color: const Color(0xFFDC2626),
                        onPressed: onDelete,
                        padding: const EdgeInsets.all(6),
                        constraints: const BoxConstraints(),
                      ),
                      const SizedBox(width: 4),

                      // Availability toggle
                      Tooltip(
                        message: hostel.isAvailable
                            ? 'Listing is active (toggle off)'
                            : 'Listing is inactive (toggle on)',
                        child: Switch(
                          value: hostel.isAvailable,
                          activeColor: const Color(0xFF007A85),
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          onChanged: (val) => hostelCtrl.updateHostel(
                            hostel.id,
                            {'isAvailable': val},
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Web Metric Card ────────────────────────────────────────────────────────
class _WebMetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final VoidCallback? onTap;

  const _WebMetricCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF14202E) : Colors.white;
    final borderColor =
        isDark ? const Color(0xFF223242) : const Color(0xFFE2E8F0);

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: iconBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(icon, color: iconColor, size: 18),
                    ),
                    if (onTap != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: iconColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Review',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: iconColor,
                              ),
                            ),
                            const SizedBox(width: 2),
                            Icon(Icons.arrow_forward_rounded,
                                size: 11, color: iconColor),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white70 : const Color(0xFF475569),
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF94A3B8),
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

// ── Mobile Stats card matching mockup ──────────────────────────────────────
class _OwnerStatsCard extends StatelessWidget {
  final String title;
  final String count;
  final IconData icon;
  final Color iconColor;
  final Color bgColor;
  final Color borderColor;
  final IconData watermarkIcon;
  final Color? countColor;

  const _OwnerStatsCard({
    required this.title,
    required this.count,
    required this.icon,
    required this.iconColor,
    required this.bgColor,
    required this.borderColor,
    required this.watermarkIcon,
    this.countColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 82,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Subtle Watermark in bottom-right corner
          Positioned(
            right: -8,
            bottom: -8,
            child: Icon(
              watermarkIcon,
              size: 52,
              color: iconColor.withOpacity(0.12),
            ),
          ),
          // Content
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(icon, color: iconColor, size: 24),
                    const SizedBox(width: 8),
                    Text(
                      count,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: countColor ?? const Color(0xFF1E293B),
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF475569),
                    height: 1.15,
                  ),
                  maxLines: 2,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Mobile Owner's hostel management card ──────────────────────────────────
class _OwnerHostelCard extends StatelessWidget {
  final HostelModel hostel;
  final HostelController hostelCtrl;

  const _OwnerHostelCard({required this.hostel, required this.hostelCtrl});

  @override
  Widget build(BuildContext context) {
    final isPending = hostel.status == AppConstants.statusPending;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFEEF2F6), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Get.toNamed(
          AppRoutes.ownerHostelDetail,
          arguments: hostel,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Hostel image thumbnail with status badge overlay ────────────
            Stack(
              children: [
                if (hostel.images.isNotEmpty)
                  CachedNetworkImage(
                    imageUrl: hostel.images[0],
                    height: 155,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(
                      height: 155,
                      color: const Color(0xFFF1F5F9),
                      child: const Center(
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    ),
                    errorWidget: (_, __, ___) => Container(
                      height: 155,
                      color: const Color(0xFFF1F5F9),
                      child: const Icon(
                        Icons.home_work_outlined,
                        size: 48,
                        color: Colors.grey,
                      ),
                    ),
                  )
                else
                  Container(
                    height: 155,
                    width: double.infinity,
                    color: const Color(0xFFF1F5F9),
                    child: const Icon(
                      Icons.home_work_outlined,
                      size: 48,
                      color: Colors.grey,
                    ),
                  ),

                // Top-right status pill badge (e.g. "Pending" with clock or "Approved")
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: isPending
                          ? const Color(0xD91F2937)
                          : const Color(0xD9064E3B),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isPending
                              ? Icons.access_time_rounded
                              : Icons.check_circle_rounded,
                          size: 13,
                          color: isPending
                              ? const Color(0xFFFBBF24)
                              : const Color(0xFF34D399),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isPending ? 'Pending' : 'Approved',
                          style: TextStyle(
                            color: isPending
                                ? const Color(0xFFFBBF24)
                                : const Color(0xFF34D399),
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // ── Card Details ────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Light teal rounded bed icon container
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2F4F5),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.bed_rounded,
                          color: Color(0xFF007A85),
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              hostel.name,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(
                                  Icons.location_on,
                                  size: 15,
                                  color: Color(0xFF64748B),
                                ),
                                const SizedBox(width: 3),
                                Expanded(
                                  child: Text(
                                    '${hostel.city} · PKR ${hostel.rentPerMonth.toStringAsFixed(0)}/mo',
                                    style: const TextStyle(
                                      color: Color(0xFF64748B),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                const Icon(
                                  Icons.king_bed_outlined,
                                  size: 15,
                                  color: Color(0xFF64748B),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${hostel.availableRooms}/${hostel.totalRooms} rooms available',
                                  style: const TextStyle(
                                    color: Color(0xFF64748B),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  // Awaiting approval notice (if pending)
                  if (isPending) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF3E8),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.error_rounded,
                            size: 16,
                            color: Color(0xFFEA580C),
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Awaiting admin approval',
                            style: TextStyle(
                              color: Color(0xFFC2410C),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 12),

                  // ── Actions Row: [ Edit ] | [ Delete ]  (Toggle Switch) ───
                  Row(
                    children: [
                      // Edit button
                      Expanded(
                        child: InkWell(
                          onTap: () => Get.toNamed(
                            AppRoutes.editHostel,
                            arguments: hostel,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            height: 38,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: const Color(0xFF007A85),
                                width: 1.5,
                              ),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.edit_outlined,
                                  size: 16,
                                  color: Color(0xFF007A85),
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'Edit',
                                  style: TextStyle(
                                    color: Color(0xFF007A85),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // Vertical divider
                      Container(
                        height: 20,
                        width: 1,
                        color: const Color(0xFFE2E8F0),
                        margin: const EdgeInsets.symmetric(horizontal: 10),
                      ),

                      // Delete button
                      Expanded(
                        child: InkWell(
                          onTap: () =>
                              _confirmDelete(context, hostel, hostelCtrl),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            height: 38,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: const Color(0xFFFCA5A5),
                                width: 1,
                              ),
                              color: const Color(0xFFFFF5F5),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.delete_rounded,
                                  size: 16,
                                  color: Color(0xFFDC2626),
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'Delete',
                                  style: TextStyle(
                                    color: Color(0xFFDC2626),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(width: 12),

                      // Availability Capsule Toggle Switch
                      GestureDetector(
                        onTap: () => hostelCtrl.updateHostel(
                          hostel.id,
                          {'isAvailable': !hostel.isAvailable},
                        ),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 48,
                          height: 28,
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(15),
                            color: hostel.isAvailable
                                ? const Color(0xFF22C55E)
                                : const Color(0xFFCBD5E1),
                          ),
                          child: AnimatedAlign(
                            duration: const Duration(milliseconds: 200),
                            alignment: hostel.isAvailable
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              width: 22,
                              height: 22,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black12,
                                    blurRadius: 4,
                                    offset: Offset(0, 1),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
