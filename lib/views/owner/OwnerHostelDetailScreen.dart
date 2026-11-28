// lib/views/owner/OwnerHostelDetailScreen.dart
// ─────────────────────────────────────────────────────────────────────────────
// Complete detailed view for hostel owner:
// - Room-by-room breakdown with bed-level occupancy (Bed 1: Occupied, Bed 2: Vacant)
// - Occupant student names per bed
// - Total vacancies and capacity metrics
// - Quick edit and listing status controls
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:fyp/controllers/AuthController.dart';
import 'package:fyp/controllers/ChatController.dart';
import 'package:fyp/controllers/HostelController.dart';
import 'package:fyp/models/BookingModel.dart';
import 'package:fyp/models/HostelModel.dart';
import 'package:fyp/models/RoomModel.dart';
import 'package:fyp/routes/AppRoutes.dart';
import 'package:fyp/services/BookingService.dart';
import 'package:fyp/services/hostelService.dart';
import 'package:fyp/utils/Responsive.dart';
import 'package:fyp/utils/AppColors.dart';
import 'package:fyp/views/shared%20Widgets/StatusChip.dart';
import 'package:get/get.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';
import 'package:url_launcher/url_launcher.dart';

Color _letterColor(String letter) {
  const colors = [
    Color(0xFF1565C0), Color(0xFF6A1B9A), Color(0xFF00695C), Color(0xFFBF360C),
    Color(0xFF283593), Color(0xFF558B2F), Color(0xFFAD1457), Color(0xFF00838F),
    Color(0xFFE65100), Color(0xFF4527A0), Color(0xFF2E7D32), Color(0xFFC62828),
    Color(0xFF37474F), Color(0xFF00695C), Color(0xFF6D4C41), Color(0xFF1565C0),
    Color(0xFF880E4F), Color(0xFF004D40), Color(0xFF4A148C), Color(0xFF01579B),
    Color(0xFF827717), Color(0xFF33691E), Color(0xFF5D4037), Color(0xFF212121),
    Color(0xFF1A237E), Color(0xFF263238),
  ];
  if (letter.isEmpty) return colors[0];
  final idx = letter.toUpperCase().codeUnitAt(0) - 65;
  return colors[idx.clamp(0, 25)];
}

class OwnerHostelDetailScreen extends StatefulWidget {
  const OwnerHostelDetailScreen({super.key});

  @override
  State<OwnerHostelDetailScreen> createState() =>
      _OwnerHostelDetailScreenState();
}

class _OwnerHostelDetailScreenState extends State<OwnerHostelDetailScreen>
    with SingleTickerProviderStateMixin {
  late final HostelModel initialHostel = Get.arguments as HostelModel;
  final HostelService _hostelService = Get.find<HostelService>();
  final HostelController _hostelCtrl = Get.find<HostelController>();
  final BookingService _bookingService = Get.find<BookingService>();
  final ChatController _chatCtrl = Get.find<ChatController>();
  final AuthController _authCtrl = Get.find<AuthController>();

  late TabController _tabController;
  int _currentImageIndex = 0;
  int _roomFilterIndex = 0; // 0: All, 1: Has Vacancy, 2: Fully Booked

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    }
);
    // Auto-reconcile expired bookings so beds are freed up immediately
    _bookingService.reconcileExpiredBookingsForHostel(initialHostel.id);
  }


  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }


  /// Opens (or creates) a chat between the owner and a specific student
  Future<void> _openStudentChat({
    required HostelModel hostel,
    required String studentId,
    required String studentName,
  }
) async {
    final owner = _authCtrl.currentUser.value;
    if (owner == null) return;
    try {
      final roomId = await _chatCtrl.startOwnerStudentConversation(
        ownerId: owner.uid,
        ownerName: owner.name,
        studentId: studentId,
        studentName: studentName,
        hostelId: hostel.id,
        hostelName: hostel.name,
      );
      Get.toNamed(
        AppRoutes.chatConversation,
        arguments: {
          'roomId': roomId,
          'title': studentName,
          'chatType': 'owner_student',
          'recipientId': studentId,
          'hostelName': hostel.name,
        }
,
      );
    }
 catch (e) {
      Get.snackbar('Error', 'Could not open chat: $e');
    }

  }


  Future<void> _openMaps(double lat, double lng) async {
    final url = Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng');
    try {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
 catch (_) {
      Get.snackbar('Error', 'Could not open Google Maps.');
    }

  }


  void _requestUnregister(HostelModel hostel) {
    if (hostel.unregistrationRequested) {
      Get.defaultDialog(
        title: 'Un-registration Pending',
        titleStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        content: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'You have already requested admin to un-register / delete this hostel.',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 8),
              Text(
                'Reason submitted: "${hostel.unregistrationReason ?? "Closing hostel"}"',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 8),
              const Text(
                'Waiting for admin decision. The hostel remains active until admin unregisters it.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        textConfirm: 'OK',
        confirmTextColor: Colors.white,
        buttonColor: AppColors.primary,
        onConfirm: () => Get.back(),
      );
      return;
    }


    final reasonCtrl = TextEditingController();
    Get.defaultDialog(
      title: 'Request Hostel Un-registration',
      titleStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
      content: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'To delete "${hostel.name}", you must submit an un-registration request to admin stating the reason for closure.',
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              decoration: InputDecoration(
                labelText: 'Reason for closing / deleting *',
                hintText: 'e.g. Property sold, building renovation, closing business...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                prefixIcon: const Icon(Icons.info_outline),
              ),
              minLines: 3,
              maxLines: 5,
              autofocus: true,
            ),
          ],
        ),
      ),
      textConfirm: 'Submit Request',
      textCancel: 'Cancel',
      confirmTextColor: Colors.white,
      buttonColor: AppColors.error,
      onConfirm: () async {
        final reason = reasonCtrl.text.trim();
        if (reason.isEmpty) {
          Get.snackbar('Required', 'Please enter reason for closure');
          return;
        }

        Get.back(); // close dialog
        await _hostelCtrl.requestUnregistration(hostel.id, reason);
      }
