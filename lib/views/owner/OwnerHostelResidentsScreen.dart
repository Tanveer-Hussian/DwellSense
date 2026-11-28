// ─────────────────────────────────────────────────────────────────────────────
// OwnerHostelResidentsScreen — Hostel statistics + active residents overview.
// Accessed via "View Details →" on the owner dashboard.
// Shows per-hostel stats and profiles of students with live (non-expired) bookings.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:fyp/controllers/AuthController.dart';
import 'package:fyp/controllers/ChatController.dart';
import 'package:fyp/controllers/HostelController.dart';
import 'package:fyp/models/BookingModel.dart';
import 'package:fyp/models/HostelModel.dart';
import 'package:fyp/models/UserModel.dart';
import 'package:fyp/routes/AppRoutes.dart';
import 'package:fyp/services/AuthService.dart';
import 'package:fyp/services/BookingService.dart';
import 'package:fyp/utils/AppColors.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class OwnerHostelResidentsScreen extends StatefulWidget {
  const OwnerHostelResidentsScreen({super.key});

  @override
  State<OwnerHostelResidentsScreen> createState() =>
      _OwnerHostelResidentsScreenState();
}

class _OwnerHostelResidentsScreenState
    extends State<OwnerHostelResidentsScreen> {
  final _bookingService = Get.find<BookingService>();
  final _authService    = Get.find<AuthService>();
  final _hostelCtrl     = Get.find<HostelController>();
  final _authCtrl       = Get.find<AuthController>();

  // hostelId → active bookings
  final Map<String, List<BookingModel>> _bookingsByHostel = {};
  // studentId → user profile
  final Map<String, UserModel?>         _userCache        = {};
  bool _loading = true;

  // Web search and filter
  String _searchQuery = '';
  String? _selectedHostelId;

  @override
  void initState() {
    super.initState();
    _loadResidents();
  }

  Future<void> _loadResidents() async {
    setState(() => _loading = true);
    final hostels = _hostelCtrl.ownerHostels;

    // 1. Fetch all bookings for all hostels concurrently
    await Future.wait(hostels.map((h) async {
      _bookingsByHostel[h.id] =
          await _bookingService.getActiveBookingsByHostel(h.id);
    }));

    // 2. Collect unique missing student profiles
    final missingStudentIds = <String>{};
    for (final bookings in _bookingsByHostel.values) {
      for (final b in bookings) {
        if (!_userCache.containsKey(b.studentId)) {
          missingStudentIds.add(b.studentId);
        }
      }
    }

    // 3. Fetch all missing profiles concurrently
    await Future.wait(missingStudentIds.map((id) async {
      _userCache[id] = await _authService.getUserById(id);
    }));

    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final hostels = _hostelCtrl.ownerHostels;
    final totalActive = _bookingsByHostel.values
        .fold<int>(0, (sum, list) => sum + list.length);

    // If NOT web (e.g. mobile app), retain exact original mobile UI with zero impact
    if (!kIsWeb) {
      return _buildMobileScaffold(context, hostels, totalActive);
    }

    // On Web, render modern desktop dashboard experience
    return _buildWebScaffold(context, hostels, totalActive);
  }

  // ── Original Mobile Layout (Preserved Exactly for App) ────────────────────
  Widget _buildMobileScaffold(
      BuildContext context, List<HostelModel> hostels, int totalActive) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: const Text('Hostel Details & Residents'),
        
        foregroundColor: Colors.white,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadResidents,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // ── Summary banner ─────────────────────────────────────────
                  _SummaryBanner(
                    totalHostels: hostels.length,
                    totalResidents: totalActive,
                    totalCapacity: hostels.fold(
                        0, (s, h) => s + h.totalCapacity),
                    totalVacant: hostels.fold(
                        0, (s, h) => s + h.totalVacancies),
                  ),
                  const SizedBox(height: 20),

                  // ── Per-hostel sections ────────────────────────────────────
                  ...hostels.map((hostel) {
                    final residents = _bookingsByHostel[hostel.id] ?? [];
                    return _HostelSection(
                      hostel: hostel,
                      residents: residents,
                      userCache: _userCache,
                      ownerId: _authCtrl.currentUser.value?.uid ?? '',
                    );
                  }),
                ],
              ),
            ),
    );
  }

  // ── Enhanced Web Dashboard Layout ─────────────────────────────────────────
  Widget _buildWebScaffold(
      BuildContext context, List<HostelModel> hostels, int totalActive) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final totalCapacity = hostels.fold<int>(0, (s, h) => s + h.totalCapacity);
    final totalVacant = hostels.fold<int>(0, (s, h) => s + h.totalVacancies);
    final totalOccupied = (totalCapacity - totalVacant).clamp(0, totalCapacity);
    final occupancyPct =
        totalCapacity == 0 ? 0.0 : totalOccupied / totalCapacity;

    final filteredHostels = _selectedHostelId == null
        ? hostels
        : hostels.where((h) => h.id == _selectedHostelId).toList();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        title: Row(
          children: [
            const Icon(Icons.apartment_rounded, color: Colors.white, size: 22),
            const SizedBox(width: 10),
            const Text(
              'Hostel Details & Residents',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                ' Properties',
                style: const TextStyle(fontSize: 11, color: Colors.white),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh Data',
            onPressed: _loading ? null : _loadResidents,
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1160),
                child: ListView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                  children: [
                    // ── Web Executive Stats Cards Grid ───────────────────────
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final isWide = constraints.maxWidth > 780;
                        final cardWidth = isWide
                            ? (constraints.maxWidth - (16 * 3)) / 4
                            : (constraints.maxWidth - 16) / 2;

                        return Wrap(
                          spacing: 16,
                          runSpacing: 16,
                          children: [
                            _WebStatCard(
                              width: cardWidth,
                              title: 'Total Hostels',
                              value: '${hostels.length}',
                              subtitle: 'Active properties',
                              icon: Icons.domain_rounded,
                              iconColor: AppColors.primary,
                              isDark: isDark,
                            ),
                            _WebStatCard(
                              width: cardWidth,
                              title: 'Active Residents',
                              value: '$totalActive',
                              subtitle: 'Current tenants',
                              icon: Icons.people_alt_rounded,
                              iconColor: Colors.blueAccent,
                              isDark: isDark,
                            ),
                            _WebStatCard(
                              width: cardWidth,
                              title: 'Vacant Beds',
                              value: '$totalVacant',
                              subtitle: 'Ready to book',
                              icon: Icons.bed_rounded,
                              iconColor: AppColors.success,
                              isDark: isDark,
                            ),
                            _WebStatCard(
                              width: cardWidth,
                              title: 'Occupancy Rate',
                              value:
                                  '${(occupancyPct * 100).toStringAsFixed(0)}%',
                              subtitle:
                                  '$totalOccupied / $totalCapacity beds filled',
                              icon: Icons.pie_chart_rounded,
                              iconColor: Colors.orangeAccent,
                              progressValue: occupancyPct,
                              isDark: isDark,
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 24),

                    // ── Web Search & Filter Bar ──────────────────────────────
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF2C2C2C)
                              : const Color(0xFFE9ECEF),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              onChanged: (val) =>
                                  setState(() => _searchQuery = val.trim()),
                              decoration: InputDecoration(
                                hintText:
                                    'Search resident by student name, room, university...',
                                prefixIcon: const Icon(Icons.search, size: 20),
                                suffixIcon: _searchQuery.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(Icons.clear, size: 18),
                                        onPressed: () =>
                                            setState(() => _searchQuery = ''),
                                      )
                                    : null,
                                isDense: true,
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Container(
                            height: 28,
                            width: 1,
                            color: isDark
                                ? const Color(0xFF333333)
                                : const Color(0xFFE2E8F0),
                          ),
                          const SizedBox(width: 16),
                          DropdownButtonHideUnderline(
                            child: DropdownButton<String?>(
                              value: _selectedHostelId,
                              dropdownColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                              style: TextStyle(
                                fontSize: 13,
                                color: isDark ? Colors.white : const Color(0xFF0F172A),
                              ),
                              hint: Text('Filter by Hostel',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                                  )),
                              items: [
                                DropdownMenuItem<String?>(
                                  value: null,
                                  child: Text(
                                    'All Hostels (Overview)',
                                    style: TextStyle(color: isDark ? Colors.white : const Color(0xFF0F172A)),
                                  ),
                                ),
                                ...hostels.map(
                                  (h) => DropdownMenuItem<String?>(
                                    value: h.id,
                                    child: Text(
                                      h.name,
                                      style: TextStyle(color: isDark ? Colors.white : const Color(0xFF0F172A)),
                                    ),
                                  ),
                                ),
                              ],
                              onChanged: (val) =>
                                  setState(() => _selectedHostelId = val),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // ── Web Hostel Sections ──────────────────────────────────
                    if (filteredHostels.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(40),
                        alignment: Alignment.center,
                        child: const Text('No matching hostels found.'),
                      )
                    else
                      ...filteredHostels.map((hostel) {
                        final allResidents =
                            _bookingsByHostel[hostel.id] ?? [];
                        final matchingResidents = allResidents.where((booking) {
                          if (_searchQuery.isEmpty) return true;
                          final student = _userCache[booking.studentId];
                          final q = _searchQuery.toLowerCase();
                          final sName = (student?.name ?? booking.studentName)
                              .toLowerCase();
                          final uName =
                              (student?.university ?? '').toLowerCase();
                          final rNum = (booking.roomNumber ?? '').toLowerCase();
                          final bNum = (booking.bedNumber ?? '').toLowerCase();
                          return sName.contains(q) ||
                              uName.contains(q) ||
                              rNum.contains(q) ||
                              bNum.contains(q);
                        }).toList();

                        return _WebHostelCard(
                          hostel: hostel,
                          residents: matchingResidents,
                          totalHostelResidents: allResidents.length,
                          userCache: _userCache,
                          ownerId: _authCtrl.currentUser.value?.uid ?? '',
                          isDark: isDark,
                        );
                      }),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
    );
  }
}


// ── Web Metric KPI Card ──────────────────────────────────────────────────────
class _WebStatCard extends StatelessWidget {
  final double width;
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final double? progressValue;
  final bool isDark;

  const _WebStatCard({
    required this.width,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    this.progressValue,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF2C2C2C) : const Color(0xFFE9ECEF),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 20, color: iconColor),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 4),
          if (progressValue != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progressValue,
                minHeight: 5,
                backgroundColor: isDark
                    ? const Color(0xFF2A2A2A)
                    : const Color(0xFFE2E8F0),
                valueColor: AlwaysStoppedAnimation<Color>(iconColor),
              ),
            ),
            const SizedBox(height: 6),
          ],
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Web Hostel Section Card ──────────────────────────────────────────────────
class _WebHostelCard extends StatefulWidget {
  final HostelModel hostel;
  final List<BookingModel> residents;
  final int totalHostelResidents;
  final Map<String, UserModel?> userCache;
  final String ownerId;
  final bool isDark;

