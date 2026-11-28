// lib/views/shared Widgets/WebSidebarShell.dart
// ─────────────────────────────────────────────────────────────────────────────
// A web-only sidebar shell layout. On web/desktop this provides:
//   • A fixed 220px left sidebar with branding, nav items, and a sign-out link
//   • A persistent top header bar with page title, search & profile actions
//   • A scrollable main content area
// On mobile this widget is never rendered — the mobile shell handles its own layout.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:fyp/routes/AppRoutes.dart';
import 'package:fyp/utils/AppColors.dart';
import 'package:get/get.dart';

// ── Data model for a sidebar nav item ─────────────────────────────────────────
class SidebarNavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const SidebarNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

// ── The shell widget ──────────────────────────────────────────────────────────
class WebSidebarShell extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<SidebarNavItem> items;
  final Widget body;

  /// User's display name shown in the header
  final String userName;

  /// Role label shown under the logo (e.g. 'Student', 'Owner', 'Admin')
  final String roleLabel;

  /// Optional unread notification count
  final int notificationCount;

  const WebSidebarShell({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
    required this.body,
    required this.userName,
    required this.roleLabel,
    this.notificationCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sidebarBg = isDark ? const Color(0xFF0D1F22) : const Color(0xFF004D56);
    final sidebarSurface = isDark ? const Color(0xFF162529) : const Color(0xFF006168);
    final mainBg = isDark ? const Color(0xFF0F171E) : const Color(0xFFF6F8FA);
    final cardBg = isDark ? AppColors.darkSurface : Colors.white;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final dividerColor = isDark ? AppColors.darkDivider : const Color(0xFFE2E8F0);

    return Scaffold(
      backgroundColor: mainBg,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Left Sidebar ──────────────────────────────────────────────────
          _Sidebar(
            currentIndex: currentIndex,
            onTap: onTap,
            items: items,
            roleLabel: roleLabel,
            sidebarBg: sidebarBg,
            sidebarSurface: sidebarSurface,
          ),

          // ── Main Area ─────────────────────────────────────────────────────
          Expanded(
            child: Column(
              children: [
                // ── Top Header Bar ─────────────────────────────────────────
                _TopBar(
                  userName: userName,
                  notificationCount: notificationCount,
                  cardBg: cardBg,
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                  dividerColor: dividerColor,
                  isDark: isDark,
                ),

                // ── Page Content ───────────────────────────────────────────
                Expanded(child: body),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Sidebar ───────────────────────────────────────────────────────────────────
class _Sidebar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<SidebarNavItem> items;
  final String roleLabel;
  final Color sidebarBg;
  final Color sidebarSurface;

  const _Sidebar({
    required this.currentIndex,
    required this.onTap,
    required this.items,
    required this.roleLabel,
    required this.sidebarBg,
    required this.sidebarSurface,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      height: double.infinity,
      color: sidebarBg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Branding / Logo ──────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.home_work_rounded, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'DwellSense',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: 0.3,
                        ),
                      ),
                      Text(
                        roleLabel,
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.white.withValues(alpha: 0.55),
                          fontWeight: FontWeight.w400,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Divider(color: Colors.white.withValues(alpha: 0.1), height: 1),
          const SizedBox(height: 12),

          // ── Navigation Items ─────────────────────────────────────────────
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              itemCount: items.length,
              itemBuilder: (context, i) {
                final item = items[i];
                final isSelected = currentIndex == i;
                return _SidebarNavTile(
                  item: item,
                  isSelected: isSelected,
                  sidebarSurface: sidebarSurface,
                  onTap: () => onTap(i),
                );
              },
            ),
          ),

          // ── Bottom Actions ───────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 20),
            child: Column(
              children: [
                Divider(color: Colors.white.withValues(alpha: 0.1), height: 24),
                _SidebarActionTile(
                  icon: Icons.settings_outlined,
                  label: 'My Profile',
                  onTap: () => Get.toNamed(AppRoutes.profile),
                ),
                const SizedBox(height: 4),
                _SidebarActionTile(
                  icon: Icons.logout_rounded,
                  label: 'Sign Out',
                  isDestructive: true,
                  onTap: () async {
                    final confirm = await Get.dialog<bool>(
                      AlertDialog(
                        title: const Text('Sign Out'),
                        content: const Text('Are you sure you want to sign out?'),
                        actions: [
                          TextButton(
                            onPressed: () => Get.back(result: false),
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () => Get.back(result: true),
                            child: const Text(
                              'Sign Out',
                              style: TextStyle(color: AppColors.error),
                            ),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true) {
                      Get.offAllNamed(AppRoutes.welcome);
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Individual sidebar nav tile ───────────────────────────────────────────────
class _SidebarNavTile extends StatefulWidget {
  final SidebarNavItem item;
  final bool isSelected;
  final Color sidebarSurface;
  final VoidCallback onTap;

  const _SidebarNavTile({
    required this.item,
    required this.isSelected,
    required this.sidebarSurface,
    required this.onTap,
  });

  @override
  State<_SidebarNavTile> createState() => _SidebarNavTileState();
}

class _SidebarNavTileState extends State<_SidebarNavTile> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final isSelected = widget.isSelected;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          margin: const EdgeInsets.only(bottom: 2),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected
                ? const Color(0xFF0E7A81)
                : _isHovered
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: const Color(0xFF0E7A81).withValues(alpha: 0.4),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              Icon(
                isSelected ? widget.item.activeIcon : widget.item.icon,
                size: 19,
                color: isSelected
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.7),
              ),
              const SizedBox(width: 12),
              Text(
                widget.item.label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.75),
                  letterSpacing: 0.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Sidebar bottom action tile (Profile, Logout) ──────────────────────────────
class _SidebarActionTile extends StatefulWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isDestructive;

  const _SidebarActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isDestructive = false,
  });

  @override
  State<_SidebarActionTile> createState() => _SidebarActionTileState();
}

class _SidebarActionTileState extends State<_SidebarActionTile> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final color = widget.isDestructive
        ? const Color(0xFFFF6B6B)
        : Colors.white.withValues(alpha: 0.65);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: _isHovered
                ? Colors.white.withValues(alpha: 0.07)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              const SizedBox(width: 13),
              Icon(widget.icon, size: 16, color: color),
              const SizedBox(width: 10),
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 13,
                  color: color,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Top Header Bar ────────────────────────────────────────────────────────────
class _TopBar extends StatelessWidget {
  final String userName;
  final int notificationCount;
  final Color cardBg;
  final Color textPrimary;
  final Color textSecondary;
  final Color dividerColor;
  final bool isDark;

  const _TopBar({
    required this.userName,
    required this.notificationCount,
    required this.cardBg,
    required this.textPrimary,
    required this.textSecondary,
    required this.dividerColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60,
      decoration: BoxDecoration(
        color: cardBg,
        border: Border(
          bottom: BorderSide(color: dividerColor, width: 1),
        ),
        boxShadow: [
          if (!isDark)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Row(
          children: [
            // Breadcrumb Greeting
            Row(
              children: [
                Icon(
                  Icons.home_rounded,
                  size: 18,
                  color: isDark ? AppColors.primaryLight : AppColors.primary,
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: textSecondary.withValues(alpha: 0.6),
                ),
                const SizedBox(width: 8),
                RichText(
                  text: TextSpan(
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: textSecondary,
                    ),
                    children: [
                      const TextSpan(text: 'Welcome Back, '),
                      TextSpan(
                        text: userName.split(' ').first,
                        style: TextStyle(
                          color: isDark ? AppColors.primaryLight : AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const Spacer(),

            // Notification bell
            _TopBarIconButton(
              icon: Icons.notifications_outlined,
              badgeCount: notificationCount,
              isDark: isDark,
              onTap: () => Get.toNamed(AppRoutes.notifications),
            ),

            const SizedBox(width: 12),

            // Profile avatar
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: () => Get.toNamed(AppRoutes.profile),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.22),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isDark ? AppColors.primaryLight : AppColors.primary,
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      userName.isNotEmpty ? userName[0].toUpperCase() : '?',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: isDark ? AppColors.primaryLight : AppColors.primary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Top bar icon button with optional badge ───────────────────────────────────
class _TopBarIconButton extends StatefulWidget {
  final IconData icon;
  final int badgeCount;
  final bool isDark;
  final VoidCallback onTap;

  const _TopBarIconButton({
    required this.icon,
    required this.badgeCount,
    required this.isDark,
    required this.onTap,
  });

  @override
  State<_TopBarIconButton> createState() => _TopBarIconButtonState();
}

class _TopBarIconButtonState extends State<_TopBarIconButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: _hovered
                    ? (widget.isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : Colors.black.withValues(alpha: 0.05))
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                widget.icon,
                size: 20,
                color: widget.isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.textSecondary,
              ),
            ),
            if (widget.badgeCount > 0)
              Positioned(
                top: -2,
                right: -2,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(
                    color: AppColors.accent,
                    shape: BoxShape.circle,
                  ),
                  constraints: const BoxConstraints(minWidth: 15, minHeight: 15),
                  child: Text(
                    widget.badgeCount > 9 ? '9+' : '${widget.badgeCount}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
