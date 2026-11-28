import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:fyp/controllers/AuthController.dart';
import 'package:fyp/controllers/ChatController.dart';
import 'package:fyp/models/OwnerStudentChatRoomModel.dart';
import 'package:fyp/routes/AppRoutes.dart';
import 'package:fyp/utils/AppColors.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

// Returns a distinct background color based on the first letter (web avatars)
Color _letterColor(String letter) {
  const colors = [
    Color(0xFF1565C0), // A - blue
    Color(0xFF6A1B9A), // B - purple
    Color(0xFF00695C), // C - teal
    Color(0xFFBF360C), // D - deep orange
    Color(0xFF283593), // E - indigo
    Color(0xFF558B2F), // F - light green
    Color(0xFFAD1457), // G - pink
    Color(0xFF00838F), // H - cyan
    Color(0xFFE65100), // I - orange
    Color(0xFF4527A0), // J - deep purple
    Color(0xFF2E7D32), // K - green
    Color(0xFFC62828), // L - red
    Color(0xFF37474F), // M - blue grey
    Color(0xFF00695C), // N - teal
    Color(0xFF6D4C41), // O - brown
    Color(0xFF1565C0), // P - blue
    Color(0xFF880E4F), // Q - pink
    Color(0xFF004D40), // R - dark teal
    Color(0xFF4A148C), // S - purple
    Color(0xFF01579B), // T - light blue
    Color(0xFF827717), // U - dark yellow
    Color(0xFF33691E), // V - dark green
    Color(0xFF5D4037), // W - brown
    Color(0xFF212121), // X - grey
    Color(0xFF1A237E), // Y - navy
    Color(0xFF263238), // Z - dark blue-grey
  ];
  if (letter.isEmpty) return colors[0];
  final idx = letter.toUpperCase().codeUnitAt(0) - 65;
  return colors[idx.clamp(0, 25)];
}

class OwnerStudentChatListScreen extends StatefulWidget {
  final bool isTab;
  const OwnerStudentChatListScreen({super.key, this.isTab = false});

  @override
  State<OwnerStudentChatListScreen> createState() =>
      _OwnerStudentChatListScreenState();
}