,
    );
  }


  @override
  Widget build(BuildContext context) {
    return StreamBuilder<HostelModel?>(
      stream: _hostelService.getHostelStream(initialHostel.id),
      initialData: initialHostel,
      builder: (context, snapshot) {
        final hostel = snapshot.data ?? initialHostel;

        final totalRooms = hostel.rooms.length;
        final totalCapacity = hostel.totalCapacity;
        final totalVacancies = hostel.totalVacancies;
        final totalOccupiedBeds = (totalCapacity - totalVacancies).clamp(0, totalCapacity);
        final occupancyRate = totalCapacity > 0 ? (totalOccupiedBeds / totalCapacity) : 0.0;

        final isDark = Theme.of(context).brightness == Brightness.dark;

        if (Responsive.isWide(context)) {
          return _buildWebLayout(
            context,
            hostel,
            totalRooms,
            totalCapacity,
            totalOccupiedBeds,
            totalVacancies,
            occupancyRate,
          );
        }


        return Scaffold(
          body: NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) => [
              // ── Sliver App Bar with Image Carousel ─────────────────────────
              SliverAppBar(
                expandedHeight: 250,
                pinned: true,
                title: Text(hostel.name),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    tooltip: 'Edit Hostel Details',
                    onPressed: () => Get.toNamed(
                      AppRoutes.editHostel,
                      arguments: hostel,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                    tooltip: 'Request Un-registration / Deletion',
                    onPressed: () => _requestUnregister(hostel),
                  ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: hostel.images.isNotEmpty
                      ? Stack(
                          fit: StackFit.expand,
                          children: [
                            PageView.builder(
                              itemCount: hostel.images.length,
                              onPageChanged: (i) => setState(() => _currentImageIndex = i),
                              itemBuilder: (ctx, i) {
                                final imgWidget = CachedNetworkImage(
                                  imageUrl: hostel.images[i],
                                  fit: BoxFit.cover,
                                  placeholder: (_, __) => Shimmer.fromColors(
                                    baseColor: Colors.grey.shade300,
                                    highlightColor: Colors.grey.shade100,
                                    child: Container(color: Colors.white),
                                  ),
                                  errorWidget: (_, __, ___) => Container(
                                    color: AppColors.divider,
                                    child: const Icon(Icons.home_work_outlined, size: 64, color: AppColors.textSecondary),
                                  ),
                                );

                                if (i == 0) {
                                  return Hero(
                                    tag: 'owner-hostel-img-${hostel.id}',
                                    child: Material(
                                      type: MaterialType.transparency,
                                      child: imgWidget,
                                    ),
                                  );
                                }

                                return imgWidget;
                              }
,
                            ),
                            if (hostel.images.length > 1)
                              Positioned(
                                bottom: 12,
                                right: 16,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.6),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '${_currentImageIndex + 1} / ${hostel.images.length}',
                                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ),
                          ],
                        )
                      : Hero(
                          tag: 'owner-hostel-img-${hostel.id}',
                          child: Material(
                            type: MaterialType.transparency,
                            child: Container(
                              color: AppColors.divider,
                              child: const Icon(Icons.home_work_outlined, size: 64, color: AppColors.textSecondary),
                            ),
                          ),
                        ),
                ),
              ),

              // ── Tab Bar ────────────────────────────────────────────────────
              SliverToBoxAdapter(
                child: Container(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  child: Column(
                    children: [
                      TabBar(
                        controller: _tabController,
                        labelColor: AppColors.primary,
                        unselectedLabelColor: AppColors.textSecondary,
                        indicatorColor: AppColors.primary,
                        indicatorWeight: 3,
                        tabs: const [
                          Tab(icon: Icon(Icons.meeting_room_outlined), text: 'Rooms & Beds Status'),
                          Tab(icon: Icon(Icons.info_outline), text: 'Hostel Info & Bookings'),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
            body: TabBarView(
              controller: _tabController,
              children: [
                // ── TAB 1: Rooms & Beds Complete Overview ────────────────────
                _buildRoomsAndBedsTab(hostel, totalRooms, totalCapacity, totalOccupiedBeds, totalVacancies, occupancyRate),

                // ── TAB 2: General Hostel Info & Recent Bookings ─────────────
                _buildHostelInfoTab(hostel),
              ],
            ),
          ),
          bottomNavigationBar: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              border: Border(
                top: BorderSide(
                  color: isDark ? const Color(0xFF2C2C2C) : const Color(0xFFE9ECEF),
                ),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PKR ${hostel.rentPerMonth.toStringAsFixed(0)} / month',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                      Text(
                        '$totalVacancies of $totalCapacity beds available',
                        style: TextStyle(
                          fontSize: 12,
                          color: totalVacancies > 0 ? AppColors.success : AppColors.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () => Get.toNamed(
                    AppRoutes.editHostel,
                    arguments: hostel,
                  ),
                  icon: const Icon(Icons.edit, size: 18),
                  label: const Text('Edit Rooms / Details'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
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
,
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // WEB REDESIGN: Modern Web Hostel Details View (Matches image 3)
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildWebLayout(
    BuildContext context,
    HostelModel hostel,
    int totalRooms,
    int totalCapacity,
    int totalOccupiedBeds,
    int totalVacancies,
    double occupancyRate,
  ) {
    final allRooms = hostel.rooms;
    final vacantRooms = hostel.roomsWithVacancy;
    final filledRooms = hostel.filledRooms;

    List<RoomModel> displayedRooms;
    if (_roomFilterIndex == 1) {
      displayedRooms = vacantRooms;
    } else if (_roomFilterIndex == 2) {
      displayedRooms = filledRooms;
    } else {
      displayedRooms = allRooms;
    }
    return Scaffold(
      backgroundColor: const Color(0xFF0C1722),
      body: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(28, 20, 28, 40),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1240),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWidescreen = constraints.maxWidth >= 950;

                // ═════════════════════════════════════════════════════════════
                // ── LEFT COLUMN (Hostel Showcase: Header Bar, Image & Specs) ──
                // ═════════════════════════════════════════════════════════════
                final leftColumn = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── 1. Top Header Bar with actions ───────────────────────
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF13202E),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.08),
                        ),
                      ),
                      child: Row(
                        children: [
                          // Back button
                          InkWell(
                            onTap: () => Get.back(),
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: const Color(0xFF162534),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.1),
                                ),
                              ),
                              child: const Icon(Icons.arrow_back_rounded,
                                  color: Colors.white, size: 18),
                            ),
                          ),
                          const SizedBox(width: 12),

                          // Building icon badge
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F766E).withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFF2DD4BF).withValues(alpha: 0.4),
                              ),
                            ),
                            child: const Icon(Icons.apartment_rounded,
                                color: Color(0xFF2DD4BF), size: 19),
                          ),
                          const SizedBox(width: 10),

                          // Hostel Name
                          Expanded(
                            child: Text(
                              hostel.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.2,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),

                          // Edit button
                          InkWell(
                            onTap: () => Get.toNamed(
                              AppRoutes.editHostel,
                              arguments: hostel,
                            ),
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: const Color(0xFF162534),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.1),
                                ),
                              ),
                              child: const Icon(Icons.edit_outlined,
                                  color: Colors.white, size: 17),
                            ),
                          ),
                          const SizedBox(width: 8),

                          // Delete button
                          InkWell(
                            onTap: () => _requestUnregister(hostel),
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: const Color(0xFF3F161A),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFFEF4444).withValues(alpha: 0.4),
                                ),
                              ),
                              child: const Icon(Icons.delete_outline_rounded,
                                  color: Color(0xFFEF4444), size: 17),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ── 2. Hero Image Banner (Beautiful 16:10 showcase) ─────
                    ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        height: 270,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: const Color(0xFF162534),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                        ),
                        child: hostel.images.isNotEmpty
                            ? Stack(
                                fit: StackFit.expand,
                                children: [
                                  PageView.builder(
                                    itemCount: hostel.images.length,
                                    onPageChanged: (i) =>
                                        setState(() => _currentImageIndex = i),
                                    itemBuilder: (ctx, i) => CachedNetworkImage(
                                      imageUrl: hostel.images[i],
                                      fit: BoxFit.cover,
                                      placeholder: (_, __) => Shimmer.fromColors(
                                        baseColor: const Color(0xFF1E2E40),
                                        highlightColor: const Color(0xFF2B3E54),
                                        child: Container(
                                            color: const Color(0xFF1E2E40)),
                                      ),
                                      errorWidget: (_, __, ___) => const Center(
                                        child: Icon(Icons.home_work_outlined,
                                            size: 48, color: Colors.white24),
                                      ),
                                    ),
                                  ),
                                  if (hostel.images.length > 1)
                                    Positioned(
                                      bottom: 12,
                                      left: 14,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF13202E)
                                              .withValues(alpha: 0.8),
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(
                                            color: Colors.white
                                                .withValues(alpha: 0.15),
                                          ),
                                        ),
                                        child: Text(
                                          '${_currentImageIndex + 1} / ${hostel.images.length}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              )
                            : const Center(
                                child: Icon(Icons.home_work_outlined,
                                    size: 54, color: Colors.white24),
                              ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ── 3. Property Info & Quick Actions Card ───────────────
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFF13202E),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.08),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.2),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Rental Price
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                'PKR ${NumberFormat('#,###').format(hostel.rentPerMonth)}',
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2DD4BF),
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Text(
                                '/ month',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.white60,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          const Divider(color: Colors.white12, height: 1),
                          const SizedBox(height: 12),

                          // Bed Vacancy indicator
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: totalVacancies > 0
                                      ? const Color(0xFF10B981)
                                      : const Color(0xFFEF4444),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '$totalVacancies of $totalCapacity beds available',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: totalVacancies > 0
                                      ? const Color(0xFF10B981)
                                      : const Color(0xFFEF4444),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          // Address
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.location_on_outlined,
                                  size: 16, color: Colors.white60),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '${hostel.address}, ${hostel.city}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: Colors.white70,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),

                          // Quick Action: Edit Rooms
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () => Get.toNamed(
                                AppRoutes.editHostel,
                                arguments: hostel,
                              ),
                              icon: const Icon(Icons.edit_rounded, size: 16),
                              label: const Text(
                                'Edit Rooms / Details',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF007A85),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),

                          // Quick Action: View Residents
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () => Get.toNamed(
                                AppRoutes.ownerHostelResidents,
                                arguments: hostel,
                              ),
                              icon: const Icon(Icons.people_alt_outlined, size: 16),
                              label: const Text(
                                'View All Residents',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white70,
                                side: BorderSide(
                                    color: Colors.white.withValues(alpha: 0.15)),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );

                // ═════════════════════════════════════════════════════════════
                // ── RIGHT COLUMN (Tabs: Occupancy, Rooms & Beds, Info) ────────
                // ═════════════════════════════════════════════════════════════
                final rightColumn = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Tab Bar Navigation ─────────────────────────────────
                    Container(
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          _buildWebTabButton(
                            index: 0,
                            icon: Icons.meeting_room_outlined,
                            label: 'Rooms & Beds Status',
                          ),
                          const SizedBox(width: 24),
                          _buildWebTabButton(
                            index: 1,
                            icon: Icons.info_outline_rounded,
                            label: 'Hostel Info & Bookings',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // ── Tab Content ────────────────────────────────────────
                    if (_tabController.index == 0) ...[
                      // Section 1: Occupancy Overview Card
                      Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: const Color(0xFF13202E),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 16,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.bar_chart_rounded,
                                    color: Color(0xFF2DD4BF), size: 24),
                                const SizedBox(width: 10),
                                const Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Occupancy Overview',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 16.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'Current room and bed distribution',
                                      style: TextStyle(
                                        color: Colors.white60,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ),
                                const Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF10B981)
                                        .withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: const Color(0xFF10B981),
                                      width: 1.1,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 7,
                                        height: 7,
                                        decoration: const BoxDecoration(
                                          color: Color(0xFF10B981),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        '${(occupancyRate * 100).toStringAsFixed(0)}% Filled',
                                        style: const TextStyle(
                                          color: Color(0xFF10B981),
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),

                            // 4 colored metric cards
                            Row(
                              children: [
                                _buildWebMetricCard(
                                  icon: Icons.meeting_room_outlined,
                                  value: '$totalRooms',
                                  label: 'Total Rooms',
                                  bgColor: const Color(0xFF1D4ED8),
                                ),
                                const SizedBox(width: 12),
                                _buildWebMetricCard(
                                  icon: Icons.bed_rounded,
                                  value: '$totalCapacity',
                                  label: 'Total Beds',
                                  bgColor: const Color(0xFF0F766E),
                                ),
                                const SizedBox(width: 12),
                                _buildWebMetricCard(
                                  icon: Icons.person_rounded,
                                  value: '$totalOccupiedBeds',
                                  label: 'Booked Beds',
                                  bgColor: const Color(0xFF854D0E),
                                ),
                                const SizedBox(width: 12),
                                _buildWebMetricCard(
                                  icon: Icons.check_circle_rounded,
                                  value: '$totalVacancies',
                                  label: 'Vacant Beds',
                                  bgColor: const Color(0xFF6B21A8),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),

                      // Section 2: Rooms & Bed Occupancy
                      Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: const Color(0xFF13202E),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 16,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.bed_rounded,
                                    color: Color(0xFF2DD4BF), size: 24),
                                const SizedBox(width: 10),
                                const Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Rooms & Bed Occupancy',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 16.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'Detailed status of all rooms',
                                      style: TextStyle(
                                        color: Colors.white60,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ),
                                const Spacer(),
                                // Filter chips
                                Row(
                                  children: [
                                    _buildFilterChip('All', 0),
                                    const SizedBox(width: 8),
                                    _buildFilterChip('Has Vacancy', 1),
                                    const SizedBox(width: 8),
                                    _buildFilterChip('Fully Booked', 2),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),

                            // Rooms list
                            if (displayedRooms.isEmpty)
                              Container(
                                padding: const EdgeInsets.all(32),
                                alignment: Alignment.center,
                                child: const Text(
                                  'No rooms configured for this hostel.',
                                  style: TextStyle(
                                    color: Colors.white60,
                                    fontSize: 14,
                                  ),
                                ),
                              )
                            else
                              ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: displayedRooms.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 14),
                                itemBuilder: (context, index) {
                                  final room = displayedRooms[index];
                                  return _buildWebOwnerRoomCard(
                                      hostel, room, index + 1);
                                },
                              ),
                          ],
                        ),
                      ),
                    ] else ...[
                      // TAB 2: General Hostel Info & Recent Bookings
                      _buildHostelInfoTab(hostel),
                    ],
                  ],
                );

                // ── Return side-by-side or stacked layout ──
                if (isWidescreen) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 420,
                        child: leftColumn,
                      ),
                      const SizedBox(width: 24),
                      Expanded(
                        child: rightColumn,
                      ),
                    ],
                  );
                } else {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      leftColumn,
                      const SizedBox(height: 24),
                      rightColumn,
                    ],
                  );
                }
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWebTabButton({
    required int index,
    required IconData icon,
    required String label,
  }) {
    final isSelected = _tabController.index == index;
    return InkWell(
      onTap: () => setState(() => _tabController.index = index),
      child: Container(
        padding: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected ? const Color(0xFF2DD4BF) : Colors.transparent,
              width: 2.5,
            ),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected ? const Color(0xFF2DD4BF) : Colors.white60,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? const Color(0xFF2DD4BF) : Colors.white60,
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWebMetricCard({
    required IconData icon,
    required String value,
    required String label,
    required Color bgColor,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: Colors.white, size: 21),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWebOwnerRoomCard(
      HostelModel hostel, RoomModel room, int displayIndex) {
    final hasVacancy = room.hasVacancy;
    final occupiedCount = room.occupied;
    final capacity = room.capacity;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF162534),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Number + Name/Capacity + Progress Bar + Vacancy Pill
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFF0F766E).withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: const Color(0xFF2DD4BF).withValues(alpha: 0.4),
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  '$displayIndex',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2DD4BF),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    room.roomNumber.isNotEmpty
                        ? room.roomNumber
                        : 'Room $displayIndex',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$capacity Bed Capacity · ${room.type}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 24),

              // Progress Bar
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: LinearProgressIndicator(
                    value: capacity > 0 ? (occupiedCount / capacity) : 0,
                    backgroundColor: const Color(0xFF243447),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      room.isFilled
                          ? AppColors.error
                          : const Color(0xFF10B981),
                    ),
                    minHeight: 7,
                  ),
                ),
              ),
              const SizedBox(width: 16),

              // Status Pill
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFF10B981),
                    width: 1.1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      hasVacancy ? Icons.check_circle_rounded : Icons.do_not_disturb_on_rounded,
                      size: 13,
                      color: hasVacancy
                          ? const Color(0xFF10B981)
                          : AppColors.error,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      hasVacancy ? '${room.vacancies} Left' : 'Full',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: hasVacancy
                            ? const Color(0xFF10B981)
                            : AppColors.error,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Bed Allocation Details Label
          Text(
            'Bed Allocation Details:',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Colors.white.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 8),

          // Bed Allocation Pills Wrap
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(capacity, (bedIdx) {
              final isOccupied = room.isBedOccupied(bedIdx);
              final occupantName = room.getBedStudentName(bedIdx);
              final isManualAllocation = room.isBedManual(bedIdx);

              return Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () {
                    if (!isOccupied) {
                      _showAllocateBedDialog(hostel, room, bedIdx);
                    } else if (isManualAllocation) {
                      _showVacateBedDialog(
                          hostel, room, bedIdx, occupantName ?? 'Resident');
                    } else {
                      final studentId = room.getBedStudentId(bedIdx) ?? '';
                      if (studentId.isNotEmpty) {
                        _openStudentChat(
                          hostel: hostel,
                          studentId: studentId,
                          studentName: occupantName ?? 'Student',
                        );
                      } else {
                        Get.defaultDialog(
                          title: 'App Booking',
                          middleText:
                              'This bed was booked by "${occupantName ?? 'Student'}" through DwellSense.\n\nApp bookings automatically vacate when the booking period expires or the student cancels.',
                          textConfirm: 'OK',
                          confirmTextColor: Colors.white,
                          onConfirm: () => Get.back(),
                        );
                      }
                    }
                  },
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 160),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: isOccupied
                          ? const Color(0xFF3B1F05)
                          : const Color(0xFF0C2E24),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isOccupied
                            ? const Color(0xFFD97706).withValues(alpha: 0.5)
                            : const Color(0xFF10B981).withValues(alpha: 0.4),
                        width: 1.1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.bed_rounded,
                          size: 16,
                          color: isOccupied
                              ? const Color(0xFFF59E0B)
                              : const Color(0xFF10B981),
                        ),
                        const SizedBox(width: 7),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    'Bed ${bedIdx + 1}',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.bold,
                                      color: isOccupied
                                          ? const Color(0xFFF59E0B)
                                          : const Color(0xFF10B981),
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  Icon(
                                    isOccupied
                                        ? (isManualAllocation
                                            ? Icons.edit
                                            : Icons.lock_outline)
                                        : Icons.add_circle_outline,
                                    size: 10,
                                    color: Colors.white54,
                                  ),
                                ],
                              ),
                              Text(
                                isOccupied
                                    ? (occupantName != null &&
                                            occupantName.isNotEmpty
                                        ? occupantName
                                        : 'Booked')
                                    : 'Tap to Fill',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: isOccupied
                                      ? const Color(0xFFFDE68A)
                                      : const Color(0xFFA7F3D0),
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }


  // ─────────────────────────────────────────────────────────────────────────
  // TAB 1: Complete Rooms & Beds Overview
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildRoomsAndBedsTab(
    HostelModel hostel,
    int totalRooms,
    int totalCapacity,
    int totalOccupiedBeds,
    int totalVacancies,
    double occupancyRate,
  ) {
    final allRooms = hostel.rooms;
    final vacantRooms = hostel.roomsWithVacancy;
    final filledRooms = hostel.filledRooms;

    List<RoomModel> displayedRooms;
    if (_roomFilterIndex == 1) {
      displayedRooms = vacantRooms;
    }
 else if (_roomFilterIndex == 2) {
      displayedRooms = filledRooms;
    }
 else {
      displayedRooms = allRooms;
    }


    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Un-registration Request Pending Banner ───────────────────────
          if (hostel.unregistrationRequested) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.amber.shade700, width: 1.5),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.warning_amber_rounded, color: Colors.amber.shade900, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Un-registration Request Pending Admin Review',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.amber.shade900,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Reason: ${hostel.unregistrationReason ?? "Closing hostel"}',
                          style: TextStyle(
                            color: Colors.amber.shade900,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],

          // ── Whole Picture Summary Card ───────────────────────────────────
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  AppColors.primaryDark,
                  AppColors.primary,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Row(
                        children: [
                          Icon(Icons.bed_outlined, color: Colors.white, size: 20),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Occupancy Overview',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${(occupancyRate * 100).toStringAsFixed(0)}% Filled',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Progress Bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: occupancyRate,
                    backgroundColor: Colors.white.withValues(alpha: 0.25),
                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.greenAccent),
                    minHeight: 8,
                  ),
                ),
                const SizedBox(height: 16),

                // 4 key metrics
                Row(
                  children: [
                    _buildMetricItem('Total Rooms', '$totalRooms', Icons.meeting_room_outlined),
                    _buildMetricItem('Total Beds', '$totalCapacity', Icons.hotel_outlined),
                    _buildMetricItem('Booked Beds', '$totalOccupiedBeds', Icons.person_outline, color: Colors.orangeAccent),
                    _buildMetricItem('Vacant Beds', '$totalVacancies', Icons.check_circle_outline, color: Colors.greenAccent),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ── Section Title & Filter Chips ─────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Rooms & Bed Occupancy',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 18),
              ),
              Text(
                '${displayedRooms.length} of ${allRooms.length} rooms',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Filter chips row
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip('All Rooms (${allRooms.length})', 0),
                const SizedBox(width: 8),
                _buildFilterChip('Has Vacancies (${vacantRooms.length})', 1),
                const SizedBox(width: 8),
                _buildFilterChip('Fully Booked (${filledRooms.length})', 2),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── Room Cards List ──────────────────────────────────────────────
          if (displayedRooms.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.divider),
              ),
              child: Column(
                children: [
                  const Icon(Icons.meeting_room_outlined, size: 48, color: AppColors.textSecondary),
                  const SizedBox(height: 10),
                  Text(
                    _roomFilterIndex == 1
                        ? 'No rooms currently have vacancies.'
                        : _roomFilterIndex == 2
                            ? 'No rooms are fully booked yet.'
                            : 'No rooms configured for this hostel.',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
                  ),
                ],
              ),
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: displayedRooms.length,
              itemBuilder: (context, index) {
                final room = displayedRooms[index];
                return _buildOwnerRoomCard(hostel, room, index + 1);
              }
,
            ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }


  Widget _buildMetricItem(String label, String value, IconData icon, {Color color = Colors.white}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 3),
        child: Column(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 10,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }


  Widget _buildFilterChip(String label, int index) {
    final isSelected = _roomFilterIndex == index;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.background,
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        color: isSelected ? Colors.white : AppColors.textPrimary,
      ),
      side: BorderSide(
        color: isSelected ? AppColors.primary : AppColors.divider,
      ),
      onSelected: (val) {
        if (val) setState(() => _roomFilterIndex = index);
      }
