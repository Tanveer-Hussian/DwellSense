// lib/views/owner/OwnerComplaintsScreen.dart
// ─────────────────────────────────────────────────────────────────────────────
// FR-7.2: Owner responds to complaints from residents.
// • Modern, professional Web View with KPI cards, search, filters & cards
// • Mobile view 100% preserved as-is for Native App
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:fyp/controllers/ComplaintController.dart';
import 'package:fyp/models/ComplaintModel.dart';
import 'package:fyp/utils/AppColors.dart';
import 'package:fyp/utils/AppConstants.dart';
import 'package:fyp/utils/Responsive.dart';
import 'package:fyp/views/shared Widgets/StatusChip.dart' show StatusChip;
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class OwnerComplaintsScreen extends StatelessWidget {
  final bool isTab;
  const OwnerComplaintsScreen({super.key, this.isTab = false});

  @override
  Widget build(BuildContext context) {
    if (kIsWeb && Responsive.isWide(context)) {
      return _OwnerComplaintsWebView(isTab: isTab);
    }
    return _OwnerComplaintsMobileView(isTab: isTab);
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// ── MODERN WEB COMPLAINTS EXPERIENCE (WEB / DESKTOP ONLY) ────────────────────
// ═════════════════════════════════════════════════════════════════════════════

class _OwnerComplaintsWebView extends StatefulWidget {
  final bool isTab;
  const _OwnerComplaintsWebView({required this.isTab});

  @override
  State<_OwnerComplaintsWebView> createState() =>
      _OwnerComplaintsWebViewState();
}

class _OwnerComplaintsWebViewState extends State<_OwnerComplaintsWebView> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _selectedFilter = 'all'; // 'all' | 'pending' | 'in_progress' | 'resolved'
  final ComplaintController _ctrl = Get.find<ComplaintController>();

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
                final complaints = _ctrl.myComplaints;
                final pending = complaints
                    .where((c) => c.status == AppConstants.complaintPending)
                    .toList();
                final inProgress = complaints
                    .where((c) => c.status == AppConstants.complaintInProgress)
                    .toList();
                final resolved = complaints
                    .where((c) => c.status == AppConstants.complaintResolved)
                    .toList();

                // Search & Filter
                final query = _searchCtrl.text.toLowerCase().trim();
                final filtered = complaints.where((c) {
                  final matchesQuery = query.isEmpty ||
                      c.title.toLowerCase().contains(query) ||
                      c.description.toLowerCase().contains(query) ||
                      c.studentName.toLowerCase().contains(query) ||
                      c.hostelName.toLowerCase().contains(query);

                  if (!matchesQuery) return false;

                  if (_selectedFilter == 'pending') {
                    return c.status == AppConstants.complaintPending;
                  } else if (_selectedFilter == 'in_progress') {
                    return c.status == AppConstants.complaintInProgress;
                  } else if (_selectedFilter == 'resolved') {
                    return c.status == AppConstants.complaintResolved;
                  }
                  return true;
                }).toList();

                // Sort: pending first, then in_progress, then by createdAt desc
                filtered.sort((a, b) {
                  int rank(String s) {
                    if (s == AppConstants.complaintPending) return 0;
                    if (s == AppConstants.complaintInProgress) return 1;
                    return 2;
                  }

                  final rA = rank(a.status);
                  final rB = rank(b.status);
                  if (rA != rB) return rA.compareTo(rB);
                  return b.createdAt.compareTo(a.createdAt);
                });

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── 1. Page Header ─────────────────────────────────────
                    _buildHeader(context, isDark, complaints.length),
                    const SizedBox(height: 24),

                    // ── 2. KPI Metrics Row ─────────────────────────────────
                    _buildMetricsRow(
                      context,
                      isDark: isDark,
                      total: complaints.length,
                      pending: pending.length,
                      inProgress: inProgress.length,
                      resolved: resolved.length,
                    ),
                    const SizedBox(height: 24),

                    // ── 3. Search & Filter Bar ─────────────────────────────
                    _buildFilterToolbar(
                      context,
                      isDark: isDark,
                      totalCount: complaints.length,
                      pendingCount: pending.length,
                      inProgressCount: inProgress.length,
                      resolvedCount: resolved.length,
                    ),
                    const SizedBox(height: 20),

                    // ── 4. Complaints List ─────────────────────────────────
                    if (filtered.isEmpty)
                      _buildEmptyState(isDark)
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 16),
                        itemBuilder: (context, i) {
                          return _WebComplaintCard(
                            complaint: filtered[i],
                            isDark: isDark,
                            ctrl: _ctrl,
                            onRespond: () => _showWebRespondModal(
                              context,
                              filtered[i],
                              _ctrl,
                              isDark,
                            ),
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
              Icons.support_agent_rounded,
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
                      'Resident Complaints & Maintenance',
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
                        'Support & Care',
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
                  'Track resident grievances, provide prompt updates, and ensure quality hostel living conditions.',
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
    required int inProgress,
    required int resolved,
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
              title: 'Total Complaints',
              value: '$total',
              subtitle: 'All reported issues',
              icon: Icons.all_inbox_rounded,
              color: const Color(0xFF007A85),
              isDark: isDark,
              onTap: () => setState(() => _selectedFilter = 'all'),
            ),
          ),
          SizedBox(
            width: cardWidth,
            child: _buildMetricCard(
              title: 'Pending Action',
              value: '$pending',
              subtitle: pending > 0 ? 'Awaiting your review' : 'No pending tickets',
              icon: Icons.pending_actions_rounded,
              color: const Color(0xFFD97706),
              isDark: isDark,
              badgeText: pending > 0 ? 'Urgent' : null,
              onTap: () => setState(() => _selectedFilter = 'pending'),
            ),
          ),
          SizedBox(
            width: cardWidth,
            child: _buildMetricCard(
              title: 'In Progress',
              value: '$inProgress',
              subtitle: 'Being investigated',
              icon: Icons.autorenew_rounded,
              color: const Color(0xFF2563EB),
              isDark: isDark,
              onTap: () => setState(() => _selectedFilter = 'in_progress'),
            ),
          ),
          SizedBox(
            width: cardWidth,
            child: _buildMetricCard(
              title: 'Resolved',
              value: '$resolved',
              subtitle: 'Satisfied residents',
              icon: Icons.task_alt_rounded,
              color: const Color(0xFF059669),
              isDark: isDark,
              onTap: () => setState(() => _selectedFilter = 'resolved'),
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
    required int inProgressCount,
    required int resolvedCount,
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
                hintText: 'Search by issue, student, hostel...',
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
              _buildFilterChip('in_progress', 'In Progress ($inProgressCount)', isDark),
              _buildFilterChip('resolved', 'Resolved ($resolvedCount)', isDark),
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
              color: const Color(0xFF059669).withOpacity(0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.task_alt_rounded,
              size: 44,
              color: Color(0xFF059669),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'No Complaints Found',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : const Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _searchCtrl.text.isNotEmpty
                ? 'No issues match your current search query.'
                : 'All complaints under this status are handled or none exist.',
            style: TextStyle(
              fontSize: 13,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }

  // ── Response Modal Dialog ──────────────────────────────────────────────────
  void _showWebRespondModal(
    BuildContext context,
    ComplaintModel complaint,
    ComplaintController ctrl,
    bool isDark,
  ) {
    final responseCtrl =
        TextEditingController(text: complaint.ownerResponse ?? '');
    String selectedStatus = complaint.status == 'pending'
        ? AppConstants.complaintInProgress
        : (complaint.status == 'in_progress'
            ? AppConstants.complaintResolved
            : AppConstants.complaintResolved);

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          backgroundColor: isDark ? const Color(0xFF19222C) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF007A85).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.reply_rounded,
                    color: Color(0xFF007A85), size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Respond to Issue',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
              ),
            ],
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Summary of complaint
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF0F171E)
                        : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isDark
                          ? const Color(0xFF263340)
                          : const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        complaint.title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : const Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Reported by ${complaint.studentName} • ${complaint.hostelName}',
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
                const SizedBox(height: 16),

                // Response text field
                Text(
                  'Your Response:',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: responseCtrl,
                  maxLines: 4,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: isDark ? Colors.white : const Color(0xFF1E293B),
                  ),
                  decoration: InputDecoration(
                    hintText:
                        'e.g. Electrician has been notified and will resolve by 4 PM...',
                    filled: true,
                    fillColor: isDark
                        ? const Color(0xFF0F171E)
                        : const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                        color: isDark
                            ? const Color(0xFF263340)
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Update Status dropdown
                Text(
                  'Update Complaint Status:',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF0F171E)
                        : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isDark
                          ? const Color(0xFF263340)
                          : const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedStatus,
                      isExpanded: true,
                      dropdownColor:
                          isDark ? const Color(0xFF19222C) : Colors.white,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: isDark ? Colors.white : const Color(0xFF1E293B),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'in_progress',
                          child: Row(
                            children: [
                              Icon(Icons.autorenew_rounded,
                                  size: 16, color: Color(0xFF2563EB)),
                              SizedBox(width: 8),
                              Text('In Progress (Working on it)'),
                            ],
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'resolved',
                          child: Row(
                            children: [
                              Icon(Icons.task_alt_rounded,
                                  size: 16, color: Color(0xFF059669)),
                              SizedBox(width: 8),
                              Text('Resolved (Issue Fixed)'),
                            ],
                          ),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          setModalState(() => selectedStatus = v);
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          actionsPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          actions: [
            TextButton(
              onPressed: () => Get.back(),
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: isDark
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFF64748B),
                ),
              ),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Get.back();
                ctrl.respondToComplaint(
                  complaint,
                  responseCtrl.text.trim(),
                  selectedStatus,
                );
              },
              icon: const Icon(Icons.send_rounded, size: 16),
              label: const Text('Send Response'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF007A85),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 11),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// ── WEB COMPLAINT CARD ───────────────────────────────────────────────────────