class _OwnerStudentChatListScreenState
    extends State<OwnerStudentChatListScreen> {
  final ChatController _chatCtrl = Get.find<ChatController>();
  final AuthController _authCtrl = Get.find<AuthController>();

  // Web search & filter states
  String _searchQuery = '';
  int _filterIndex = 0; // 0: All, 1: Unread, 2: Read

  @override
  void initState() {
    super.initState();
    _chatCtrl.stopListeningToMessages();
  }

  // ── Open (or create) the admin support chat room ──────────────────────────
  Future<void> _openAdminSupport() async {
    final user = _authCtrl.currentUser.value;
    if (user == null) return;
    try {
      final roomId = await _chatCtrl.startOrGetConversation(
        ownerId: user.uid,
        ownerName: user.name,
        ownerEmail: user.email,
      );
      Get.toNamed(AppRoutes.chatConversation, arguments: {
        'roomId': roomId,
        'title': 'Admin Support',
      });
    } catch (_) {
      Get.snackbar(
        'Connection Error',
        'Could not open Admin Support. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.error.withValues(alpha: 0.9),
        colorText: Colors.white,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) {
      return _buildMobileScaffold(context);
    }
    return _buildWebScaffold(context);
  }

  // ── Mobile Scaffold (Modernized Mobile Messages Experience) ───────────────
  Widget _buildMobileScaffold(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF111827) : const Color(0xFFF8FAFC);

    return Scaffold(
      backgroundColor: bgColor,
      body: Obx(() {
        final allRooms = _chatCtrl.ownerStudentRooms;
        final adminRoom = _chatCtrl.ownerChatRoom.value;
        final adminUnread = adminRoom?.unreadCountByOwner ?? 0;

        // Filter rooms based on search and tab
        final filteredRooms = allRooms.where((room) {
          final q = _searchQuery.trim().toLowerCase();
          final matchesSearch = q.isEmpty ||
              room.studentName.toLowerCase().contains(q) ||
              room.hostelName.toLowerCase().contains(q) ||
              room.lastMessage.toLowerCase().contains(q);
          if (!matchesSearch) return false;
          if (_filterIndex == 1) return room.unreadByOwner > 0;
          return true;
        }).toList();

        final totalUnread = allRooms.fold<int>(0, (sum, r) => sum + r.unreadByOwner) + adminUnread;

        return CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // ── Modern Curved Gradient AppBar & Search ───────────────────────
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
                padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 16, 20, 24),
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
                                'Messages',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Chat with residents & support',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (totalUnread > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.white30, width: 1),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.mark_chat_unread_rounded, size: 14, color: Colors.white),
                                const SizedBox(width: 5),
                                Text(
                                  '$totalUnread new',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    // Search bar
                    Container(
                      height: 46,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: TextField(
                        onChanged: (val) => setState(() => _searchQuery = val),
                        decoration: InputDecoration(
                          hintText: 'Search residents, hostels, or messages...',
                          hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                          prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF007A85), size: 22),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear_rounded, size: 18, color: Colors.grey),
                                  onPressed: () => setState(() => _searchQuery = ''),
                                )
                              : null,
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        style: const TextStyle(fontSize: 14, color: Color(0xFF1E293B)),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Filter Pills ──────────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Row(
                  children: [
                    _buildFilterChip(
                      label: 'All Chats',
                      count: allRooms.length,
                      isSelected: _filterIndex == 0,
                      onTap: () => setState(() => _filterIndex = 0),
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      label: 'Unread',
                      count: allRooms.where((r) => r.unreadByOwner > 0).length,
                      isSelected: _filterIndex == 1,
                      onTap: () => setState(() => _filterIndex = 1),
                    ),
                  ],
                ),
              ),
            ),

            // ── Admin Support Card (Pinned) ──────────────────────────────────
            if (_searchQuery.trim().isEmpty && _filterIndex == 0)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: _AdminSupportTile(
                    unread: adminUnread,
                    lastMessage: adminRoom?.lastMessage ?? 'Need help? Tap to message 24/7 DwellSense Admin Support',
                    lastTime: adminRoom?.lastMessageTime,
                    onTap: _openAdminSupport,
                  ),
                ),
              ),

            // ── Section Title ────────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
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
                      'RESIDENT CONVERSATIONS',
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

            // ── Conversations List ───────────────────────────────────────────
            if (filteredRooms.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final room = filteredRooms[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _OwnerRoomTile(room: room),
                      );
                    },
                    childCount: filteredRooms.length,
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
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF007A85).withValues(alpha: 0.08),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.forum_outlined,
                          size: 40,
                          color: Color(0xFF007A85),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _searchQuery.isNotEmpty
                            ? 'No conversations found'
                            : (_filterIndex == 1 ? 'No unread messages' : 'No Resident Conversations'),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _searchQuery.isNotEmpty
                            ? 'Try searching with a different name or hostel.'
                            : 'Chats will appear here when residents message your hostels.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 13,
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

  Widget _buildFilterChip({
    required String label,
    required int count,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF007A85) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? const Color(0xFF007A85) : const Color(0xFFE2E8F0),
            width: 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF007A85).withValues(alpha: 0.25),
                    blurRadius: 6,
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
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? Colors.white : const Color(0xFF475569),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: isSelected ? Colors.white.withValues(alpha: 0.25) : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : const Color(0xFF64748B),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── High-End Web Scaffold (Matches Modern Inspiration Design) ─────────────
  Widget _buildWebScaffold(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F171E) : const Color(0xFFF6F8FA),
      body: Obx(() {
        final allRooms = _chatCtrl.ownerStudentRooms;
        final adminRoom = _chatCtrl.ownerChatRoom.value;
        final myUid = _authCtrl.currentUser.value?.uid ?? '';

        final adminUnread = adminRoom?.unreadCountByOwner ?? 0;
        final totalConversations = allRooms.length + 1; // including Admin Support
        final unreadCount =
            allRooms.where((r) => r.unreadByOwner > 0).length +
                (adminUnread > 0 ? 1 : 0);
        final readCount = totalConversations - unreadCount;

        // Filter list based on selected tab and search query
        final q = _searchQuery.toLowerCase();

        final matchesAdmin = q.isEmpty ||
            'admin support'.contains(q) ||
            (adminRoom?.lastMessage ?? '').toLowerCase().contains(q);

        final showAdminInFilter = _filterIndex == 0 ||
            (_filterIndex == 1 && adminUnread > 0) ||
            (_filterIndex == 2 && adminUnread == 0);

        final filteredRooms = allRooms.where((room) {
          // Tab filter
          if (_filterIndex == 1 && room.unreadByOwner == 0) return false;
          if (_filterIndex == 2 && room.unreadByOwner > 0) return false;

          // Search query
          if (q.isNotEmpty) {
            final sName = room.studentName.toLowerCase();
            final hName = room.hostelName.toLowerCase();
            final lMsg = room.lastMessage.toLowerCase();
            return sName.contains(q) || hName.contains(q) || lMsg.contains(q);
          }
          return true;
        }).toList();

        final hasResults = (showAdminInFilter && matchesAdmin) ||
            filteredRooms.isNotEmpty;

        return ListView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          children: [
            // ── Top Hero Gradient Banner ──────────────────────────────────
            _buildWebHeroBanner(),
            const SizedBox(height: 22),

            // ── Filter Chips & Search Bar Row ──────────────────────────────
            Row(
              children: [
                // Filter Tabs (All, Unread, Read)
                _buildFilterTab(
                  index: 0,
                  label: 'All Messages ($totalConversations)',
                  icon: Icons.chat_bubble_outline_rounded,
                ),
                const SizedBox(width: 10),
                _buildFilterTab(
                  index: 1,
                  label: 'Unread ($unreadCount)',
                  icon: Icons.mark_chat_unread_outlined,
                  badgeNumber: unreadCount > 0 ? unreadCount : null,
                ),
                const SizedBox(width: 10),
                _buildFilterTab(
                  index: 2,
                  label: 'Read ($readCount)',
                  icon: Icons.done_all_rounded,
                ),
                const Spacer(),

                // Search Bar
                Container(
                  width: 300,
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF18222A) : Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: isDark
                          ? const Color(0xFF2C3944)
                          : const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: TextField(
                    onChanged: (val) => setState(() => _searchQuery = val.trim()),
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search messages...',
                      hintStyle: TextStyle(
                        fontSize: 13,
                        color: isDark
                            ? const Color(0xFF8899A6)
                            : const Color(0xFF94A3B8),
                      ),
                      prefixIcon: const Icon(Icons.search, size: 18),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close, size: 16),
                              onPressed: () => setState(() => _searchQuery = ''),
                            )
                          : null,
                      isDense: true,
                      border: InputBorder.none,
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // ── Conversations List ─────────────────────────────────────────
            if (!hasResults)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 60),
                alignment: Alignment.center,
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.search_off_rounded,
                        size: 40,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'No matching messages found',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _searchQuery.isNotEmpty
                          ? 'Try adjusting your search terms or filters.'
                          : 'You currently have no messages in this category.',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              // Pinned Admin Support Card
              if (showAdminInFilter && matchesAdmin) ...[
                _buildWebConversationCard(
                  title: 'Admin Support',
                  tag: 'Official Helpdesk',
                  tagColor: const Color(0xFF10B981),
                  lastMessage: adminRoom?.lastMessage ??
                      'Tap to send a support inquiry to DwellSense Admin',
                  lastTime: adminRoom?.lastMessageTime,
                  unread: adminUnread,
                  avatarInitial: 'A',
                  isSupport: true,
                  onTap: _openAdminSupport,
                  isDark: isDark,
                ),
                const SizedBox(height: 12),
              ],

              // Resident Conversation Cards
              ...filteredRooms.map((room) {
                final isMe = room.lastMessageSenderId == myUid;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _buildWebConversationCard(
                    title: room.studentName,
                    tag: room.hostelName,
                    tagColor: AppColors.primary,
                    lastMessage: room.lastMessage,
                    lastTime: room.lastMessageTime,
                    unread: room.unreadByOwner,
                    avatarInitial: room.studentName.isNotEmpty
                        ? room.studentName[0].toUpperCase()
                        : 'S',
                    isSupport: false,
                    isMe: isMe,
                    onTap: () => Get.toNamed(
                      AppRoutes.chatConversation,
                      arguments: {
                        'roomId': room.id,
                        'title': room.studentName,
                        'chatType': 'owner_student',
                        'recipientId': room.studentId,
                        'hostelName': room.hostelName,
                      },
                    ),
                    isDark: isDark,
                  ),
                );
              }),
            ],
            const SizedBox(height: 30),
          ],
        );
      }),
    );
  }

  // ── Web Top Hero Gradient Banner ──────────────────────────────────────────
  Widget _buildWebHeroBanner() {
    return Container(
      height: 120,
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF00545C),
            Color(0xFF007A7F),
            Color(0xFF048A76),
          ],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF004D55).withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          // Left chat avatar badge
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.35),
                width: 1.5,
              ),
            ),
            child: const Icon(
              Icons.forum_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 20),

          // Title & subtitle
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Messages',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: -0.5,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Stay connected with your residents and management',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white70,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          // Floating envelope artwork
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
              Transform.rotate(
                angle: -0.1,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.35),
                    ),
                  ),
                  child: const Icon(
                    Icons.mark_email_unread_rounded,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Web Filter Pill Tab ───────────────────────────────────────────────────
  Widget _buildFilterTab({
    required int index,
    required String label,
    required IconData icon,
    int? badgeNumber,
  }) {
    final isSelected = _filterIndex == index;

    return InkWell(
      onTap: () => setState(() => _filterIndex = index),
      borderRadius: BorderRadius.circular(24),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary
              : (Theme.of(context).brightness == Brightness.dark
                  ? const Color(0xFF18222A)
                  : Colors.white),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isSelected
                ? AppColors.primary
                : (Theme.of(context).brightness == Brightness.dark
                    ? const Color(0xFF2C3944)
                    : const Color(0xFFE2E8F0)),
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.35),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected
                  ? Colors.white
                  : (Theme.of(context).brightness == Brightness.dark
                      ? const Color(0xFFCBD5E1)
                      : const Color(0xFF64748B)),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                color: isSelected
                    ? Colors.white
                    : (Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFFCBD5E1)
                        : const Color(0xFF334155)),
              ),
            ),
            if (badgeNumber != null) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: const BoxDecoration(
                  color: Color(0xFFEF4444),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$badgeNumber',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ── Web Modern Conversation Card ──────────────────────────────────────────
  Widget _buildWebConversationCard({
    required String title,
    required String tag,
    required Color tagColor,
    required String lastMessage,
    required DateTime? lastTime,
    required int unread,
    required String avatarInitial,
    required bool isSupport,
    bool isMe = false,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    final hasUnread = unread > 0;
    final cardBg = isDark
        ? (hasUnread ? const Color(0xFF172935) : const Color(0xFF162330))
        : (hasUnread ? const Color(0xFFF0FDF4) : Colors.white);

    final borderColor = isDark
        ? (hasUnread
            ? AppColors.primary.withValues(alpha: 0.45)
            : const Color(0xFF263542))
        : (hasUnread
            ? AppColors.primary.withValues(alpha: 0.3)
            : const Color(0xFFE2E8F0));

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor, width: hasUnread ? 1.4 : 1.0),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            // Left Avatar with Unread Notification Badge Dot
            Stack(
              clipBehavior: Clip.none,
              children: [
                CircleAvatar(
                  radius: 25,
                  backgroundColor: isSupport
                      ? AppColors.primary
                      : _letterColor(avatarInitial),
                  child: isSupport
                      ? const Icon(Icons.support_agent_rounded,
                          color: Colors.white, size: 26)
                      : Text(
                          avatarInitial,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: Colors.white,
                          ),
                        ),
                ),
                if (hasUnread)
                  Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      width: 13,
                      height: 13,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEF4444),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: cardBg,
                          width: 2.2,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 16),

            // Middle Content: Title, Tag, Preview
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: tagColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          tag,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            color: tagColor,
                          ),
                        ),
                      ),
                      if (hasUnread) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Unread',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF10B981),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      if (isMe) ...[
                        const Icon(
                          Icons.done_all_rounded,
                          size: 15,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 5),
                      ],
                      Expanded(
                        child: Text(
                          lastMessage,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark
                                ? (hasUnread
                                    ? Colors.white
                                    : const Color(0xFF94A3B8))
                                : (hasUnread
                                    ? const Color(0xFF0F172A)
                                    : const Color(0xFF64748B)),
                            fontWeight:
                                hasUnread ? FontWeight.w600 : FontWeight.normal,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),

            // Right side: Timestamp & Chevron
            Row(
              children: [
                if (lastTime != null)
                  Text(
                    _formatTime(lastTime),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight:
                          hasUnread ? FontWeight.bold : FontWeight.normal,
                      color: hasUnread
                          ? (isDark ? Colors.white : AppColors.primary)
                          : (isDark
                              ? const Color(0xFF8899A6)
                              : const Color(0xFF94A3B8)),
                    ),
                  ),
                const SizedBox(width: 10),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: isDark
                      ? const Color(0xFF64748B)
                      : const Color(0xFF94A3B8),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inDays == 0) return DateFormat('hh:mm a').format(dt);
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return DateFormat('EEE').format(dt);
    return DateFormat('MMM d').format(dt);
  }
}