  const _WebHostelCard({
    required this.hostel,
    required this.residents,
    required this.totalHostelResidents,
    required this.userCache,
    required this.ownerId,
    required this.isDark,
  });

  @override
  State<_WebHostelCard> createState() => _WebHostelCardState();
}

class _WebHostelCardState extends State<_WebHostelCard> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final h = widget.hostel;
    final occupied =
        (h.totalCapacity - h.totalVacancies).clamp(0, h.totalCapacity);
    final cardBg = widget.isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final borderColor =
        widget.isDark ? const Color(0xFF2C2C2C) : const Color(0xFFE9ECEF);
    final innerBg =
        widget.isDark ? const Color(0xFF252525) : const Color(0xFFF8F9FA);

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: widget.isDark ? 0.2 : 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          // ── Header bar ───────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.apartment_rounded,
                      color: AppColors.primary, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              h.name,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: widget.isDark ? Colors.white : const Color(0xFF0F172A),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: widget.isDark
                                  ? const Color(0xFF2A2A2A)
                                  : const Color(0xFFEDF2F7),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              h.city,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: widget.isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'PKR ${h.rentPerMonth.toStringAsFixed(0)}/mo',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          _MiniStat(
                            icon: Icons.people_alt_rounded,
                            label:
                                '${widget.totalHostelResidents} Active Residents',
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 16),
                          _MiniStat(
                            icon: Icons.bed_rounded,
                            label: '$occupied/${h.totalCapacity} Beds',
                            color: Colors.indigoAccent,
                          ),
                          const SizedBox(width: 16),
                          _MiniStat(
                            icon: Icons.meeting_room_rounded,
                            label: '${h.rooms.length} Rooms',
                            color: AppColors.success,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                FilledButton.tonalIcon(
                  onPressed: () => Get.toNamed(
                    AppRoutes.ownerHostelDetail,
                    arguments: h,
                  ),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.open_in_new_rounded, size: 15),
                  label: const Text(
                    'Hostel Details',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: _expanded ? 'Collapse' : 'Expand',
                  icon: Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                  ),
                  onPressed: () => setState(() => _expanded = !_expanded),
                ),
              ],
            ),
          ),

          // ── Residents list ───────────────────────────────────────────────
          if (_expanded) ...[
            Divider(height: 1, color: borderColor),
            if (widget.residents.isEmpty)
              Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded,
                        size: 20, color: AppColors.textSecondary),
                    const SizedBox(width: 10),
                    Text(
                      widget.totalHostelResidents == 0
                          ? 'No active residents booked in this hostel yet.'
                          : 'No residents matching current search query.',
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 13),
                    ),
                  ],
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: widget.residents.map((booking) {
                    final student = widget.userCache[booking.studentId];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: innerBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: borderColor),
                      ),
                      child: _ResidentTile(
                        booking: booking,
                        student: student,
                        ownerId: widget.ownerId,
                      ),
                    );
                  }).toList(),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

