// ─────────────────────────────────────────────────────────────────────────────
// StudentMyHostelCard — shown on home when the student has an active booking.
// Displays: hostel name, owner, room/bed, roommates, dates, days left,
//           complaint / review buttons, and a "Browse Hostels" link.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:fyp/models/BookingModel.dart';
import 'package:fyp/models/HostelModel.dart';
import 'package:fyp/models/RoomModel.dart';
import 'package:fyp/routes/AppRoutes.dart';
import 'package:fyp/services/BookingService.dart';
import 'package:fyp/services/hostelService.dart';
import 'package:fyp/utils/AppColors.dart';
import 'package:fyp/utils/Responsive.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class StudentMyHostelCard extends StatefulWidget {
  final BookingModel booking;
  const StudentMyHostelCard({super.key, required this.booking});

  @override
  State<StudentMyHostelCard> createState() => _StudentMyHostelCardState();
}

class _StudentMyHostelCardState extends State<StudentMyHostelCard> {
  final HostelService _hostelService = Get.find<HostelService>();

  HostelModel? _hostel;
  RoomModel? _room;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final hostel = await _hostelService.getHostelById(widget.booking.hostelId);
      RoomModel? room;
      if (hostel != null && widget.booking.roomId != null) {
        try {
          room = hostel.rooms.firstWhere((r) => r.id == widget.booking.roomId);
        } catch (_) {}
      }
      if (mounted) setState(() { _hostel = hostel; _room = room; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── Open Safepay checkout and mark paid on success ─────────────────────────
  Future<void> _launchPayment(
    BuildContext context, {
    required BookingModel booking,
    required HostelModel hostel,
  }) async {
    final result = await Get.toNamed(
      AppRoutes.safepayCheckout,
      arguments: {
        'bookingId'    : booking.id,
        'amount'       : hostel.rentPerMonth,
        'studentEmail' : booking.studentEmail,
        'hostelName'   : hostel.name,
      },
    );

    if (result == 'success') {
      try {
        await Get.find<BookingService>().markAsPaid(booking.id);
        Get.snackbar(
          'Payment Successful 🎉',
          'Your rent payment for ${hostel.name} has been confirmed.',
          backgroundColor: Colors.green.shade600,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          duration: const Duration(seconds: 4),
        );
      } catch (e) {
        Get.snackbar('Error', 'Payment recorded but failed to update. Contact support.');
      }
    } else if (result == 'cancelled') {
      Get.snackbar(
        'Payment Cancelled',
        'Your payment was not completed.',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWide = Responsive.isWide(context);
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(20),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_hostel == null) return const SizedBox.shrink();

    final booking = widget.booking;
    final hostel = _hostel!;
    final now = DateTime.now();
    final daysLeft = booking.checkOutDate.difference(now).inDays;
    final totalDays = booking.checkOutDate.difference(booking.checkInDate).inDays;
    final progress = totalDays > 0
        ? ((totalDays - daysLeft.clamp(0, totalDays)) / totalDays).clamp(0.0, 1.0)
        : 1.0;

    // Find student's own bed index and roommates from room data
    final myBedLabel = booking.bedNumber ?? '—';
    List<_RoommateInfo> roommates = [];
    if (_room != null) {
      for (int i = 0; i < _room!.capacity; i++) {
        if (!_room!.isBedOccupied(i)) continue;
        final sid = _room!.getBedStudentId(i) ?? '';
        if (sid == booking.studentId) continue; // skip self
        roommates.add(_RoommateInfo(
          name: _room!.getBedStudentName(i) ?? 'Resident',
          bed: 'Bed ${i + 1}',
        ));
      }
    }

    if (isWide) {
      return _buildWebCard(
        context: context,
        hostel: hostel,
        booking: booking,
        daysLeft: daysLeft,
        totalDays: totalDays,
        progress: progress,
        myBedLabel: myBedLabel,
        roommates: roommates,
      );
    }

    // ── Mobile layout Redesign ────────────────────────────────────────────────
    return _buildMobileCard(
      context: context,
      hostel: hostel,
      booking: booking,
      daysLeft: daysLeft,
      totalDays: totalDays,
      progress: progress,
      myBedLabel: myBedLabel,
      roommates: roommates,
    );
  }

  Widget _buildMobileCard({
    required BuildContext context,
    required HostelModel hostel,
    required BookingModel booking,
    required int daysLeft,
    required int totalDays,
    required double progress,
    required String myBedLabel,
    required List<_RoommateInfo> roommates,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final textPrimary = isDark ? Colors.white : const Color(0xFF0F172A);
    final isPaid = booking.isPaid;

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── 1. Hero Hostel Header Banner ──────────────────────────────────
          SizedBox(
            height: 125,
            child: Stack(
              children: [
                // Background image
                if (hostel.images.isNotEmpty)
                  Positioned.fill(
                    child: Image.network(
                      hostel.images.first,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFF004D56), Color(0xFF007A85)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  Positioned.fill(
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF004D56), Color(0xFF007A85)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                    ),
                  ),

                // Gradient Overlay
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          const Color(0xFF00383D).withValues(alpha: 0.55),
                          const Color(0xFF00282C).withValues(alpha: 0.92),
                        ],
                      ),
                    ),
                  ),
                ),

                // Header Content
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Top row: Active Badge & Gender tag
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF059669).withValues(alpha: 0.9),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF059669).withValues(alpha: 0.4),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.check_circle_rounded, size: 12, color: Colors.white),
                                SizedBox(width: 4),
                                Text(
                                  'ACTIVE RESIDENCE',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Text(
                              hostel.genderPreference,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),

                      // Bottom row: Hostel Name & Address
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            hostel.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                              letterSpacing: -0.3,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              const Icon(Icons.location_on_rounded, size: 13, color: Color(0xFF2DD4BF)),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  hostel.address.isNotEmpty
                                      ? '${hostel.city} · ${hostel.address}'
                                      : hostel.city,
                                  style: const TextStyle(
                                    color: Color(0xFFE2E8F0),
                                    fontSize: 12,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── 2. Bento Room Allocation Grid ─────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Row(
              children: [
                // Room Pill
                Expanded(
                  child: _buildAllocationItem(
                    icon: Icons.meeting_room_rounded,
                    label: 'Room',
                    value: booking.roomNumber ?? 'Room 1',
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 8),
                // Your Bed Pill (Highlighted)
                Expanded(
                  child: _buildAllocationItem(
                    icon: Icons.single_bed_rounded,
                    label: 'Your Bed',
                    value: myBedLabel,
                    isHighlighted: true,
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 8),
                // Payment Status Pill
                Expanded(
                  child: _buildAllocationItem(
                    icon: isPaid ? Icons.check_circle_rounded : Icons.pending_rounded,
                    label: 'Rent',
                    value: isPaid ? 'PAID' : 'UNPAID',
                    isPaidStatus: true,
                    isPaid: isPaid,
                    isDark: isDark,
                  ),
                ),
              ],
            ),
          ),

          // ── 3. Owner & Monthly Rent Card ──────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: cardBorder),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: const Color(0xFF00585E).withValues(alpha: 0.12),
                    child: Text(
                      hostel.ownerName.isNotEmpty
                          ? hostel.ownerName[0].toUpperCase()
                          : 'O',
                      style: const TextStyle(
                        color: Color(0xFF00585E),
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hostel.ownerName,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'PKR ${hostel.rentPerMonth.toInt()}/month',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF007A85),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Chat with Owner Button
                  ElevatedButton.icon(
                    onPressed: () {
                      Get.toNamed(
                        AppRoutes.chatConversation,
                        arguments: {
                          'roomId': '${hostel.ownerId}_${booking.studentId}',
                          'title': hostel.ownerName,
                          'chatType': 'owner_student',
                          'recipientId': hostel.ownerId,
                          'hostelName': hostel.name,
                        },
                      );
                    },
                    icon: const Icon(Icons.chat_bubble_outline_rounded, size: 14),
                    label: const Text('Chat'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00585E),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── 4. Stay Timeline & Progress ───────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.date_range_rounded, size: 15, color: Color(0xFF007A85)),
                          const SizedBox(width: 6),
                          Text(
                            'Booking Timeline',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: textPrimary,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: (daysLeft <= 7 ? const Color(0xFFEF4444) : const Color(0xFF00585E)).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          daysLeft <= 0
                              ? 'Ends today'
                              : '$daysLeft days remaining',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: daysLeft <= 7 ? const Color(0xFFEF4444) : const Color(0xFF00585E),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Dates Row
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Check-in',
                              style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              DateFormat('MMM d, yyyy').format(booking.checkInDate),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward_rounded, size: 16, color: Color(0xFF94A3B8)),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text(
                              'Check-out',
                              style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              DateFormat('MMM d, yyyy').format(booking.checkOutDate),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Progress Bar
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progress,
                      backgroundColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
                      color: daysLeft <= 7 ? const Color(0xFFEF4444) : const Color(0xFF007A85),
                      minHeight: 6,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── 5. Roommates Section ──────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.groups_rounded, size: 16, color: Color(0xFF007A85)),
                    const SizedBox(width: 6),
                    Text(
                      'Roommates in Room',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: textPrimary,
                      ),
                    ),
                    if (roommates.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: const Color(0xFF00585E).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${roommates.length}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF00585E),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                if (roommates.isNotEmpty)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: roommates.map((r) => _buildMobileRoommatePill(r, isDark)).toList(),
                  )
                else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: cardBorder),
                    ),
                    child: const Text(
                      'No other roommates assigned to this room yet.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                    ),
                  ),
              ],
            ),
          ),

          // ── 6. Facilities Section ─────────────────────────────────────────
          if (hostel.facilities.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.stars_rounded, size: 16, color: Color(0xFF007A85)),
                      const SizedBox(width: 6),
                      Text(
                        'Hostel Amenities',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: hostel.facilities.map((f) => _buildMobileFacilityChip(f, isDark)).toList(),
                  ),
                ],
              ),
            ),
          ],

          // ── 7. Quick Actions (Pay, Complaint, Review) ──────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
            child: Column(
              children: [
                // If unpaid, prominent Pay Rent button
                if (!isPaid) ...[
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: () => _launchPayment(
                        context,
                        booking: booking,
                        hostel: hostel,
                      ),
                      icon: const Icon(Icons.credit_card_rounded, size: 18),
                      label: Text('Pay Rent (PKR ${hostel.rentPerMonth.toInt()})'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00585E),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.bold,
                        ),
                        elevation: 2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],

                // Action Row: File Complaint & Write Review
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          if (!booking.isPaid) {
                            Get.snackbar(
                              'Payment Required',
                              'You must pay your rent before submitting a complaint.',
                              backgroundColor: AppColors.error,
                              colorText: Colors.white,
                              snackPosition: SnackPosition.BOTTOM,
                            );
                            return;
                          }
                          Get.toNamed(
                            AppRoutes.submitComplaint,
                            arguments: hostel,
                          );
                        },
                        icon: const Icon(Icons.report_problem_outlined, size: 16),
                        label: const Text('Complaint'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFEF4444),
                          side: const BorderSide(color: Color(0xFFEF4444), width: 1.2),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          if (!booking.isPaid) {
                            Get.snackbar(
                              'Payment Required',
                              'You must pay your rent before writing a review.',
                              backgroundColor: AppColors.error,
                              colorText: Colors.white,
                              snackPosition: SnackPosition.BOTTOM,
                            );
                            return;
                          }
                          Get.toNamed(
                            AppRoutes.writeReview,
                            arguments: hostel,
                          );
                        },
                        icon: const Icon(Icons.star_rounded, size: 16),
                        label: const Text('Review'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFD97706),
                          side: const BorderSide(color: Color(0xFFD97706), width: 1.2),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Explore other hostels link
                GestureDetector(
                  onTap: () => Get.toNamed(AppRoutes.allHostels),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Browse other hostels',
                          style: TextStyle(
                            color: Color(0xFF007A85),
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(Icons.arrow_forward_rounded, size: 14, color: Color(0xFF007A85)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAllocationItem({
    required IconData icon,
    required String label,
    required String value,
    bool isHighlighted = false,
    bool isPaidStatus = false,
    bool isPaid = false,
    required bool isDark,
  }) {
    Color bgColor;
    Color borderColor;
    Color iconColor;
    Color valueColor;

    if (isPaidStatus) {
      bgColor = isPaid ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2);
      borderColor = isPaid ? const Color(0xFFA7F3D0) : const Color(0xFFFECACA);
      iconColor = isPaid ? const Color(0xFF059669) : const Color(0xFFDC2626);
      valueColor = isPaid ? const Color(0xFF059669) : const Color(0xFFDC2626);
    } else if (isHighlighted) {
      bgColor = isDark ? const Color(0xFF042F2E) : const Color(0xFFF0FDFA);
      borderColor = const Color(0xFF2DD4BF).withValues(alpha: 0.5);
      iconColor = const Color(0xFF007A85);
      valueColor = isDark ? Colors.white : const Color(0xFF00585E);
    } else {
      bgColor = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
      borderColor = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
      iconColor = const Color(0xFF64748B);
      valueColor = isDark ? Colors.white : const Color(0xFF0F172A);
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              color: Color(0xFF94A3B8),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: valueColor,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildMobileRoommatePill(_RoommateInfo r, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 10,
            backgroundColor: const Color(0xFF00585E).withValues(alpha: 0.15),
            child: Text(
              r.name.isNotEmpty ? r.name[0].toUpperCase() : 'R',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: Color(0xFF00585E),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            r.name,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white : const Color(0xFF1E293B),
            ),
          ),
          const SizedBox(width: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: const Color(0xFF007A85).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              r.bed,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.bold,
                color: Color(0xFF007A85),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileFacilityChip(String f, bool isDark) {
    IconData icon = Icons.check_circle_outline_rounded;
    final lower = f.toLowerCase();
    if (lower.contains('wifi')) {
      icon = Icons.wifi_rounded;
    } else if (lower.contains('mess') || lower.contains('food') || lower.contains('cafeteria')) {
      icon = Icons.restaurant_rounded;
    } else if (lower.contains('cctv') || lower.contains('security')) {
      icon = Icons.videocam_rounded;
    } else if (lower.contains('generator') || lower.contains('power') || lower.contains('ups')) {
      icon = Icons.bolt_rounded;
    } else if (lower.contains('water')) {
      icon = Icons.water_drop_rounded;
    } else if (lower.contains('geyser') || lower.contains('heater')) {
      icon = Icons.hot_tub_rounded;
    } else if (lower.contains('clean') || lower.contains('laundry')) {
      icon = Icons.local_laundry_service_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: const Color(0xFF007A85)),
          const SizedBox(width: 5),
          Text(
            f,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: isDark ? const Color(0xFFE2E8F0) : const Color(0xFF334155),
            ),
          ),
        ],
      ),
    );
  }

  // ── Web Portal Dedicated Card (Matches Mockup) ──────────────────────────────
  Widget _buildWebCard({
    required BuildContext context,
    required HostelModel hostel,
    required BookingModel booking,
    required int daysLeft,
    required int totalDays,
    required double progress,
    required String myBedLabel,
    required List<_RoommateInfo> roommates,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── 1. Top Header Banner with image & gradient ────────────────────
          SizedBox(
            height: 98,
            child: Stack(
              children: [
                // Right-aligned hostel photo
                if (hostel.images.isNotEmpty)
                  Positioned.fill(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FractionallySizedBox(
                        widthFactor: 0.65,
                        child: Image.network(
                          hostel.images.first,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  ),

                // Gradient Overlay
                Positioned.fill(
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        stops: [0.0, 0.40, 0.70, 1.0],
                        colors: [
                          Color(0xFF004D56),
                          Color(0xFF004D56),
                          Color(0xCC004D56),
                          Color(0x33004D56),
                        ],
                      ),
                    ),
                  ),
                ),

                // Header Content
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
                  child: Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
                        ),
                        child: const Icon(Icons.domain_rounded, color: Colors.white, size: 28),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              hostel.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.2,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 3),
                            const Text(
                              'Safe Stay. Better Tomorrow.',
                              style: TextStyle(
                                color: Color(0xFFD4E7E9),
                                fontSize: 13,
                                fontStyle: FontStyle.italic,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF00382E).withValues(alpha: 0.88),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFF00E676).withValues(alpha: 0.35)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Color(0xFF00E676),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 7),
                            const Text(
                              'ACTIVE',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── 2. Card Body ──────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Info Grid Row 1 (4 columns)
                Row(
                  children: [
                    Expanded(
                      child: _buildWebDetailItem(
                        icon: Icons.person_outline_rounded,
                        label: 'Owner',
                        value: hostel.ownerName,
                      ),
                    ),
                    _buildWebVerticalDivider(),
                    Expanded(
                      child: _buildWebDetailItem(
                        icon: Icons.location_on_outlined,
                        label: 'Location',
                        value: '${hostel.city} (${hostel.genderPreference})',
                      ),
                    ),
                    _buildWebVerticalDivider(),
                    Expanded(
                      child: _buildWebDetailItem(
                        icon: Icons.meeting_room_outlined,
                        label: 'Room',
                        value: booking.roomNumber ?? 'Room 2',
                      ),
                    ),
                    _buildWebVerticalDivider(),
                    Expanded(
                      child: _buildWebDetailItem(
                        icon: Icons.single_bed_outlined,
                        label: 'Your Bed',
                        value: myBedLabel,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Info Grid Row 2 (Address + Monthly Rent + Payment Status)
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: _buildWebDetailItem(
                        icon: Icons.apartment_rounded,
                        label: 'Address',
                        value: hostel.address.isNotEmpty ? hostel.address : 'Jamshoro',
                        maxLines: 2,
                      ),
                    ),
                    _buildWebVerticalDivider(),
                    Expanded(
                      child: _buildWebDetailItem(
                        icon: Icons.account_balance_wallet_outlined,
                        label: 'Monthly Rent',
                        value: 'PKR ${hostel.rentPerMonth.toInt()}',
                      ),
                    ),
                    _buildWebVerticalDivider(),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.credit_card_outlined, size: 16, color: Color(0xFF006D77)),
                              SizedBox(width: 6),
                              Text(
                                'Payment Status',
                                style: TextStyle(fontSize: 11, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          booking.isPaid
                              ? Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE8F5E9),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: const Color(0xFFC8E6C9)),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.check_circle_rounded, size: 13, color: Color(0xFF2E7D32)),
                                      SizedBox(width: 4),
                                      Text(
                                        'PAID',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF2E7D32),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFEBEE),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: const Color(0xFFFFCDD2)),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.error_outline_rounded, size: 13, color: Color(0xFFC62828)),
                                      SizedBox(width: 4),
                                      Text(
                                        'UNPAID',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFFC62828),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // ── 3. Hostel Facilities Card ────────────────────────────────
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F8FA),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFDCEEF1)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.star_rounded, size: 17, color: Color(0xFFF59E0B)),
                          SizedBox(width: 6),
                          Text(
                            'Hostel Facilities',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: (hostel.facilities.isNotEmpty
                                ? hostel.facilities
                                : ['WiFi', 'Mess / Cafeteria', 'CCTV', 'Generator', 'Water 24/7', 'Geyser'])
                            .map((f) => _buildWebFacilityChip(f))
                            .toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // ── Optional Roommates (if present) ──────────────────────────
                if (roommates.isNotEmpty) ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: roommates
                        .map((r) => _RoommateChip(name: r.name, bed: r.bed))
                        .toList(),
                  ),
                  const SizedBox(height: 12),
                ],

                // ── 4. Booking Period & Remaining Days Cards ─────────────────
                Row(
                  children: [
                    // Booking Period Box (flex: 6)
                    Expanded(
                      flex: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.calendar_month_rounded, size: 15, color: Color(0xFF006D77)),
                                SizedBox(width: 6),
                                Text(
                                  'Booking Period',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF1E293B),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 22,
                                        height: 22,
                                        decoration: const BoxDecoration(
                                          color: Color(0xFF22C55E),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(Icons.check_rounded, color: Colors.white, size: 14),
                                      ),
                                      const SizedBox(width: 8),
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Check-In',
                                            style: TextStyle(fontSize: 10.5, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                                          ),
                                          Text(
                                            '${booking.checkInDate.day}/${booking.checkInDate.month}/${booking.checkInDate.year}',
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w800,
                                              color: Color(0xFF15803D),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                Container(width: 1, height: 32, color: const Color(0xFFE2E8F0)),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 22,
                                        height: 22,
                                        decoration: const BoxDecoration(
                                          color: Color(0xFFFEE2E2),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(Icons.arrow_forward_rounded, color: Color(0xFFEF4444), size: 13),
                                      ),
                                      const SizedBox(width: 8),
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Check-Out',
                                            style: TextStyle(fontSize: 10.5, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                                          ),
                                          Text(
                                            '${booking.checkOutDate.day}/${booking.checkOutDate.month}/${booking.checkOutDate.year}',
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w800,
                                              color: Color(0xFFDC2626),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),

                    // Days Remaining Card (flex: 4)
                    Expanded(
                      flex: 4,
                      child: Container(
                        height: 94,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF1F2),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFFECDD3)),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          children: [
                            Positioned(
                              right: -8,
                              top: -6,
                              bottom: -6,
                              child: Opacity(
                                opacity: 0.08,
                                child: const Icon(Icons.access_time_filled_rounded, size: 88, color: Color(0xFFEF4444)),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              child: Row(
                                children: [
                                  Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.8),
                                      shape: BoxShape.circle,
                                      border: Border.all(color: const Color(0xFFFECDD3)),
                                    ),
                                    child: const Icon(Icons.access_time_rounded, color: Color(0xFFDC2626), size: 20),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          daysLeft <= 0
                                              ? 'Booking ends today!'
                                              : '$daysLeft day${daysLeft == 1 ? '' : 's'} remaining',
                                          style: const TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFFDC2626),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        const Text(
                                          'Your booking will end soon.',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: Color(0xFF991B1B),
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // ── 5. Action Buttons (Pay Rent, Complaint, Review) ──────────
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 44,
                        child: ElevatedButton.icon(
                          onPressed: () => _launchPayment(
                            context,
                            booking: booking,
                            hostel: hostel,
                          ),
                          icon: const Icon(Icons.credit_card_rounded, size: 17),
                          label: const Text('Pay Rent'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF006D77),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            elevation: 0,
                            textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: 44,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            if (!booking.isPaid) {
                              Get.snackbar(
                                'Payment Required',
                                'You must pay your rent to confirm booking before submitting a complaint.',
                                backgroundColor: AppColors.error,
                                colorText: Colors.white,
                                snackPosition: SnackPosition.BOTTOM,
                              );
                              return;
                            }
                            Get.toNamed(
                              AppRoutes.submitComplaint,
                              arguments: hostel,
                            );
                          },
                          icon: const Icon(Icons.error_outline_rounded, size: 17, color: Color(0xFFEF4444)),
                          label: const Text('Complaint'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFEF4444),
                            backgroundColor: Colors.white,
                            side: const BorderSide(color: Color(0xFFEF4444), width: 1.2),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: 44,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            if (!booking.isPaid) {
                              Get.snackbar(
                                'Payment Required',
                                'You must pay your rent to confirm booking before writing a review.',
                                backgroundColor: AppColors.error,
                                colorText: Colors.white,
                                snackPosition: SnackPosition.BOTTOM,
                              );
                              return;
                            }
                            Get.toNamed(
                              AppRoutes.writeReview,
                              arguments: hostel,
                            );
                          },
                          icon: const Icon(Icons.star_rounded, size: 18, color: Color(0xFFF59E0B)),
                          label: const Text('Review'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFD97706),
                            backgroundColor: Colors.white,
                            side: const BorderSide(color: Color(0xFFF59E0B), width: 1.2),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // ── 6. Explore more hostels ──────────────────────────────────
                const Divider(color: Color(0xFFE2E8F0), height: 26),
                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    onTap: () => Get.toNamed(AppRoutes.allHostels),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Explore more hostels',
                          style: TextStyle(
                            color: Color(0xFF006D77),
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(Icons.chevron_right_rounded, size: 16, color: Color(0xFF006D77)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWebVerticalDivider() {
    return Container(
      width: 1,
      height: 32,
      margin: const EdgeInsets.symmetric(horizontal: 12),
      color: const Color(0xFFE2E8F0),
    );
  }

  Widget _buildWebDetailItem({
    required IconData icon,
    required String label,
    required String value,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: const Color(0xFF006D77)),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF64748B),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: maxLines,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
        ),
      ],
    );
  }

  Widget _buildWebFacilityChip(String f) {
    IconData icon = Icons.check_circle_outline_rounded;
    final lower = f.toLowerCase();
    if (lower.contains('wifi')) {
      icon = Icons.wifi_rounded;
    } else if (lower.contains('mess') || lower.contains('food') || lower.contains('cafeteria')) {
      icon = Icons.restaurant_rounded;
    } else if (lower.contains('cctv') || lower.contains('security')) {
      icon = Icons.videocam_rounded;
    } else if (lower.contains('generator') || lower.contains('power') || lower.contains('ups')) {
      icon = Icons.power_rounded;
    } else if (lower.contains('water')) {
      icon = Icons.water_drop_rounded;
    } else if (lower.contains('geyser') || lower.contains('heater')) {
      icon = Icons.hot_tub_rounded;
    } else if (lower.contains('laundry')) {
      icon = Icons.local_laundry_service_rounded;
    } else if (lower.contains('park')) {
      icon = Icons.local_parking_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFDDF0F3),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFC7E4E9)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: const Color(0xFF006D77)),
          const SizedBox(width: 6),
          Text(
            f,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF0F172A),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Small helpers ─────────────────────────────────────────────────────────────

class _RoommateInfo {
  final String name;
  final String bed;
  _RoommateInfo({required this.name, required this.bed});
}

class _RoommateChip extends StatelessWidget {
  final String name;
  final String bed;
  const _RoommateChip({required this.name, required this.bed});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.person_outline, size: 13, color: AppColors.primary),
          const SizedBox(width: 4),
          Text(name,
              style: const TextStyle(fontSize: 12, color: AppColors.textPrimary, fontWeight: FontWeight.w500)),
          const SizedBox(width: 4),
          Text('· $bed',
              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}