,
    );
  }


  // ── Individual Room Card with Bed Matrix ──────────────────────────────────
  Widget _buildOwnerRoomCard(HostelModel hostel, RoomModel room, int displayIndex) {
    final hasVacancy = room.hasVacancy;
    final occupiedCount = room.occupied;
    final capacity = room.capacity;

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: hasVacancy ? AppColors.primary.withValues(alpha: 0.3) : AppColors.divider,
          width: hasVacancy ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: (hasVacancy ? AppColors.primary : AppColors.error).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '$displayIndex',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: hasVacancy ? AppColors.primary : AppColors.error,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              room.roomNumber.isNotEmpty ? room.roomNumber : 'Room $displayIndex',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              '$capacity Bed Capacity · ${room.type}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),

                // Status pill
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: hasVacancy
                        ? AppColors.success.withValues(alpha: 0.12)
                        : AppColors.error.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: hasVacancy
                          ? AppColors.success.withValues(alpha: 0.4)
                          : AppColors.error.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        hasVacancy ? Icons.check_circle : Icons.do_not_disturb_on,
                        size: 12,
                        color: hasVacancy ? AppColors.success : AppColors.error,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        hasVacancy
                            ? '${room.vacancies} ${room.vacancies == 1 ? 'Left' : 'Left'}'
                            : 'Full',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: hasVacancy ? AppColors.success : AppColors.error,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Room Progress Bar
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: capacity > 0 ? (occupiedCount / capacity) : 0,
                      backgroundColor: AppColors.divider,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        room.isFilled ? AppColors.error : AppColors.primary,
                      ),
                      minHeight: 6,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '$occupiedCount / $capacity Filled',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),

            // ── Bed-by-Bed Visualization Grid ──────────────────────────────
            const Text(
              'Bed Allocation Details:',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(capacity, (bedIdx) {
                final isOccupied = room.isBedOccupied(bedIdx);
                final occupantName = room.getBedStudentName(bedIdx);
                final isManualAllocation = room.isBedManual(bedIdx);

                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () {
                      if (!isOccupied) {
                        _showAllocateBedDialog(hostel, room, bedIdx);
                      }
 else if (isManualAllocation) {
                        _showVacateBedDialog(hostel, room, bedIdx, occupantName ?? 'Resident');
                      }
 else {
                        final studentId = room.getBedStudentId(bedIdx) ?? '';
                        if (studentId.isNotEmpty) {
                          _openStudentChat(
                            hostel: hostel,
                            studentId: studentId,
                            studentName: occupantName ?? 'Student',
                          );
                        }
 else {
                          Get.defaultDialog(
                            title: 'App Booking',
                            middleText:
                                'This bed was booked by "${occupantName ?? 'Student'}" through DwellSense.\n\nApp bookings automatically vacate when the booking period expires or the student cancels.',
                            textConfirm: 'OK',
                            confirmTextColor: Colors.white,
                            onConfirm: () => Get.back(),
                          );
                        }

                      }

                    }
,
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 160),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: isOccupied
                            ? (isManualAllocation
                                ? Colors.orange.withValues(alpha: 0.08)
                                : AppColors.primary.withValues(alpha: 0.08))
                            : Colors.green.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isOccupied
                              ? (isManualAllocation
                                  ? Colors.orange.withValues(alpha: 0.5)
                                  : AppColors.primary.withValues(alpha: 0.5))
                              : Colors.green.withValues(alpha: 0.4),
                          width: 1.2,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isOccupied ? Icons.bed : Icons.single_bed_outlined,
                            size: 18,
                            color: isOccupied
                                ? (isManualAllocation ? Colors.orange.shade800 : AppColors.primary)
                                : Colors.green.shade700,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      'Bed ${bedIdx + 1}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: isOccupied
                                            ? (isManualAllocation
                                                ? Colors.orange.shade900
                                                : AppColors.primaryDark)
                                            : Colors.green.shade900,
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    Icon(
                                      isOccupied ? (isManualAllocation ? Icons.edit : Icons.lock_outline) : Icons.add_circle_outline,
                                      size: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ],
                                ),
                                Text(
                                  isOccupied
                                      ? (occupantName != null && occupantName.isNotEmpty
                                          ? occupantName
                                          : 'Booked')
                                      : 'Tap to Fill',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isOccupied
                                        ? (isManualAllocation
                                            ? Colors.orange.shade800
                                            : AppColors.primary)
                                        : Colors.green.shade700,
                                    fontWeight: isOccupied ? FontWeight.w600 : FontWeight.w500,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          // Message icon for app-booked beds
                          if (isOccupied && !isManualAllocation && (room.getBedStudentId(bedIdx) ?? '').isNotEmpty) ...[
                            const SizedBox(width: 6),
                            GestureDetector(
                              onTap: () => _openStudentChat(
                                hostel: hostel,
                                studentId: room.getBedStudentId(bedIdx) ?? '',
                                studentName: occupantName ?? 'Student',
                              ),
                              child: const Tooltip(
                                message: 'Message student',
                                child: Icon(
                                  Icons.chat_bubble_outline,
                                  size: 16,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              }
),
            ),

            // Assigned Students List if available
            if (room.assignedStudentNames.where((n) => n.trim().isNotEmpty).isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.people_alt_outlined, size: 16, color: AppColors.textSecondary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Assigned Students: ${room.assignedStudentNames.where((n) => n.trim().isNotEmpty).join(', ')}',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }


  // ─────────────────────────────────────────────────────────────────────────
  // TAB 2: General Hostel Info & Recent Bookings for this Hostel
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildHostelInfoTab(HostelModel hostel) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = kIsWeb
        ? (isDark ? const Color(0xFF14202E) : Colors.white)
        : (isDark ? const Color(0xFF1E1E1E) : Colors.white);
    final borderColor = kIsWeb
        ? (isDark ? const Color(0xFF223242) : const Color(0xFFE9ECEF))
        : (isDark ? const Color(0xFF2C2C2C) : const Color(0xFFE9ECEF));
    final innerBg = kIsWeb
        ? (isDark ? const Color(0xFF1B2836) : const Color(0xFFF1F5F9))
        : (isDark ? const Color(0xFF252525) : const Color(0xFFF8F9FA));

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header Action Banner ─────────────────────────────────────────
          Container(
            margin: const EdgeInsets.only(bottom: 20),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: kIsWeb
                  ? (isDark ? const Color(0xFF14202E) : Colors.white)
                  : null,
              gradient: kIsWeb
                  ? null
                  : LinearGradient(
                      colors: [
                        AppColors.primary.withValues(alpha: isDark ? 0.25 : 0.12),
                        AppColors.primaryLight.withValues(alpha: isDark ? 0.12 : 0.05),
                      ],
                    ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: kIsWeb
                    ? (isDark ? const Color(0xFF223242) : const Color(0xFFE2E8F0))
                    : AppColors.primary.withValues(alpha: 0.35),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.home_work_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        hostel.name,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Manage listing visibility, edit details, pricing, and view reservations.',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.35,
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => Get.toNamed(
                      AppRoutes.editHostel,
                      arguments: hostel,
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.edit_note_rounded, size: 20),
                    label: const Text(
                      'Edit Hostel Info',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Status & Availability Controls ───────────────────────────────
          _buildInfoSectionCard(
            title: 'Listing Status & Availability',
            subtitle: 'Admin verification and student booking toggle',
            icon: Icons.shield_outlined,
            cardBg: cardBg,
            borderColor: borderColor,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Listing Approval Status',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusChip(status: hostel.status),
                  ],
                ),
                Divider(height: 24, color: borderColor),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Portal Registration Number',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: (hostel.registrationNumber != null &&
                                  hostel.registrationNumber!.isNotEmpty)
                              ? AppColors.primary.withValues(alpha: 0.12)
                              : Colors.amber.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: (hostel.registrationNumber != null &&
                                    hostel.registrationNumber!.isNotEmpty)
                                ? AppColors.primary.withValues(alpha: 0.35)
                                : Colors.amber.shade700.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              (hostel.registrationNumber != null &&
                                      hostel.registrationNumber!.isNotEmpty)
                                  ? Icons.verified_rounded
                                  : Icons.hourglass_empty_rounded,
                              size: 15,
                              color: (hostel.registrationNumber != null &&
                                      hostel.registrationNumber!.isNotEmpty)
                                  ? AppColors.primary
                                  : Colors.amber.shade800,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                (hostel.registrationNumber != null &&
                                        hostel.registrationNumber!.isNotEmpty)
                                    ? hostel.registrationNumber!
                                    : 'Pending Admin Approval',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: (hostel.registrationNumber != null &&
                                          hostel.registrationNumber!.isNotEmpty)
                                      ? AppColors.primary
                                      : Colors.amber.shade800,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                Divider(height: 24, color: borderColor),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: innerBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: (hostel.isAvailable
                                  ? AppColors.success
                                  : Colors.grey)
                              .withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          hostel.isAvailable
                              ? Icons.check_circle_outline
                              : Icons.do_not_disturb_on_outlined,
                          size: 20,
                          color: hostel.isAvailable
                              ? AppColors.success
                              : Colors.grey,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              hostel.isAvailable
                                  ? 'Active for Bookings'
                                  : 'Hidden from Bookings',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: isDark ? Colors.white : const Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              hostel.isAvailable
                                  ? 'Students can search, view, and book beds in this hostel'
                                  : 'Hostel is currently unlisted and hidden from new bookings',
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Switch(
                        value: hostel.isAvailable,
                        activeColor: AppColors.success,
                        onChanged: (val) {
                          _hostelCtrl.updateHostel(
                              hostel.id, {'isAvailable': val});
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ── Basic Details Card ───────────────────────────────────────────
          _buildInfoSectionCard(
            title: 'Basic Information & Specs',
            subtitle: 'Pricing, city, occupancy preferences and rating',
            icon: Icons.list_alt_rounded,
            cardBg: cardBg,
            borderColor: borderColor,
            trailing: TextButton.icon(
              onPressed: () => Get.toNamed(
                AppRoutes.editHostel,
                arguments: hostel,
              ),
              icon: const Icon(Icons.edit, size: 16),
              label: const Text('Edit Details'),
            ),
            child: Column(
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth > 500;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        _buildDetailTile(
                          isWide: isWide,
                          constraints: constraints,
                          innerBg: innerBg,
                          borderColor: borderColor,
                          icon: Icons.payments_outlined,
                          label: 'Monthly Rent',
                          value: 'PKR ${hostel.rentPerMonth.toStringAsFixed(0)}',
                          valueColor: AppColors.primary,
                        ),
                        _buildDetailTile(
                          isWide: isWide,
                          constraints: constraints,
                          innerBg: innerBg,
                          borderColor: borderColor,
                          icon: Icons.location_city_outlined,
                          label: 'City',
                          value: hostel.city,
                        ),
                        _buildDetailTile(
                          isWide: isWide,
                          constraints: constraints,
                          innerBg: innerBg,
                          borderColor: borderColor,
                          icon: Icons.people_outline,
                          label: 'Gender Preference',
                          value: hostel.genderPreference,
                        ),
                        _buildDetailTile(
                          isWide: isWide,
                          constraints: constraints,
                          innerBg: innerBg,
                          borderColor: borderColor,
                          icon: Icons.star_rounded,
                          label: 'Rating & Reviews',
                          value:
                              '${hostel.averageRating.toStringAsFixed(1)} ★ (${hostel.totalReviews} reviews)',
                          iconColor: Colors.amber.shade700,
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: innerBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.pin_drop_outlined,
                          size: 20, color: AppColors.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Full Address',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              hostel.address,
                              style: TextStyle(
                                fontWeight: FontWeight.w500,
                                fontSize: 13,
                                color: isDark ? Colors.white : const Color(0xFF0F172A),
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
          const SizedBox(height: 20),

          // ── Description ──────────────────────────────────────────────────
          if (hostel.description.isNotEmpty) ...[
            _buildInfoSectionCard(
              title: 'Hostel Description',
              subtitle: 'Public overview presented to prospective students',
              icon: Icons.description_outlined,
              cardBg: cardBg,
              borderColor: borderColor,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: innerBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: borderColor),
                ),
                child: Text(
                  hostel.description,
                  style: TextStyle(
                    height: 1.5,
                    fontSize: 13,
                    color: isDark ? Colors.white70 : const Color(0xFF334155),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],

          // ── Facilities ───────────────────────────────────────────────────
          if (hostel.facilities.isNotEmpty) ...[
            _buildInfoSectionCard(
              title: 'Facilities & Amenities',
              subtitle: 'Services and features offered to hostel residents',
              icon: Icons.checklist_rounded,
              cardBg: cardBg,
              borderColor: borderColor,
              trailing: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${hostel.facilities.length} Amenities',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: hostel.facilities.map((facility) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: innerBg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: borderColor),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.check_circle_rounded,
                            size: 16, color: AppColors.primary),
                        const SizedBox(width: 8),
                        Text(
                          facility,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 20),
          ],

          // ── Map Location ─────────────────────────────────────────────────
          _buildInfoSectionCard(
            title: 'Location on Map',
            subtitle: 'Pinned coordinates for student navigation',
            icon: Icons.map_outlined,
            cardBg: cardBg,
            borderColor: borderColor,
            trailing: FilledButton.tonalIcon(
              onPressed: () =>
                  _openMaps(hostel.latitude, hostel.longitude),
              icon: const Icon(Icons.directions, size: 16),
              label: const Text('Directions'),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: borderColor),
                  borderRadius: BorderRadius.circular(12),
                ),
                height: 220,
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: LatLng(hostel.latitude, hostel.longitude),
                    initialZoom: 15,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.fyp',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: LatLng(hostel.latitude, hostel.longitude),
                          width: 44,
                          height: 44,
                          child: const Icon(Icons.location_pin,
                              color: Colors.redAccent, size: 44),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // ── Bookings for this specific hostel ────────────────────────────
          _buildInfoSectionCard(
            title: 'Hostel Bookings & Reservations',
            subtitle: 'Recent student reservations for this property',
            icon: Icons.calendar_month_outlined,
            cardBg: cardBg,
            borderColor: borderColor,
            trailing: InkWell(
              onTap: () => Get.toNamed(AppRoutes.ownerBookings),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'View All',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 14,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ),
            child: StreamBuilder<List<BookingModel>>(
              stream: _bookingService.getOwnerBookingsStream(hostel.ownerId),
              builder: (context, snap) {
                if (!snap.hasData) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                final hostelBookings = snap.data!
                    .where((b) => b.hostelId == hostel.id)
                    .toList();

                if (hostelBookings.isEmpty) {
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.event_seat_outlined,
                              size: 32, color: AppColors.primary),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'No bookings received for this hostel yet',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'When students reserve rooms or beds, reservations will appear here.',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return Column(
                  children: hostelBookings.take(5).map((booking) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: innerBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: borderColor),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: _letterColor(
                              booking.studentName.isNotEmpty
                                  ? booking.studentName[0]
                                  : 'S',
                            ),
                            child: Text(
                              booking.studentName.isNotEmpty
                                  ? booking.studentName[0].toUpperCase()
                                  : 'S',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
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
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${booking.roomNumber ?? "Room not assigned"} · ${DateFormat('MMM d, yyyy').format(booking.checkInDate)}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDark
                                        ? AppColors.darkTextSecondary
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          StatusChip(status: booking.status),
                        ],
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ),
          const SizedBox(height: 36),
        ],
      ),
    );
  }

  Widget _buildInfoSectionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color cardBg,
    required Color borderColor,
    required Widget child,
    Widget? trailing,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(icon, color: AppColors.primary, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                        ),
                      ),
                    ),
                    if (trailing != null) ...[
                      const SizedBox(width: 8),
                      trailing,
                    ],
                  ],
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Padding(
                    padding: const EdgeInsets.only(left: 44),
                    child: Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Divider(height: 1, color: borderColor),
          Padding(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ],
      ),
    );
  }

  Widget _buildDetailTile({
    required bool isWide,
    required BoxConstraints constraints,
    required Color innerBg,
    required Color borderColor,
    required IconData icon,
    required String label,
    required String value,
    Color? iconColor,
    Color? valueColor,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: isWide ? (constraints.maxWidth - 12) / 2 : constraints.maxWidth,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: innerBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: iconColor ?? AppColors.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: valueColor ?? (isDark ? Colors.white : const Color(0xFF0F172A)),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 10),
          Text(
            '$label: ',
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }


  // ── Manual Bed Allocation Dialog (Owner) ──────────────────────────────────
  void _showAllocateBedDialog(HostelModel hostel, RoomModel room, int bedIndex) {
    final nameCtrl = TextEditingController();
    Get.defaultDialog(
      title: 'Allocate Bed ${bedIndex + 1}',
      titleStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
      content: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${room.roomNumber} (${room.type})',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(
                labelText: 'Student / Resident Name',
                hintText: 'e.g. Ali Khan',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                prefixIcon: const Icon(Icons.person_outline),
              ),
              autofocus: true,
            ),
          ],
        ),
      ),
      textConfirm: 'Mark Occupied',
      textCancel: 'Cancel',
      confirmTextColor: Colors.white,
      buttonColor: AppColors.primary,
      onConfirm: () async {
        final studentName = nameCtrl.text.trim();
        if (studentName.isEmpty) {
          Get.snackbar('Required', 'Please enter resident name');
          return;
        }

        Get.back(); // Close dialog
        final success = await _hostelCtrl.manuallyAllocateBed(
          hostelId: hostel.id,
          room: room,
          bedIndex: bedIndex,
          studentName: studentName,
        );
        if (success) {
          Get.snackbar('Bed Allocated', 'Bed ${bedIndex + 1} marked occupied for $studentName');
        }

      }
,
    );
  }


  // ── Manual Bed Vacation Dialog (Owner) ───────────────────────────────────
  void _showVacateBedDialog(HostelModel hostel, RoomModel room, int bedIndex, String occupantName) {
    Get.defaultDialog(
      title: 'Vacate Bed ${bedIndex + 1}',
      titleStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
      middleText: 'Mark Bed ${bedIndex + 1} in ${room.roomNumber} as vacant?\n\nCurrent Resident: $occupantName',
      textConfirm: 'Mark Vacant',
      textCancel: 'Cancel',
      confirmTextColor: Colors.white,
      buttonColor: AppColors.warning,
      onConfirm: () async {
        Get.back(); // Close dialog
        final success = await _hostelCtrl.manuallyVacateBed(
          hostelId: hostel.id,
          room: room,
          bedIndex: bedIndex,
        );
        if (success) {
          Get.snackbar('Bed Vacated', 'Bed ${bedIndex + 1} is now vacant');
        }

      }
,
    );
  }

}