// ── Summary banner across all hostels ────────────────────────────────────────
class _SummaryBanner extends StatelessWidget {
  final int totalHostels;
  final int totalResidents;
  final int totalCapacity;
  final int totalVacant;

  const _SummaryBanner({
    required this.totalHostels,
    required this.totalResidents,
    required this.totalCapacity,
    required this.totalVacant,
  });

  @override
  Widget build(BuildContext context) {
    final occupied = (totalCapacity - totalVacant).clamp(0, totalCapacity);
    final occupancyPct = totalCapacity == 0
        ? 0.0
        : occupied / totalCapacity;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Overall Statistics',
              style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          Row(
            children: [
              _BannerStat(label: 'Hostels',   value: '$totalHostels'),
              _BannerStat(label: 'Residents', value: '$totalResidents'),
              _BannerStat(label: 'Vacant Beds', value: '$totalVacant'),
              _BannerStat(
                  label: 'Occupancy',
                  value: '${(occupancyPct * 100).toStringAsFixed(0)}%'),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: occupancyPct,
              minHeight: 6,
              backgroundColor: Colors.white24,
              valueColor:
                  const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$occupied of $totalCapacity beds occupied',
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _BannerStat extends StatelessWidget {
  final String label;
  final String value;
  const _BannerStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          children: [
            Text(value,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold)),
            Text(label,
                style: const TextStyle(
                    color: Colors.white70, fontSize: 10),
                textAlign: TextAlign.center),
          ],
        ),
      );
}

// ── Per-hostel collapsible section ────────────────────────────────────────────
class _HostelSection extends StatefulWidget {
  final HostelModel hostel;
  final List<BookingModel> residents;
  final Map<String, UserModel?> userCache;
  final String ownerId;

