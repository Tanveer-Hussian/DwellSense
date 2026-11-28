// Student's inbox: lists all conversations with hostel owners
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:fyp/controllers/AuthController.dart';
import 'package:fyp/controllers/ChatController.dart';
import 'package:fyp/models/OwnerStudentChatRoomModel.dart';
import 'package:fyp/routes/AppRoutes.dart';
import 'package:fyp/utils/AppColors.dart';
import 'package:fyp/views/student/StudentSettingsScreen.dart';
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

class StudentChatListScreen extends StatefulWidget {
  const StudentChatListScreen({super.key});

  @override
  State<StudentChatListScreen> createState() => _StudentChatListScreenState();
}

class _StudentChatListScreenState extends State<StudentChatListScreen> {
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

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) {
      return _buildMobileScaffold(context);
    }
    return _buildWebScaffold(context);
  }

  // ── High-End Web Scaffold (Aligned with Owner Messages Page) ─────────────
  Widget _buildWebScaffold(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F171E) : const Color(0xFFF6F8FA),
      body: Obx(() {
        final allRooms = _chatCtrl.studentChatRooms;
        final myUid = _authCtrl.currentUser.value?.uid ?? '';

        final totalConversations = allRooms.length;
        final unreadCount = allRooms.where((r) => r.unreadByStudent > 0).length;
        final readCount = totalConversations - unreadCount;

        // Filter list based on selected tab and search query
        final q = _searchQuery.toLowerCase();

        final filteredRooms = allRooms.where((room) {
          // Tab filter
          if (_filterIndex == 1 && room.unreadByStudent == 0) return false;
          if (_filterIndex == 2 && room.unreadByStudent > 0) return false;

          // Search query
          if (q.isNotEmpty) {
            final oName = room.ownerName.toLowerCase();
            final hName = room.hostelName.toLowerCase();
            final lMsg = room.lastMessage.toLowerCase();
            return oName.contains(q) || hName.contains(q) || lMsg.contains(q);
          }
          return true;
        }).toList();

        final hasResults = filteredRooms.isNotEmpty;

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1140),
            child: ListView(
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
                        color: isDark ? const Color(0xFF14202E) : Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF223242)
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
                          hintText: 'Search conversations...',
                          hintStyle: TextStyle(
                            fontSize: 13,
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : const Color(0xFF94A3B8),
                          ),
                          prefixIcon: const Icon(Icons.search, size: 18, color: Color(0xFF2DD4BF)),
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
                            color: const Color(0xFF2DD4BF).withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.forum_outlined,
                            size: 40,
                            color: Color(0xFF2DD4BF),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          _searchQuery.isNotEmpty
                              ? 'No matching conversations'
                              : 'No Messages Yet',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _searchQuery.isNotEmpty
                              ? 'Try adjusting your search terms or filter.'
                              : 'When you book a hostel or inquire, conversations with the owner appear here.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  // Conversation Cards
                  ...filteredRooms.map((room) {
                    final isMe = room.lastMessageSenderId == myUid;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildWebConversationCard(
                        title: room.ownerName,
                        tag: room.hostelName,
                        tagColor: const Color(0xFF2DD4BF),
                        lastMessage: room.lastMessage,
                        lastTime: room.lastMessageTime,
                        unread: room.unreadByStudent,
                        avatarInitial: room.ownerName.isNotEmpty
                            ? room.ownerName[0].toUpperCase()
                            : 'O',
                        isMe: isMe,
                        onTap: () => Get.toNamed(
                          AppRoutes.chatConversation,
                          arguments: {
                            'roomId': room.id,
                            'title': room.ownerName,
                            'chatType': 'owner_student',
                            'recipientId': room.ownerId,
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
            ),
          ),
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
                  'Stay connected directly with your hostel owner & management',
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      onTap: () => setState(() => _filterIndex = index),
      borderRadius: BorderRadius.circular(24),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF00A896)
              : (isDark ? const Color(0xFF14202E) : Colors.white),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF2DD4BF)
                : (isDark ? const Color(0xFF223242) : const Color(0xFFE2E8F0)),
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF00A896).withValues(alpha: 0.35),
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
                  : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                color: isSelected
                    ? Colors.white
                    : (isDark ? const Color(0xFFE2E8F0) : const Color(0xFF334155)),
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
    bool isMe = false,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    final hasUnread = unread > 0;
    final cardBg = isDark
        ? (hasUnread ? const Color(0xFF162534) : const Color(0xFF14202E))
        : (hasUnread ? const Color(0xFFF0FDF4) : Colors.white);

    final borderColor = isDark
        ? (hasUnread
            ? const Color(0xFF2DD4BF).withValues(alpha: 0.5)
            : const Color(0xFF223242))
        : (hasUnread
            ? const Color(0xFF00A896).withValues(alpha: 0.3)
            : const Color(0xFFE2E8F0));

    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final textMuted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor, width: hasUnread ? 1.5 : 1.0),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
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
                  backgroundColor: _letterColor(avatarInitial),
                  child: Text(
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
                            color: textColor,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: tagColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: tagColor.withValues(alpha: 0.3)),
                        ),
                        child: Text(
                          tag,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: tagColor,
                          ),
                        ),
                      ),
                      if (hasUnread) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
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
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      if (isMe) ...[
                        const Icon(
                          Icons.done_all_rounded,
                          size: 15,
                          color: Color(0xFF2DD4BF),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'You: ',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: hasUnread ? textColor : textMuted,
                          ),
                        ),
                      ],
                      Expanded(
                        child: Text(
                          lastMessage.isNotEmpty ? lastMessage : 'Conversation started',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: hasUnread ? textColor : textMuted,
                            fontWeight: hasUnread ? FontWeight.w600 : FontWeight.normal,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),

            // Right: Timestamp and Unread Pill
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (lastTime != null)
                  Text(
                    _formatTime(lastTime),
                    style: TextStyle(
                      fontSize: 11.5,
                      color: hasUnread ? const Color(0xFF2DD4BF) : textMuted,
                      fontWeight: hasUnread ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                if (hasUnread) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFF00A896),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      unread > 9 ? '9+' : '$unread',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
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
    );
  }

  // ── Mobile Scaffold Redesign ──────────────────────────────────────────────
  Widget _buildMobileScaffold(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF111827) : const Color(0xFFF1F5F9);

    return Scaffold(
      backgroundColor: bgColor,
      body: Obx(() {
        final allRooms = _chatCtrl.studentChatRooms;
        final totalCount = allRooms.length;
        final unreadCount = allRooms.where((r) => r.unreadByStudent > 0).length;
        final readCount = totalCount - unreadCount;

        // Apply filters
        final q = _searchQuery.toLowerCase().trim();
        final filteredRooms = allRooms.where((room) {
          if (_filterIndex == 1 && room.unreadByStudent == 0) return false;
          if (_filterIndex == 2 && room.unreadByStudent > 0) return false;

          if (q.isNotEmpty) {
            final oName = room.ownerName.toLowerCase();
            final hName = room.hostelName.toLowerCase();
            final lMsg = room.lastMessage.toLowerCase();
            return oName.contains(q) || hName.contains(q) || lMsg.contains(q);
          }
          return true;
        }).toList();

        return Column(
          children: [
            // ── Curved Teal Hero Header ─────────────────────────────────────
            _buildMobileCurvedHeader(
              totalCount: totalCount,
              unreadCount: unreadCount,
            ),

            // ── Filter Pills Row ─────────────────────────────────────────────
            _buildMobileFilterPills(
              totalCount: totalCount,
              unreadCount: unreadCount,
              readCount: readCount,
            ),

            // ── Chat Rooms List ──────────────────────────────────────────────
            Expanded(
              child: filteredRooms.isEmpty
                  ? _buildMobileEmptyState(isDark)
                  : ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 80),
                      itemCount: filteredRooms.length,
                      itemBuilder: (ctx, i) => _MobileModernChatCard(
                        room: filteredRooms[i],
                      ),
                    ),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildMobileCurvedHeader({
    required int totalCount,
    required int unreadCount,
  }) {
    return Container(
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
          padding: const EdgeInsets.fromLTRB(20, 12, 16, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top row: Title + Settings Action
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3),
                        width: 1.5,
                      ),
                    ),
                    child: const Icon(Icons.chat_bubble_rounded,
                        color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Messages',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: -0.3,
                          ),
                        ),
                        Text(
                          '$totalCount conversations · $unreadCount unread',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.settings_outlined,
                        color: Colors.white, size: 24),
                    tooltip: 'Settings',
                    onPressed: () => Get.to(() => const StudentSettingsScreen()),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Search Bar
              Container(
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: TextField(
                  onChanged: (val) => setState(() => _searchQuery = val),
                  style: const TextStyle(fontSize: 13.5, color: Color(0xFF0F172A)),
                  decoration: InputDecoration(
                    hintText: 'Search hostel, owner, message...',
                    hintStyle:
                        const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                    prefixIcon: const Icon(Icons.search_rounded,
                        color: Color(0xFF007A85), size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? GestureDetector(
                            onTap: () => setState(() => _searchQuery = ''),
                            child: const Icon(Icons.close_rounded,
                                size: 18, color: Color(0xFF94A3B8)),
                          )
                        : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMobileFilterPills({
    required int totalCount,
    required int unreadCount,
    required int readCount,
  }) {
    final pills = [
      {'idx': 0, 'label': 'All', 'count': totalCount},
      {'idx': 1, 'label': 'Unread', 'count': unreadCount},
      {'idx': 2, 'label': 'Read', 'count': readCount},
    ];

    return Container(
      height: 46,
      margin: const EdgeInsets.only(top: 10, bottom: 6),
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: pills.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final item = pills[i];
          final isSelected = _filterIndex == item['idx'];
          return GestureDetector(
            onTap: () => setState(() => _filterIndex = item['idx'] as int),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF00585E) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected
                      ? const Color(0xFF00585E)
                      : const Color(0xFFE2E8F0),
                  width: 1.2,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: const Color(0xFF00585E).withValues(alpha: 0.25),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    item['label'] as String,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      color: isSelected ? Colors.white : const Color(0xFF475569),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.white.withValues(alpha: 0.22)
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${item['count']}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: isSelected
                            ? Colors.white
                            : const Color(0xFF64748B),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMobileEmptyState(bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: const Color(0xFF00585E).withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.chat_bubble_outline_rounded,
                size: 40,
                color: Color(0xFF00585E),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _searchQuery.isNotEmpty
                  ? 'No matching conversations'
                  : 'No messages yet',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : const Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _searchQuery.isNotEmpty
                  ? 'Try searching with a different name or hostel.'
                  : 'Your conversations with hostel owners will appear here.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inDays == 0) return DateFormat('hh:mm a').format(dt);
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return DateFormat('EEE').format(dt);
    return DateFormat('MMM d').format(dt);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Modern Card for Student Mobile Chat List
// ─────────────────────────────────────────────────────────────────────────────
class _MobileModernChatCard extends StatelessWidget {
  final OwnerStudentChatRoomModel room;
  const _MobileModernChatCard({required this.room});

  @override
  Widget build(BuildContext context) {
    final unread = room.unreadByStudent;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final borderColor = unread > 0
        ? const Color(0xFF00585E).withValues(alpha: 0.35)
        : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0));

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: unread > 0 ? 1.5 : 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Get.toNamed(
            AppRoutes.chatConversation,
            arguments: {
              'roomId': room.id,
              'title': room.ownerName,
              'chatType': 'owner_student',
              'recipientId': room.ownerId,
              'hostelName': room.hostelName,
            },
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                // Avatar with distinct color
                CircleAvatar(
                  radius: 24,
                  backgroundColor: _letterColor(room.ownerName),
                  child: Text(
                    room.ownerName.isNotEmpty
                        ? room.ownerName[0].toUpperCase()
                        : 'O',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              room.ownerName,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: unread > 0
                                    ? FontWeight.bold
                                    : FontWeight.w600,
                                color: isDark
                                    ? Colors.white
                                    : const Color(0xFF0F172A),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            _formatChatTime(room.lastMessageTime),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: unread > 0
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: unread > 0
                                  ? const Color(0xFF007A85)
                                  : const Color(0xFF94A3B8),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      // Hostel name badge
                      Row(
                        children: [
                          const Icon(Icons.apartment_rounded,
                              size: 13, color: Color(0xFF007A85)),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              room.hostelName,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF007A85),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      // Message preview
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              room.lastMessage.isNotEmpty
                                  ? room.lastMessage
                                  : 'Tap to chat',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: unread > 0
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                                color: unread > 0
                                    ? (isDark ? Colors.white : const Color(0xFF0F172A))
                                    : const Color(0xFF64748B),
                              ),
                            ),
                          ),
                          if (unread > 0)
                            Container(
                              margin: const EdgeInsets.only(left: 6),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFF00585E),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                unread > 9 ? '9+' : '$unread',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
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
        ),
      ),
    );
  }

  static String _formatChatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inDays == 0) return DateFormat('hh:mm a').format(dt);
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return DateFormat('EEE').format(dt);
    return DateFormat('MMM d').format(dt);
  }
}