// ═════════════════════════════════════════════════════════════════════════════

class _WebComplaintCard extends StatelessWidget {
  final ComplaintModel complaint;
  final bool isDark;
  final ComplaintController ctrl;
  final VoidCallback onRespond;

  const _WebComplaintCard({
    required this.complaint,
    required this.isDark,
    required this.ctrl,
    required this.onRespond,
  });

  IconData _categoryIcon(String title) {
    final lower = title.toLowerCase();
    if (lower.contains('wifi') || lower.contains('internet')) {
      return Icons.wifi_rounded;
    } else if (lower.contains('water') || lower.contains('plumb') || lower.contains('leak')) {
      return Icons.water_drop_rounded;
    } else if (lower.contains('light') || lower.contains('electr') || lower.contains('power')) {
      return Icons.bolt_rounded;
    } else if (lower.contains('clean') || lower.contains('trash')) {
      return Icons.cleaning_services_rounded;
    } else if (lower.contains('noise') || lower.contains('sound')) {
      return Icons.volume_up_rounded;
    }
    return Icons.report_problem_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final isPending = complaint.status == AppConstants.complaintPending;
    final isResolved = complaint.status == AppConstants.complaintResolved;
    final catIcon = _categoryIcon(complaint.title);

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
          // ── Header: Title, Student info, Status ──────────────────────────
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isResolved
                        ? const Color(0xFF059669).withOpacity(0.12)
                        : (isPending
                            ? const Color(0xFFD97706).withOpacity(0.12)
                            : const Color(0xFF2563EB).withOpacity(0.12)),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    catIcon,
                    color: isResolved
                        ? const Color(0xFF059669)
                        : (isPending
                            ? const Color(0xFFD97706)
                            : const Color(0xFF2563EB)),
                    size: 24,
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
                              complaint.title,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : const Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          if (complaint.studentConfirmed) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFF059669).withOpacity(0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.verified_rounded,
                                      size: 12, color: Color(0xFF059669)),
                                  SizedBox(width: 4),
                                  Text(
                                    'Student Confirmed Fixed',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF059669),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.person_outline_rounded,
                            size: 14,
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : const Color(0xFF64748B),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            complaint.studentName,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? const Color(0xFFCBD5E1)
                                  : const Color(0xFF475569),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '•',
                            style: TextStyle(
                              color: isDark
                                  ? const Color(0xFF64748B)
                                  : const Color(0xFF94A3B8),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.apartment_rounded,
                            size: 14,
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : const Color(0xFF64748B),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            complaint.hostelName,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: isDark
                                  ? const Color(0xFF94A3B8)
                                  : const Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '•',
                            style: TextStyle(
                              color: isDark
                                  ? const Color(0xFF64748B)
                                  : const Color(0xFF94A3B8),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.access_time_rounded,
                            size: 14,
                            color: isDark
                                ? const Color(0xFF64748B)
                                : const Color(0xFF94A3B8),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            DateFormat('MMM dd, yyyy').format(complaint.createdAt),
                            style: TextStyle(
                              fontSize: 12,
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
                StatusChip(status: complaint.status),
              ],
            ),
          ),

