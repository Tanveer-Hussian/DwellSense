// lib/views/owner/OwnerBookingsScreen.dart
// ─────────────────────────────────────────────────────────────────────────────
// FR-5.2: Owner accepts or rejects booking requests.
// FR-5.5: Owner views booking history.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:fyp/controllers/BookingController.dart';
import 'package:fyp/models/BookingModel.dart';
import 'package:fyp/utils/AppColors.dart';
import 'package:fyp/utils/AppConstants.dart';
import 'package:fyp/utils/Responsive.dart';
import 'package:fyp/views/shared Widgets/StatusChip.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class OwnerBookingsScreen extends StatelessWidget {
  final bool isTab;
  const OwnerBookingsScreen({super.key, this.isTab = false});

  @override
  Widget build(BuildContext context) {
    if (kIsWeb && Responsive.isWide(context)) {
      return _OwnerBookingsWebView(isTab: isTab);
    }
    return _OwnerBookingsMobileView(isTab: isTab);
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// ── MODERN WEB BOOKINGS EXPERIENCE (WEB / DESKTOP ONLY) ──────────────────────
// ═════════════════════════════════════════════════════════════════════════════

class _OwnerBookingsWebView extends StatefulWidget {
  final bool isTab;
  const _OwnerBookingsWebView({required this.isTab});

  @override
  State<_OwnerBookingsWebView> createState() => _OwnerBookingsWebViewState();
}

class _OwnerBookingsWebViewState extends State<_OwnerBookingsWebView> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _selectedFilter = 'all'; // 'all' | 'pending' | 'confirmed' | 'cancelled'
  final BookingController _ctrl = Get.find<BookingController>();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final webBg = isDark ? const Color(0xFF0F171E) : const Color(0xFFF6F8FA);

    return Container(
      color: webBg,
      child: RefreshIndicator(
        onRefresh: () async {
          // Triggers reload if available
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Obx(() {
                final all = _ctrl.myBookings;
                final pending = all
                    .where((b) => b.status == AppConstants.bookingPending)
                    .toList();
                final confirmed = all
                    .where((b) => b.status == AppConstants.bookingConfirmed)
                    .toList();
                final cancelled = all
                    .where((b) =>
                        b.status == AppConstants.bookingRejected ||
                        b.status == AppConstants.bookingCancelled)
                    .toList();

                // Calculate confirmed revenue
                double confirmedRevenue = 0;
                for (final b in confirmed) {
                  confirmedRevenue += b.totalAmount;
                }

                // Filter bookings by search and status
                final query = _searchCtrl.text.toLowerCase().trim();
                final filtered = all.where((b) {
                  final matchesSearch = query.isEmpty ||
                      b.studentName.toLowerCase().contains(query) ||
                      b.studentEmail.toLowerCase().contains(query) ||
                      b.hostelName.toLowerCase().contains(query) ||
                      (b.roomNumber != null &&
                          b.roomNumber!.toLowerCase().contains(query));

                  if (!matchesSearch) return false;

                  if (_selectedFilter == 'pending') {
                    return b.status == AppConstants.bookingPending;
                  } else if (_selectedFilter == 'confirmed') {
                    return b.status == AppConstants.bookingConfirmed;
                  } else if (_selectedFilter == 'cancelled') {
                    return b.status == AppConstants.bookingRejected ||
                        b.status == AppConstants.bookingCancelled;
                  }
                  return true;
                }).toList();

                // Sort: pending first, then by createdAt desc
                filtered.sort((a, b) {
                  if (a.status == AppConstants.bookingPending &&
                      b.status != AppConstants.bookingPending) {
                    return -1;
                  }
                  if (b.status == AppConstants.bookingPending &&
                      a.status != AppConstants.bookingPending) {
                    return 1;
                  }
                  return b.createdAt.compareTo(a.createdAt);
                });

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── 1. Page Header ─────────────────────────────────────
                    _buildHeader(context, isDark, all.length),
                    const SizedBox(height: 24),

                    // ── 2. KPI Metrics Row ─────────────────────────────────
                    _buildMetricsRow(
                      context,
                      isDark: isDark,
                      total: all.length,
                      pending: pending.length,
                      confirmed: confirmed.length,
                      revenue: confirmedRevenue,
                    ),
                    const SizedBox(height: 24),

                    // ── 3. Search & Filter Bar ─────────────────────────────
                    _buildFilterToolbar(
                      context,
                      isDark: isDark,
                      totalCount: all.length,
                      pendingCount: pending.length,
                      confirmedCount: confirmed.length,
                      cancelledCount: cancelled.length,
                    ),
                    const SizedBox(height: 20),

                    // ── 4. Bookings List ───────────────────────────────────
                    if (filtered.isEmpty)
                      _buildEmptyState(isDark)
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 14),
                        itemBuilder: (context, i) {
                          return _WebHostelBookingCard(
                            booking: filtered[i],
                            isDark: isDark,
                            ctrl: _ctrl,
                          );
                        },
                      ),
                  ],
                );
              }),
            ),
          ),
        ),
      ),
    );
  }

  // ── Header Widget (Teal Hero Banner matching Dashboard) ───────────────────
  Widget _buildHeader(BuildContext context, bool isDark, int totalCount) {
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
            color: const Color(0xFF004D56).withOpacity(0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withOpacity(0.3),
                width: 1.5,
              ),
            ),
            child: const Icon(
              Icons.book_online_rounded,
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
                    const Text(
                      'Bookings & Tenant Requests',
                      style: TextStyle(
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
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'Reservations',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  'Review student applications, manage room allocations, and track rental history.',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: Colors.white.withOpacity(0.85),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── 4 KPI Metric Cards ─────────────────────────────────────────────────────
  Widget _buildMetricsRow(
    BuildContext context, {
    required bool isDark,
    required int total,
    required int pending,
    required int confirmed,
    required double revenue,
  }) {
    return LayoutBuilder(builder: (context, constraints) {
      final isCompact = constraints.maxWidth < 900;
      final cardWidth = isCompact
          ? (constraints.maxWidth - 12) / 2
          : (constraints.maxWidth - 48) / 4;

      return Wrap(
        spacing: 16,
        runSpacing: 16,
        children: [
          SizedBox(
            width: cardWidth,
            child: _buildMetricCard(
              title: 'Total Requests',
              value: '$total',
              subtitle: 'All time bookings',
              icon: Icons.receipt_long_rounded,
              color: const Color(0xFF007A85),
              isDark: isDark,
            ),
          ),
          SizedBox(
            width: cardWidth,
            child: _buildMetricCard(
              title: 'Pending Action',
              value: '$pending',
              subtitle: pending > 0 ? 'Requires your approval' : 'All caught up',
              icon: Icons.hourglass_top_rounded,
              color: const Color(0xFFD97706),
              isDark: isDark,
              badgeText: pending > 0 ? 'Action Needed' : null,
              onTap: () => setState(() => _selectedFilter = 'pending'),
            ),
          ),
          SizedBox(
            width: cardWidth,
            child: _buildMetricCard(
              title: 'Confirmed Tenants',
              value: '$confirmed',
              subtitle: 'Active reservations',
              icon: Icons.verified_user_rounded,
              color: const Color(0xFF059669),
              isDark: isDark,
              onTap: () => setState(() => _selectedFilter = 'confirmed'),
            ),
          ),
          SizedBox(
            width: cardWidth,
            child: _buildMetricCard(
              title: 'Booking Value',
              value: 'PKR ${NumberFormat('#,###').format(revenue)}',
              subtitle: 'Confirmed stays',
              icon: Icons.payments_rounded,
              color: const Color(0xFF2563EB),
              isDark: isDark,
            ),
          ),
        ],
      );
    });
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
    required bool isDark,
    String? badgeText,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF19222C) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark ? const Color(0xFF263340) : const Color(0xFFE2E8F0),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.15 : 0.03),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(7.5),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: color, size: 18),
                ),
                if (badgeText != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      badgeText,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 19,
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
                color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
              ),
            ),
            const SizedBox(height: 1),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 11,
                color: isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Filter & Search Toolbar ────────────────────────────────────────────────
  Widget _buildFilterToolbar(
    BuildContext context, {
    required bool isDark,
    required int totalCount,
    required int pendingCount,
    required int confirmedCount,
    required int cancelledCount,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF19222C) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF263340) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 12,
        children: [
          // Search box
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380, minWidth: 260),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              style: TextStyle(
                fontSize: 13.5,
                color: isDark ? Colors.white : const Color(0xFF1E293B),
              ),
              decoration: InputDecoration(
                hintText: 'Search by student, email, hostel...',
                hintStyle: TextStyle(
                  fontSize: 13,
                  color: isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  size: 20,
                  color: isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
                ),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() {});
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                filled: true,
                fillColor: isDark ? const Color(0xFF0F171E) : const Color(0xFFF8FAFC),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(
                    color: isDark ? const Color(0xFF263340) : const Color(0xFFE2E8F0),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(
                    color: isDark ? const Color(0xFF263340) : const Color(0xFFE2E8F0),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFF007A85), width: 1.5),
                ),
              ),
            ),
          ),

          // Filter chips
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildFilterChip('all', 'All ($totalCount)', isDark),
              _buildFilterChip('pending', 'Pending ($pendingCount)', isDark,
                  alert: pendingCount > 0),
              _buildFilterChip('confirmed', 'Confirmed ($confirmedCount)', isDark),
              _buildFilterChip('cancelled', 'Cancelled ($cancelledCount)', isDark),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String key, String label, bool isDark, {bool alert = false}) {
    final isSelected = _selectedFilter == key;
    return InkWell(
      onTap: () => setState(() => _selectedFilter = key),
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF007A85)
              : (isDark ? const Color(0xFF0F171E) : const Color(0xFFF1F5F9)),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF007A85)
                : (isDark ? const Color(0xFF263340) : const Color(0xFFE2E8F0)),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (alert) ...[
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: Color(0xFFD97706),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected
                    ? Colors.white
                    : (isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Empty State ────────────────────────────────────────────────────────────
  Widget _buildEmptyState(bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 24),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF19222C) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF263340) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFF007A85).withOpacity(0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.inbox_outlined,
              size: 44,
              color: Color(0xFF007A85),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'No Booking Requests Found',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : const Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _searchCtrl.text.isNotEmpty
                ? 'No bookings match your current search query.'
                : 'There are no bookings under the selected filter.',
            style: TextStyle(
              fontSize: 13,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// ── WEB HOSTEL BOOKING CARD ──────────────────────────────────────────────────
// ═════════════════════════════════════════════════════════════════════════════

class _WebHostelBookingCard extends StatelessWidget {
  final BookingModel booking;
  final bool isDark;
  final BookingController ctrl;

  const _WebHostelBookingCard({
    required this.booking,
    required this.isDark,
    required this.ctrl,
  });

  Color _avatarColor(String name) {
    const colors = [
      Color(0xFF007A85),
      Color(0xFF2563EB),
      Color(0xFF7C3AED),
      Color(0xFFD97706),
      Color(0xFF059669),
      Color(0xFFDB2777),
    ];
    if (name.isEmpty) return colors[0];
    return colors[name.codeUnitAt(0) % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    final avatarColor = _avatarColor(booking.studentName);
    final stayDuration =
        booking.checkOutDate.difference(booking.checkInDate).inDays;
    final isPending = booking.status == AppConstants.bookingPending;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF19222C) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isPending
              ? const Color(0xFFD97706).withOpacity(0.4)
              : (isDark ? const Color(0xFF263340) : const Color(0xFFE2E8F0)),
          width: isPending ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.15 : 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header: Student Info + Status Chips ──────────────────────────
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: avatarColor.withOpacity(0.18),
                  child: Text(
                    booking.studentName.isNotEmpty
                        ? booking.studentName[0].toUpperCase()
                        : 'S',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: avatarColor,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              booking.studentName,
                              style: TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : const Color(0xFF0F172A),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (booking.isPaid)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFF059669).withOpacity(0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.check_circle_rounded,
                                      size: 11, color: Color(0xFF059669)),
                                  SizedBox(width: 3),
                                  Text(
                                    'Paid',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF059669),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Icon(
                            Icons.email_outlined,
                            size: 13,
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : const Color(0xFF64748B),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            booking.studentEmail,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: isDark
                                  ? const Color(0xFF94A3B8)
                                  : const Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Icon(
                            Icons.access_time_rounded,
                            size: 13,
                            color: isDark
                                ? const Color(0xFF64748B)
                                : const Color(0xFF94A3B8),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Booked ${DateFormat('MMM dd, yyyy').format(booking.createdAt)}',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: isDark
                                  ? const Color(0xFF64748B)
                                  : const Color(0xFF94A3B8),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                StatusChip(status: booking.status),
              ],
            ),
          ),

          // ── Divider ──────────────────────────────────────────────────────
          Divider(
            height: 1,
            color: isDark ? const Color(0xFF263340) : const Color(0xFFF1F5F9),
          ),

          // ── Details Grid (Hostel, Stay Dates, Total) ──────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: LayoutBuilder(builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 650;
              final colWidth = isNarrow
                  ? constraints.maxWidth
                  : (constraints.maxWidth - 32) / 3;

              return Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  // Col 1: Hostel & Room
                  SizedBox(
                    width: colWidth,
                    child: _buildDetailTile(
                      icon: Icons.apartment_rounded,
                      title: 'Hostel & Room',
                      primaryText: booking.hostelName,
                      secondaryText: booking.roomNumber != null
                          ? '${booking.roomNumber}${booking.bedNumber != null ? ' • ${booking.bedNumber}' : ''}'
                          : 'General Accommodation',
                      isDark: isDark,
                    ),
                  ),

                  // Col 2: Check-in / Check-out
                  SizedBox(
                    width: colWidth,
                    child: _buildDetailTile(
                      icon: Icons.date_range_rounded,
                      title: 'Stay Duration ($stayDuration Days)',
                      primaryText:
                          '${DateFormat('MMM dd, yyyy').format(booking.checkInDate)} →',
                      secondaryText:
                          DateFormat('MMM dd, yyyy').format(booking.checkOutDate),
                      isDark: isDark,
                    ),
                  ),

                  // Col 3: Financial Details
                  SizedBox(
                    width: colWidth,
                    child: _buildDetailTile(
                      icon: Icons.account_balance_wallet_outlined,
                      title: 'Total Rental Price',
                      primaryText:
                          'PKR ${NumberFormat('#,###').format(booking.totalAmount)}',
                      secondaryText: booking.isPaid
                          ? 'Payment verified'
                          : 'Pending settlement',
                      isDark: isDark,
                      highlightPrimary: true,
                    ),
                  ),
                ],
              );
            }),
          ),

          // ── Optional Note Banner ─────────────────────────────────────────
          if (booking.ownerNote != null && booking.ownerNote!.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF0F171E)
                      : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFF263340)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded,
                        size: 16, color: Color(0xFF007A85)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Owner note: "${booking.ownerNote}"',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontStyle: FontStyle.italic,
                          color: isDark
                              ? const Color(0xFFCBD5E1)
                              : const Color(0xFF475569),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          // ── Action Bar for Pending Requests ──────────────────────────────
          if (isPending) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF131B23)
                    : const Color(0xFFF8FAFC),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                ),
                border: Border(
                  top: BorderSide(
                    color: isDark
                        ? const Color(0xFF263340)
                        : const Color(0xFFF1F5F9),
                  ),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _showWebResponseModal(
                      context,
                      booking: booking,
                      isAccepting: false,
                      ctrl: ctrl,
                      isDark: isDark,
                    ),
                    icon: const Icon(Icons.close_rounded, size: 16),
                    label: const Text('Reject Request'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: AppColors.error),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    onPressed: () => _showWebResponseModal(
                      context,
                      booking: booking,
                      isAccepting: true,
                      ctrl: ctrl,
                      isDark: isDark,
                    ),
                    icon: const Icon(Icons.check_rounded, size: 16),
                    label: const Text('Accept Booking'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF059669),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 22, vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDetailTile({
    required IconData icon,
    required String title,
    required String primaryText,
    required String secondaryText,
    required bool isDark,
    bool highlightPrimary = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFF007A85).withOpacity(0.08),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 18, color: const Color(0xFF007A85)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? const Color(0xFF64748B)
                      : const Color(0xFF94A3B8),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                primaryText,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: highlightPrimary
                      ? const Color(0xFF007A85)
                      : (isDark ? Colors.white : const Color(0xFF0F172A)),
                ),
              ),
              const SizedBox(height: 1),
              Text(
                secondaryText,
                style: TextStyle(
                  fontSize: 12,
                  color: isDark
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showWebResponseModal(
    BuildContext context, {
    required BookingModel booking,
    required bool isAccepting,
    required BookingController ctrl,
    required bool isDark,
  }) {
    final noteCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF19222C) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(
              isAccepting ? Icons.check_circle_rounded : Icons.cancel_rounded,
              color: isAccepting ? const Color(0xFF059669) : AppColors.error,
              size: 24,
            ),
            const SizedBox(width: 10),
            Text(
              isAccepting ? 'Accept Booking Request' : 'Reject Booking Request',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : const Color(0xFF0F172A),
              ),
            ),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isAccepting
                    ? 'Are you sure you want to accept ${booking.studentName}\'s booking for ${booking.hostelName}?'
                    : 'Are you sure you want to reject ${booking.studentName}\'s booking request?',
                style: TextStyle(
                  fontSize: 14,
                  color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: noteCtrl,
                maxLines: 3,
                style: TextStyle(
                  fontSize: 13.5,
                  color: isDark ? Colors.white : const Color(0xFF1E293B),
                ),
                decoration: InputDecoration(
                  labelText: isAccepting ? 'Welcome message (optional)' : 'Reason for rejection (optional)',
                  hintText: isAccepting
                      ? 'e.g. Room key can be collected from reception...'
                      : 'e.g. Selected room is currently under maintenance...',
                  filled: true,
                  fillColor: isDark ? const Color(0xFF0F171E) : const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(
                      color: isDark ? const Color(0xFF263340) : const Color(0xFFE2E8F0),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        actionsPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Get.back();
              ctrl.respondToBooking(
                booking,
                isAccepting
                    ? AppConstants.bookingConfirmed
                    : AppConstants.bookingRejected,
                note: noteCtrl.text.trim().isNotEmpty ? noteCtrl.text.trim() : null,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: isAccepting ? const Color(0xFF059669) : AppColors.error,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: Text(isAccepting ? 'Confirm Acceptance' : 'Reject Booking'),
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// ── MODERN MOBILE BOOKINGS EXPERIENCE (MOBILE APP ONLY) ───────────────────────
// ═════════════════════════════════════════════════════════════════════════════

class _OwnerBookingsMobileView extends StatefulWidget {
  final bool isTab;
  const _OwnerBookingsMobileView({required this.isTab});

  @override
  State<_OwnerBookingsMobileView> createState() => _OwnerBookingsMobileViewState();
}

class _OwnerBookingsMobileViewState extends State<_OwnerBookingsMobileView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final BookingController _ctrl = Get.find<BookingController>();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Color _avatarColor(String name) {
    const colors = [
      Color(0xFF007A85),
      Color(0xFF2563EB),
      Color(0xFF7C3AED),
      Color(0xFFD97706),
      Color(0xFF059669),
      Color(0xFFDB2777),
      Color(0xFF4B5563),
    ];
    if (name.isEmpty) return colors[0];
    return colors[name.codeUnitAt(0) % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF111827) : const Color(0xFFF8FAFC);

    return Scaffold(
      backgroundColor: bgColor,
      body: Obx(() {
        final all = _ctrl.myBookings;
        final pending = all
            .where((b) => b.status == AppConstants.bookingPending)
            .toList();
        final confirmed = all
            .where((b) => b.status == AppConstants.bookingConfirmed)
            .toList();

        return NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) {
            return [
              // ── Curved Teal Hero Header ─────────────────────────────────────
              SliverToBoxAdapter(
                child: Container(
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
                  padding: EdgeInsets.fromLTRB(
                    20,
                    MediaQuery.of(context).padding.top + 16,
                    20,
                    22,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (!widget.isTab) ...[
                            IconButton(
                              icon: const Icon(Icons.arrow_back, color: Colors.white),
                              onPressed: () => Navigator.of(context).maybePop(),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                            const SizedBox(width: 12),
                          ],
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Booking Requests',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Manage student reservations & approvals',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (pending.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF59E0B),
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.15),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.pending_actions_rounded,
                                      size: 13, color: Colors.white),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${pending.length} Action${pending.length > 1 ? 's' : ''}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // ── Modern Pill Tab Bar inside Header ───────────────────
                      Container(
                        height: 44,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: TabBar(
                          controller: _tabController,
                          indicator: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.1),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          indicatorSize: TabBarIndicatorSize.tab,
                          dividerColor: Colors.transparent,
                          labelColor: const Color(0xFF007A85),
                          unselectedLabelColor: Colors.white.withValues(alpha: 0.85),
                          labelStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                          unselectedLabelStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                          tabs: [
                            Tab(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Text('Pending'),
                                  if (pending.isNotEmpty) ...[
                                    const SizedBox(width: 5),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 1),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF59E0B),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '${pending.length}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            Tab(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Text('Confirmed'),
                                  if (confirmed.isNotEmpty) ...[
                                    const SizedBox(width: 5),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 1),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF10B981),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '${confirmed.length}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            Tab(
                              child: Text('All (${all.length})'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ];
          },
          body: TabBarView(
            controller: _tabController,
            children: [
              _MobileBookingListView(
                bookings: pending,
                showActions: true,
                emptyTitle: 'No Pending Requests',
                emptySubtitle:
                    'When students request a reservation, you will be able to review and accept or reject them right here.',
                ctrl: _ctrl,
                avatarColorBuilder: _avatarColor,
              ),
              _MobileBookingListView(
                bookings: confirmed,
                showActions: false,
                emptyTitle: 'No Confirmed Bookings',
                emptySubtitle:
                    'Bookings that you approve will appear here with active check-in details.',
                ctrl: _ctrl,
                avatarColorBuilder: _avatarColor,
              ),
              _MobileBookingListView(
                bookings: all,
                showActions: false,
                emptyTitle: 'No Bookings Found',
                emptySubtitle: 'Your complete booking history will be recorded here.',
                ctrl: _ctrl,
                avatarColorBuilder: _avatarColor,
              ),
            ],
          ),
        );
      }),
    );
  }
}

// ── Mobile Booking List View ──────────────────────────────────────────────────
class _MobileBookingListView extends StatelessWidget {
  final List<BookingModel> bookings;
  final bool showActions;
  final String emptyTitle;
  final String emptySubtitle;
  final BookingController ctrl;
  final Color Function(String) avatarColorBuilder;

  const _MobileBookingListView({
    required this.bookings,
    required this.showActions,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.ctrl,
    required this.avatarColorBuilder,
  });

  @override
  Widget build(BuildContext context) {
    if (bookings.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xFF007A85).withValues(alpha: 0.08),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.event_note_rounded,
                    size: 42,
                    color: Color(0xFF007A85),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  emptyTitle,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  emptySubtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF64748B),
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      itemCount: bookings.length,
      itemBuilder: (context, i) {
        final booking = bookings[i];
        final initial = booking.studentName.isNotEmpty
            ? booking.studentName[0].toUpperCase()
            : 'S';
        final isPending = booking.status == AppConstants.bookingPending;
        final avatarBg = avatarColorBuilder(booking.studentName);

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isPending
                  ? const Color(0xFFF59E0B).withValues(alpha: 0.35)
                  : const Color(0xFFE2E8F0),
              width: isPending ? 1.4 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: isPending
                    ? const Color(0xFFF59E0B).withValues(alpha: 0.06)
                    : Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top student row
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 23,
                      backgroundColor: avatarBg.withValues(alpha: 0.12),
                      child: Text(
                        initial,
                        style: TextStyle(
                          color: avatarBg,
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            booking.studentName,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            booking.studentEmail,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    StatusChip(status: booking.status),
                  ],
                ),
              ),

              const Divider(height: 1, color: Color(0xFFF1F5F9)),

              // Booking specifications grid
              Padding(
                padding: const EdgeInsets.all(14),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.apartment_rounded,
                              size: 16, color: Color(0xFF007A85)),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              booking.hostelName,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0F172A),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2.5),
                            decoration: BoxDecoration(
                              color: const Color(0xFF007A85).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'PKR ${booking.totalAmount.toStringAsFixed(0)}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF007A85),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _MobileDatePill(
                              label: 'Check-in',
                              date: booking.checkInDate,
                              icon: Icons.login_rounded,
                              color: const Color(0xFF2563EB),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _MobileDatePill(
                              label: 'Check-out',
                              date: booking.checkOutDate,
                              icon: Icons.logout_rounded,
                              color: const Color(0xFFF59E0B),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Action buttons (Only for pending requests)
              if (showActions && isPending) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                  child: Row(
                    children: [
                      // Reject Button
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () =>
                              _showMobileResponseDialog(context, booking, false, ctrl),
                          icon: const Icon(Icons.close_rounded,
                              size: 16, color: Color(0xFFDC2626)),
                          label: const Text(
                            'Reject',
                            style: TextStyle(
                              color: Color(0xFFDC2626),
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: const Color(0xFFFEE2E2).withValues(alpha: 0.3),
                            side: const BorderSide(color: Color(0xFFFCA5A5)),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Accept Button
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () =>
                              _showMobileResponseDialog(context, booking, true, ctrl),
                          icon: const Icon(Icons.check_rounded,
                              size: 16, color: Colors.white),
                          label: const Text(
                            'Accept',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF007A85),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  // ── Mobile Responsive Confirmation Dialog ─────────────────────────────────
  void _showMobileResponseDialog(
    BuildContext ctx,
    BookingModel booking,
    bool isAccepting,
    BookingController ctrl,
  ) {
    final noteCtrl = TextEditingController();

    showDialog(
      context: ctx,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
        actionsPadding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: (isAccepting ? const Color(0xFF007A85) : const Color(0xFFDC2626))
                    .withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isAccepting ? Icons.check_circle_rounded : Icons.cancel_rounded,
                color: isAccepting ? const Color(0xFF007A85) : const Color(0xFFDC2626),
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isAccepting ? 'Accept Booking' : 'Reject Booking',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isAccepting
                  ? 'Confirm booking request from ${booking.studentName}?'
                  : 'Are you sure you want to decline booking for ${booking.studentName}?',
              style: const TextStyle(fontSize: 14, color: Color(0xFF475569)),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: noteCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: isAccepting
                    ? 'Optional: Welcome note or room info...'
                    : 'Optional: Reason for declining...',
                hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                contentPadding: const EdgeInsets.all(12),
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
              ),
              style: const TextStyle(fontSize: 13),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Cancel', style: TextStyle(color: Color(0xFF64748B))),
          ),
          ElevatedButton(
            onPressed: () {
              Get.back();
              ctrl.respondToBooking(
                booking,
                isAccepting
                    ? AppConstants.bookingConfirmed
                    : AppConstants.bookingRejected,
                note: noteCtrl.text.isNotEmpty ? noteCtrl.text : null,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: isAccepting ? const Color(0xFF007A85) : const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              elevation: 0,
            ),
            child: Text(isAccepting ? 'Confirm' : 'Reject'),
          ),
        ],
      ),
    );
  }
}

// ── Mobile Date Pill ──────────────────────────────────────────────────────────
class _MobileDatePill extends StatelessWidget {
  final String label;
  final DateTime date;
  final IconData icon;
  final Color color;

  const _MobileDatePill({
    required this.label,
    required this.date,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 9,
                    color: Color(0xFF94A3B8),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  DateFormat('dd MMM yyyy').format(date),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
