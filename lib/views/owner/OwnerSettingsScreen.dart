// lib/views/owner/OwnerSettingsScreen.dart
// ─────────────────────────────────────────────────────────────────────────────
// Owner Settings & Account Hub Screen (Mobile App Only).
// Replaces Profile page tab with high-end Settings hub matching design mockup.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:fyp/controllers/AuthController.dart';
import 'package:fyp/controllers/ChatController.dart';
import 'package:fyp/routes/AppRoutes.dart';
import 'package:fyp/utils/AppColors.dart';
import 'package:fyp/views/SharedScreens/ProfileScreen.dart';
import 'package:get/get.dart';

class OwnerSettingsScreen extends StatelessWidget {
  final VoidCallback? onBackToHome;
  const OwnerSettingsScreen({super.key, this.onBackToHome});

  Future<void> _openAdminSupport(BuildContext context) async {
    final authCtrl = Get.find<AuthController>();
    final user = authCtrl.currentUser.value;
    if (user == null) return;

    try {
      if (!Get.isRegistered<ChatController>()) {
        Get.put(ChatController());
      }
      final chatCtrl = Get.find<ChatController>();
      final roomId = await chatCtrl.startOrGetConversation(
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
        'Could not connect to Admin Support. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.error.withValues(alpha: 0.9),
        colorText: Colors.white,
      );
    }
  }