  const _HostelSection({
    required this.hostel,
    required this.residents,
    required this.userCache,
    required this.ownerId,
  });

  @override
  State<_HostelSection> createState() => _HostelSectionState();
}

class _HostelSectionState extends State<_HostelSection> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final h = widget.hostel;
    final occupied =
        (h.totalCapacity - h.totalVacancies).clamp(0, h.totalCapacity);

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 2,
      child: Column(
        children: [
          // ── Hostel header ──────────────────────────────────────────────
          InkWell(
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(14)),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(h.name,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 16)),
                      ),
                      Icon(
                        _expanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        color: AppColors.textSecondary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text('${h.city} · PKR ${h.rentPerMonth.toStringAsFixed(0)}/mo',
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 13)),
                  const SizedBox(height: 10),
                  // Mini stats row
                  Row(
                    children: [
                      _MiniStat(
                          icon: Icons.people_outline,
                          label:
                              '${widget.residents.length} Active Residents',
                          color: AppColors.primary),
                      const SizedBox(width: 12),
                      _MiniStat(
                          icon: Icons.bed_outlined,
                          label: '$occupied/${h.totalCapacity} Beds',
                          color: Colors.indigo),
                      const SizedBox(width: 12),
                      _MiniStat(
                          icon: Icons.meeting_room_outlined,
                          label: '${h.rooms.length} Rooms',
                          color: AppColors.success),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // ── Residents list (collapsible) ───────────────────────────────
          if (_expanded) ...[
            const Divider(height: 1),
            if (widget.residents.isEmpty)
              const Padding(
                padding:
                    EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                child: Row(
                  children: [
                    Icon(Icons.info_outline,
                        size: 18, color: AppColors.textSecondary),
                    SizedBox(width: 8),
                    Text('No active residents at the moment.',
                        style:
                            TextStyle(color: AppColors.textSecondary)),
                  ],
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: widget.residents.length,
                separatorBuilder: (_, __) =>
                    const Divider(height: 1, indent: 16, endIndent: 16),
                itemBuilder: (_, i) {
                  final booking = widget.residents[i];
                  final student =
                      widget.userCache[booking.studentId];
                  return _ResidentTile(
                    booking: booking,
                    student: student,
                    ownerId: widget.ownerId,
                  );
                },
              ),
          ],
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _MiniStat(
      {required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: color)),
        ],
      );
}

// ── Individual resident card ──────────────────────────────────────────────────
class _ResidentTile extends StatefulWidget {
  final BookingModel booking;
  final UserModel?   student;
  final String       ownerId;