// ── Mobile Admin Support Pinned Tile ──────────────────────────────────────────
class _AdminSupportTile extends StatefulWidget {
  final int unread;
  final String lastMessage;
  final DateTime? lastTime;
  final Future<void> Function() onTap;

  const _AdminSupportTile({
    required this.unread,
    required this.lastMessage,
    this.lastTime,
    required this.onTap,
  });

  @override
  State<_AdminSupportTile> createState() => _AdminSupportTileState();
}

class _AdminSupportTileState extends State<_AdminSupportTile> {
  bool _loading = false;

  @override
  Widget build(BuildContext context) {
    final hasUnread = widget.unread > 0;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: hasUnread ? const Color(0xFF007A85).withValues(alpha: 0.3) : const Color(0xFFE2E8F0),
          width: hasUnread ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF007A85).withValues(alpha: hasUnread ? 0.08 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () async {
            if (_loading) return;
            setState(() => _loading = true);
            await widget.onTap();
            if (mounted) setState(() => _loading = false);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                // Avatar with support badge
                Stack(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF00585E), Color(0xFF007A85)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.support_agent_rounded, color: Colors.white, size: 26),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 14),
                // Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'Admin Support',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF007A85).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'OFFICIAL',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF007A85),
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.lastMessage,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: hasUnread ? const Color(0xFF0F172A) : const Color(0xFF64748B),
                          fontWeight: hasUnread ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Trailing Info / Badge
                if (_loading)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF007A85)),
                  )
                else
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (widget.lastTime != null)
                        Text(
                          _formatTime(widget.lastTime!),
                          style: TextStyle(
                            fontSize: 11,
                            color: hasUnread ? const Color(0xFF007A85) : const Color(0xFF94A3B8),
                            fontWeight: hasUnread ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      const SizedBox(height: 6),
                      if (hasUnread)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFF007A85),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            widget.unread > 9 ? '9+' : '${widget.unread}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        )
                      else
                        const Icon(Icons.arrow_forward_ios_rounded, size: 13, color: Color(0xFFCBD5E1)),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inDays == 0) return DateFormat('hh:mm a').format(dt);
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return DateFormat('EEE').format(dt);
    return DateFormat('MMM d').format(dt);
  }
}