          // ── Divider ──────────────────────────────────────────────────────
          Divider(
            height: 1,
            color: isDark ? const Color(0xFF263340) : const Color(0xFFF1F5F9),
          ),

          // ── Complaint Description ────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Text(
              complaint.description,
              style: TextStyle(
                fontSize: 14,
                height: 1.5,
                color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155),
              ),
            ),
          ),

          // ── Owner Response Box (if responded) ────────────────────────────
          if (complaint.ownerResponse != null &&
              complaint.ownerResponse!.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF0F171E)
                      : const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFF263340)
                        : const Color(0xFFBBF7D0),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.reply_all_rounded,
                            size: 16, color: Color(0xFF007A85)),
                        const SizedBox(width: 6),
                        Text(
                          'Your Official Response',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: isDark
                                ? const Color(0xFF38BDF8)
                                : const Color(0xFF0369A1),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          DateFormat('MMM dd, yyyy').format(complaint.updatedAt),
                          style: TextStyle(
                            fontSize: 11.5,
                            color: isDark
                                ? const Color(0xFF64748B)
                                : const Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      complaint.ownerResponse!,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.45,
                        color: isDark
                            ? Colors.white.withOpacity(0.9)
                            : const Color(0xFF1E293B),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          // ── Action Bar ───────────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF131B23) : const Color(0xFFF8FAFC),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(16),
              ),
              border: Border(
                top: BorderSide(
                  color: isDark ? const Color(0xFF263340) : const Color(0xFFF1F5F9),
                ),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (!isResolved)
                  ElevatedButton.icon(
                    onPressed: onRespond,
                    icon: const Icon(Icons.reply_rounded, size: 16),
                    label: Text(complaint.ownerResponse == null
                        ? 'Respond to Issue'
                        : 'Update Response'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF007A85),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  )
                else
                  OutlinedButton.icon(
                    onPressed: onRespond,
                    icon: const Icon(Icons.edit_note_rounded, size: 16),
                    label: const Text('Edit Resolution Details'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF007A85),
                      side: const BorderSide(color: Color(0xFF007A85)),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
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
}

// ═════════════════════════════════════════════════════════════════════════════
// ── MODERN MOBILE COMPLAINTS EXPERIENCE (MOBILE APP ONLY) ─────────────────────
// ═════════════════════════════════════════════════════════════════════════════

class _OwnerComplaintsMobileView extends StatefulWidget {
  final bool isTab;
  const _OwnerComplaintsMobileView({required this.isTab});

  @override
  State<_OwnerComplaintsMobileView> createState() =>
      _OwnerComplaintsMobileViewState();
}

class _OwnerComplaintsMobileViewState extends State<_OwnerComplaintsMobileView> {
  final ComplaintController _ctrl = Get.find<ComplaintController>();
  int _selectedFilter = 0; // 0: All, 1: Pending, 2: In Progress, 3: Resolved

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
        final all = _ctrl.myComplaints;
        final pending = all
            .where((c) => c.status == AppConstants.complaintPending || c.status == 'pending')
            .toList();
        final inProgress = all
            .where((c) => c.status == AppConstants.complaintInProgress || c.status == 'in_progress')
            .toList();
        final resolved = all
            .where((c) => c.status == AppConstants.complaintResolved || c.status == 'resolved')
            .toList();

        final List<ComplaintModel> filteredComplaints;
        switch (_selectedFilter) {
          case 1:
            filteredComplaints = pending;
            break;
          case 2:
            filteredComplaints = inProgress;
            break;
          case 3:
            filteredComplaints = resolved;
            break;
          default:
            filteredComplaints = all;
        }

        final unresolvedCount = pending.length + inProgress.length;

        return CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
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
                  24,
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
                                'Resident Complaints',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Review & resolve tenant service requests',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (unresolvedCount > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEF4444),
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
                                const Icon(Icons.error_outline_rounded,
                                    size: 13, color: Colors.white),
                                const SizedBox(width: 4),
                                Text(
                                  '$unresolvedCount Active',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.white30, width: 1),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.check_circle_rounded,
                                    size: 13, color: Color(0xFF34D399)),
                                SizedBox(width: 4),
                                Text(
                                  'All Clear',
                                  style: TextStyle(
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

                    // ── Filter Pills Row inside Header ───────────────────────
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildFilterTab(0, 'All', all.length),
                          const SizedBox(width: 8),
                          _buildFilterTab(1, 'Pending', pending.length,
                              badgeColor: const Color(0xFFEF4444)),
                          const SizedBox(width: 8),
                          _buildFilterTab(2, 'In Progress', inProgress.length,
                              badgeColor: const Color(0xFF3B82F6)),
                          const SizedBox(width: 8),
                          _buildFilterTab(3, 'Resolved', resolved.length,
                              badgeColor: const Color(0xFF10B981)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Section Title ────────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Row(
                  children: [
                    Container(
                      width: 3.5,
                      height: 15,
                      decoration: BoxDecoration(
                        color: const Color(0xFF007A85),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'TICKETS (${filteredComplaints.length})',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF64748B),
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Complaints List or Empty State ───────────────────────────────
            if (filteredComplaints.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final c = filteredComplaints[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _MobileComplaintCard(
                          complaint: c,
                          avatarBg: _avatarColor(c.studentName),
                          onRespond: () => _showMobileRespondDialog(context, c),
                        ),
                      );
                    },
                    childCount: filteredComplaints.length,
                  ),
                ),
              )
            else
              SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.all(24),
                  padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981).withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.verified_rounded,
                          size: 44,
                          color: Color(0xFF10B981),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _selectedFilter == 0
                            ? 'All Clear! No Complaints'
                            : 'No ${_filterName(_selectedFilter)} Complaints',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _selectedFilter == 0
                            ? 'There are currently no active complaints for any of your properties.'
                            : 'There are no complaints under this status filter.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF64748B),
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      }),
    );
  }

  String _filterName(int index) {
    switch (index) {
      case 1:
        return 'Pending';
      case 2:
        return 'In Progress';
      case 3:
        return 'Resolved';
      default:
        return '';
    }
  }

  Widget _buildFilterTab(int index, String label, int count,
      {Color? badgeColor}) {
    final isSelected = _selectedFilter == index;

    return GestureDetector(
      onTap: () => setState(() => _selectedFilter = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(14),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                color: isSelected ? const Color(0xFF007A85) : Colors.white,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: isSelected
                    ? (badgeColor ?? const Color(0xFF007A85)).withValues(alpha: 0.15)
                    : Colors.white.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: isSelected
                      ? (badgeColor ?? const Color(0xFF007A85))
                      : Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Mobile Responsive Confirmation & Response Dialog ──────────────────────
  void _showMobileRespondDialog(BuildContext ctx, ComplaintModel complaint) {
    final responseCtrl =
        TextEditingController(text: complaint.ownerResponse ?? '');
    String selectedStatus = complaint.status == 'pending'
        ? AppConstants.complaintInProgress
        : AppConstants.complaintResolved;

    showDialog(
      context: ctx,
      builder: (_) => StatefulBuilder(
        builder: (_, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          contentPadding: const EdgeInsets.symmetric(horizontal: 20),
          actionsPadding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF007A85).withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.reply_rounded,
                  color: Color(0xFF007A85),
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Respond to Complaint',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Student: ${complaint.studentName} · ${complaint.hostelName}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: responseCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'Type your resolution or update to the resident...',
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
              const SizedBox(height: 14),
              const Text(
                'Update Ticket Status:',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: selectedStatus,
                    isExpanded: true,
                    icon: const Icon(Icons.arrow_drop_down_rounded,
                        color: Color(0xFF007A85)),
                    items: const [
                      DropdownMenuItem(
                        value: 'in_progress',
                        child: Row(
                          children: [
                            Icon(Icons.autorenew_rounded,
                                size: 16, color: Color(0xFF2563EB)),
                            SizedBox(width: 8),
                            Text('In Progress',
                                style: TextStyle(
                                    fontSize: 13, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'resolved',
                        child: Row(
                          children: [
                            Icon(Icons.check_circle_rounded,
                                size: 16, color: Color(0xFF10B981)),
                            SizedBox(width: 8),
                            Text('Resolved',
                                style: TextStyle(
                                    fontSize: 13, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        setDialogState(() => selectedStatus = v);
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Get.back(),
              child: const Text('Cancel', style: TextStyle(color: Color(0xFF64748B))),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Get.back();
                _ctrl.respondToComplaint(
                  complaint,
                  responseCtrl.text.trim(),
                  selectedStatus,
                );
              },
              icon: const Icon(Icons.send_rounded, size: 15, color: Colors.white),
              label: const Text('Send Response'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF007A85),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                elevation: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Mobile Complaint Card ─────────────────────────────────────────────────────
class _MobileComplaintCard extends StatelessWidget {
  final ComplaintModel complaint;
  final Color avatarBg;
  final VoidCallback onRespond;

  const _MobileComplaintCard({
    required this.complaint,
    required this.avatarBg,
    required this.onRespond,
  });

  @override
  Widget build(BuildContext context) {
    final initial = complaint.studentName.isNotEmpty
        ? complaint.studentName[0].toUpperCase()
        : 'S';
    final isResolved = complaint.status == AppConstants.complaintResolved ||
        complaint.status == 'resolved';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isResolved
              ? const Color(0xFFE2E8F0)
              : const Color(0xFF007A85).withValues(alpha: 0.25),
          width: isResolved ? 1 : 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Student info & Status
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: avatarBg.withValues(alpha: 0.12),
                  child: Text(
                    initial,
                    style: TextStyle(
                      color: avatarBg,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        complaint.studentName,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(Icons.apartment_rounded,
                              size: 12, color: Color(0xFF007A85)),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              complaint.hostelName,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF007A85),
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                StatusChip(status: complaint.status),
              ],
            ),
          ),

          const Divider(height: 1, color: Color(0xFFF1F5F9)),

          // Body: Issue Title & Description
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.report_problem_outlined,
                        size: 16, color: Color(0xFFDC2626)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        complaint.title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                    ),
                    Text(
                      DateFormat('dd MMM').format(complaint.createdAt),
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Text(
                    complaint.description,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF334155),
                      height: 1.45,
                    ),
                  ),
                ),

                // Existing Owner Response (if present)
                if (complaint.ownerResponse != null &&
                    complaint.ownerResponse!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF007A85).withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFF007A85).withValues(alpha: 0.2),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.reply_rounded,
                                size: 14, color: Color(0xFF007A85)),
                            SizedBox(width: 4),
                            Text(
                              'Your Response',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF007A85),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          complaint.ownerResponse!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF1E293B),
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Action button (Only for pending / in_progress)
          if (!isResolved)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: onRespond,
                  icon: const Icon(Icons.reply_rounded,
                      size: 16, color: Colors.white),
                  label: Text(
                    complaint.ownerResponse != null
                        ? 'Update Response'
                        : 'Respond to Resident',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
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
            ),
        ],
      ),
    );
  }
}