  void _showLogoutDialog(BuildContext context, AuthController authCtrl) {
    showDialog(
      context: context,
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
                color: const Color(0xFFEF4444).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.logout_rounded,
                  color: Color(0xFFEF4444), size: 22),
            ),
            const SizedBox(width: 10),
            const Text(
              'Logout',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: const Text(
          'Are you sure you want to log out from your DwellSense account?',
          style: TextStyle(fontSize: 14, color: Color(0xFF475569)),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Cancel', style: TextStyle(color: Color(0xFF64748B))),
          ),
          ElevatedButton(
            onPressed: () async {
              Get.back();
              await authCtrl.logout();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              elevation: 0,
            ),
            child: const Text('Yes, Logout'),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Row(
          children: [
            Icon(Icons.home_work_rounded, color: Color(0xFF007A85), size: 26),
            SizedBox(width: 10),
            Text('DwellSense', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Version 1.0.0 (Build 2026)',
              style: TextStyle(
                  fontWeight: FontWeight.bold, color: Color(0xFF007A85)),
            ),
            SizedBox(height: 8),
            Text(
              'DwellSense is an intelligent student hostel booking and management system connecting hostel owners with students.',
              style: TextStyle(fontSize: 13, color: Color(0xFF475569)),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showAppearanceDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Appearance', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.light_mode_rounded, color: Color(0xFFF59E0B)),
              title: const Text('Light Mode'),
              trailing: const Icon(Icons.check_circle_rounded, color: Color(0xFF007A85)),
              onTap: () {
                Get.changeThemeMode(ThemeMode.light);
                Get.back();
              },
            ),
            ListTile(
              leading: const Icon(Icons.dark_mode_rounded, color: Color(0xFF6366F1)),
              title: const Text('Dark Mode'),
              onTap: () {
                Get.changeThemeMode(ThemeMode.dark);
                Get.back();
              },
            ),
            ListTile(
              leading: const Icon(Icons.settings_suggest_rounded, color: Color(0xFF64748B)),
              title: const Text('System Default'),
              onTap: () {
                Get.changeThemeMode(ThemeMode.system);
                Get.back();
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AuthController authCtrl = Get.find<AuthController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF111827) : const Color(0xFFF8FAFC);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: const Color(0xFF00585E),
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          'Settings',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Obx(() {
        final user = authCtrl.currentUser.value;
        final name = user?.name ?? 'Hostel Owner';
        final email = user?.email ?? 'No email provided';
        final phone = (user?.phone != null && user!.phone.isNotEmpty)
            ? user.phone
            : '03011111111';
        final photoUrl = user?.profileImage;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          child: Column(
            children: [
              // ── 1. Top Profile Summary Card ───────────────────────────────
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => Get.to(() => const ProfileScreen()),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Top row: Avatar + Profile link + Chevron
                          Row(
                            children: [
                              ClipOval(
                                child: photoUrl != null && photoUrl.isNotEmpty
                                    ? CachedNetworkImage(
                                        imageUrl: photoUrl,
                                        width: 54,
                                        height: 54,
                                        fit: BoxFit.cover,
                                        placeholder: (_, __) => Container(
                                          width: 54,
                                          height: 54,
                                          color: const Color(0xFFE2E8F0),
                                        ),
                                        errorWidget: (_, __, ___) =>
                                            _fallbackAvatar(name),
                                      )
                                    : _fallbackAvatar(name),
                              ),
                              const SizedBox(width: 14),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Profile',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF0F172A),
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'View and manage your profile information',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: Color(0xFF94A3B8),
                                size: 24,
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // Owner Name & Role Pill
                          Text(
                            name,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFF007A85).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'OWNER',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF007A85),
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Divider(height: 1, color: Color(0xFFF1F5F9)),
                          const SizedBox(height: 12),

                          // Bottom 3-column contact details
                          Row(
                            children: [
                              Expanded(
                                child: _buildInfoColumn(
                                  icon: Icons.person_outline_rounded,
                                  label: 'Full Name',
                                  value: name,
                                ),
                              ),
                              Container(
                                width: 1,
                                height: 36,
                                color: const Color(0xFFE2E8F0),
                              ),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 8),
                                  child: _buildInfoColumn(
                                    icon: Icons.mail_outline_rounded,
                                    label: 'Email Address',
                                    value: email,
                                  ),
                                ),
                              ),
                              Container(
                                width: 1,
                                height: 36,
                                color: const Color(0xFFE2E8F0),
                              ),
                              Expanded(
                                child: _buildInfoColumn(
                                  icon: Icons.phone_outlined,
                                  label: 'Phone Number',
                                  value: phone,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // ── 2. Settings Items List ─────────────────────────────────────
              _buildSettingsTile(
                icon: Icons.notifications_rounded,
                iconColor: const Color(0xFF007A85),
                title: 'Notifications',
                subtitle: 'Manage your notifications',
                onTap: () {
                  Get.snackbar(
                    'Notifications',
                    'All push notifications and alerts are enabled for your account.',
                    snackPosition: SnackPosition.BOTTOM,
                    backgroundColor: const Color(0xFF007A85),
                    colorText: Colors.white,
                  );
                },
              ),

              _buildSettingsTile(
                icon: Icons.verified_user_rounded,
                iconColor: const Color(0xFF10B981),
                title: 'Privacy & Security',
                subtitle: 'Control your privacy and security',
                onTap: () {
                  Get.snackbar(
                    'Security',
                    'Your account is secured with Firebase Auth encryption.',
                    snackPosition: SnackPosition.BOTTOM,
                    backgroundColor: const Color(0xFF10B981),
                    colorText: Colors.white,
                  );
                },
              ),

              _buildSettingsTile(
                icon: Icons.palette_rounded,
                iconColor: const Color(0xFF8B5CF6),
                title: 'Appearance',
                subtitle: 'Change app theme',
                onTap: () => _showAppearanceDialog(context),
              ),

              _buildSettingsTile(
                icon: Icons.language_rounded,
                iconColor: const Color(0xFF2563EB),
                title: 'Language',
                subtitle: 'Select your preferred language',
                onTap: () {
                  Get.snackbar(
                    'Language',
                    'English (US) is currently set as your default language.',
                    snackPosition: SnackPosition.BOTTOM,
                    backgroundColor: const Color(0xFF2563EB),
                    colorText: Colors.white,
                  );
                },
              ),

              _buildSettingsTile(
                icon: Icons.info_rounded,
                iconColor: const Color(0xFFF59E0B),
                title: 'About App',
                subtitle: 'App version and details',
                onTap: () => _showAboutDialog(context),
              ),

              _buildSettingsTile(
                icon: Icons.help_rounded,
                iconColor: const Color(0xFF64748B),
                title: 'Help & Support',
                subtitle: 'Get help or contact us',
                onTap: () => _openAdminSupport(context),
              ),

              const SizedBox(height: 6),

              // ── 3. Logout Card ─────────────────────────────────────────────
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFFEE2E2)),
                ),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _showLogoutDialog(context, authCtrl),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                      child: Row(
                        children: [
                          Icon(
                            Icons.logout_rounded,
                            color: Color(0xFFDC2626),
                            size: 22,
                          ),
                          SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              'Logout',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFDC2626),
                              ),
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: Color(0xFFDC2626),
                            size: 22,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _fallbackAvatar(String name) {
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'O';
    return Container(
      width: 54,
      height: 54,
      decoration: const BoxDecoration(
        color: Color(0xFF007A85),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 22,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildInfoColumn({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: const Color(0xFF64748B)),
        const SizedBox(height: 3),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            color: Color(0xFF94A3B8),
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1E293B),
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: iconColor, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF94A3B8),
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