  const _ResidentTile({
    required this.booking,
    required this.student,
    required this.ownerId,
  });

  @override
  State<_ResidentTile> createState() => _ResidentTileState();
}

class _ResidentTileState extends State<_ResidentTile> {
  bool _messaging = false;

  Future<void> _openChat() async {
    if (_messaging) return;
    setState(() => _messaging = true);

    try {
      final chatCtrl  = Get.find<ChatController>();
      final authCtrl  = Get.find<AuthController>();
      final hostelCtrl = Get.find<HostelController>();

      final hostel = hostelCtrl.ownerHostels
          .firstWhereOrNull((h) => h.id == widget.booking.hostelId);

      final name = widget.student?.name.isNotEmpty == true
          ? widget.student!.name
          : widget.booking.studentName;

      final roomId = await chatCtrl.startOwnerStudentConversation(
        ownerId:     authCtrl.currentUser.value?.uid ?? '',
        ownerName:   authCtrl.currentUser.value?.name ?? 'Owner',
        studentId:   widget.booking.studentId,
        studentName: name,
        hostelId:    widget.booking.hostelId,
        hostelName:  hostel?.name ?? widget.booking.hostelName,
      );

      if (!mounted) return;
      Get.toNamed(AppRoutes.chatConversation, arguments: {
        'roomId'      : roomId,
        'title'       : name,
        'chatType'    : 'owner_student',
        'recipientId' : widget.booking.studentId,
        'hostelName'  : hostel?.name ?? widget.booking.hostelName,
      });
    } catch (e) {
      Get.snackbar(
        'Connection Error',
        'Could not open chat. Please check your internet and try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.error.withValues(alpha: 0.9),
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
        mainButton: TextButton(
          onPressed: _openChat,
          child: const Text('Retry',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      );
    } finally {
      if (mounted) setState(() => _messaging = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final booking = widget.booking;
    final student = widget.student;

    final fmt           = DateFormat('MMM dd, yyyy');
    final daysRemaining = booking.checkOutDate
        .difference(DateTime.now())
        .inDays
        .clamp(0, 9999);
    final isExpiringSoon = daysRemaining <= 7;
    final initials = (student?.name.isNotEmpty == true)
        ? student!.name[0].toUpperCase()
        : booking.studentName.isNotEmpty
            ? booking.studentName[0].toUpperCase()
            : '?';
    final name       = student?.name       ?? booking.studentName;
    final university = student?.university ?? '—';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar
          CircleAvatar(
            radius: 24,
            backgroundColor: AppColors.primary.withValues(alpha: 0.12),
            backgroundImage: (student?.profileImage != null &&
                    student!.profileImage!.isNotEmpty)
                ? NetworkImage(student.profileImage!)
                : null,
            child: (student?.profileImage == null ||
                    student!.profileImage!.isEmpty)
                ? Text(initials,
                    style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold))
                : null,
          ),
          const SizedBox(width: 12),

          // Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 2),
                Row(
                  children: [
                    const Icon(Icons.school_outlined,
                        size: 12, color: AppColors.textSecondary),
                    const SizedBox(width: 3),
                    Expanded(
                      child: Text(university,
                          style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary),
                          overflow: TextOverflow.ellipsis),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 10,
                  runSpacing: 4,
                  children: [
                    _DateChip(
                        icon: Icons.login_rounded,
                        label: 'Check-in: ${fmt.format(booking.checkInDate)}',
                        color: AppColors.success),
                    _DateChip(
                        icon: Icons.logout_rounded,
                        label: 'Check-out: ${fmt.format(booking.checkOutDate)}',
                        color: AppColors.error),
                    _DateChip(
                        icon: Icons.hourglass_bottom_rounded,
                        label: isExpiringSoon
                            ? '$daysRemaining days left ⚠'
                            : '$daysRemaining days left',
                        color: isExpiringSoon
                            ? AppColors.warning
                            : AppColors.primary),
                  ],
                ),
                const SizedBox(height: 6),
                if (booking.roomNumber != null || booking.bedNumber != null)
                  Text(
                    [
                      if (booking.roomNumber != null) booking.roomNumber!,
                      if (booking.bedNumber != null) booking.bedNumber!,
                    ].join(' · '),
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.textSecondary),
                  ),
              ],
            ),
          ),

          // Message button
          _messaging
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: AppColors.primary),
                  ),
                )
              : IconButton(
                  onPressed: _openChat,
                  icon: const Icon(Icons.chat_bubble_outline_rounded,
                      color: AppColors.primary),
                  tooltip: 'Message $name',
                ),
        ],
      ),
    );
  }
}

class _DateChip extends StatelessWidget {
  final IconData icon;
  final String   label;
  final Color    color;
  const _DateChip(
      {required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 3),
          Text(label,
              style: TextStyle(
                  fontSize: 11,
                  color: color,
                  fontWeight: FontWeight.w600)),
        ],
      );
}