// ── Mobile Resident Conversation Tile ─────────────────────────────────────────
class _OwnerRoomTile extends StatelessWidget {
  final OwnerStudentChatRoomModel room;
  const _OwnerRoomTile({required this.room});

  @override
  Widget build(BuildContext context) {
    final myUid = Get.find<AuthController>().currentUser.value?.uid ?? '';
    final unread = room.unreadByOwner;
    final isLastMine = room.lastMessageSenderId == myUid;
    final studentInitial = room.studentName.isNotEmpty ? room.studentName[0].toUpperCase() : 'S';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: unread > 0 ? const Color(0xFF007A85).withValues(alpha: 0.25) : const Color(0xFFF1F5F9),
          width: unread > 0 ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: unread > 0 ? 0.05 : 0.025),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => Get.toNamed(
            AppRoutes.chatConversation,
            arguments: {
              'roomId': room.id,
              'title': room.studentName,
              'chatType': 'owner_student',
              'recipientId': room.studentId,
              'hostelName': room.hostelName,
            },
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                // Student Avatar
                CircleAvatar(
                  radius: 25,
                  backgroundColor: _letterColor(studentInitial).withValues(alpha: 0.15),
                  child: Text(
                    studentInitial,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: _letterColor(studentInitial),
                      fontSize: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                // Message details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              room.studentName,
                              style: TextStyle(
                                fontWeight: unread > 0 ? FontWeight.bold : FontWeight.w600,
                                fontSize: 15,
                                color: const Color(0xFF0F172A),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            _formatTime(room.lastMessageTime),
                            style: TextStyle(
                              fontSize: 11,
                              color: unread > 0 ? const Color(0xFF007A85) : const Color(0xFF94A3B8),
                              fontWeight: unread > 0 ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      // Hostel Pill
                      if (room.hostelName.isNotEmpty) ...[
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                              decoration: BoxDecoration(
                                color: const Color(0xFF007A85).withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.home_work_outlined, size: 10, color: Color(0xFF007A85)),
                                  const SizedBox(width: 3),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(maxWidth: 160),
                                    child: Text(
                                      room.hostelName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF007A85),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                      ],
                      // Last message preview & check
                      Row(
                        children: [
                          if (isLastMine)
                            const Padding(
                              padding: EdgeInsets.only(right: 4),
                              child: Icon(Icons.done_all_rounded, size: 15, color: Color(0xFF007A85)),
                            ),
                          Expanded(
                            child: Text(
                              room.lastMessage.isNotEmpty ? room.lastMessage : 'No messages yet',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: unread > 0 ? const Color(0xFF1E293B) : const Color(0xFF64748B),
                                fontWeight: unread > 0 ? FontWeight.w600 : FontWeight.normal,
                              ),
                            ),
                          ),
                          if (unread > 0) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFF007A85),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                unread > 9 ? '9+' : '$unread',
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
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inDays == 0) return DateFormat('hh:mm a').format(dt);
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return DateFormat('EEE').format(dt);
    return DateFormat('MMM d').format(dt);
  }
}
