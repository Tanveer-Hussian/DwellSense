import 'package:flutter/material.dart';
import 'package:fyp/controllers/AuthController.dart';
import 'package:fyp/routes/AppRoutes.dart';
import 'package:fyp/utils/AppColors.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _finishOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_seen_onboarding', true);

    final authCtrl = Get.find<AuthController>();
    final role = authCtrl.userRole;

    if (role == 'student') {
      Get.offAllNamed(AppRoutes.studentHome);
    } else if (role == 'owner') {
      Get.offAllNamed(AppRoutes.ownerHome);
    } else {
      Get.offAllNamed(AppRoutes.welcome);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authCtrl = Get.find<AuthController>();
    final isOwner = authCtrl.isOwner;

    final pages = isOwner ? _ownerPages() : _studentPages();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              children: [
            Align(
              alignment: Alignment.topRight,
              child: TextButton(
                onPressed: _finishOnboarding,
                child: const Text('Skip', style: TextStyle(color: AppColors.textSecondary)),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: pages.length,
                onPageChanged: (idx) {
                  setState(() {
                    _currentPage = idx;
                  });
                },
                itemBuilder: (context, index) {
                  return _buildPage(pages[index]);
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: List.generate(
                      pages.length,
                      (index) => Container(
                        margin: const EdgeInsets.only(right: 8),
                        height: 8,
                        width: _currentPage == index ? 24 : 8,
                        decoration: BoxDecoration(
                          color: _currentPage == index ? AppColors.primary : Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      if (_currentPage == pages.length - 1) {
                        _finishOnboarding();
                      } else {
                        _pageController.nextPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                    child: Text(_currentPage == pages.length - 1 ? 'Get Started' : 'Next', style: const TextStyle(color: Colors.white)),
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

  Widget _buildPage(Map<String, dynamic> data) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(data['icon'] as IconData, size: 80, color: AppColors.primary),
          ),
          const SizedBox(height: 48),
          Text(
            data['title'] as String,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 16),
          Text(
            data['description'] as String,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, color: AppColors.textSecondary, height: 1.5),
          ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _studentPages() {
    return [
      {
        'icon': Icons.search,
        'title': 'Find Your Perfect Stay',
        'description': 'Browse through a variety of hostels, filter by amenities, and read verified reviews to find a place that feels like home.',
      },
      {
        'icon': Icons.bookmark_add_outlined,
        'title': 'Book with Confidence',
        'description': 'Send a booking request directly to the owner. Once approved, you can pay your rent securely within the app.',
      },
      {
        'icon': Icons.support_agent_outlined,
        'title': 'Seamless Communication',
        'description': 'Chat with hostel owners, submit maintenance complaints, and keep track of your stay—all in one place.',
      }
    ];
  }

  List<Map<String, dynamic>> _ownerPages() {
    return [
      {
        'icon': Icons.add_home_work_outlined,
        'title': 'List Your Hostel',
        'description': 'Add your hostel details, upload photos, and define your room capacities to start attracting students immediately.',
      },
      {
        'icon': Icons.fact_check_outlined,
        'title': 'Manage Bookings',
        'description': 'Review incoming student booking requests, approve or reject them, and keep track of room availability effortlessly.',
      },
      {
        'icon': Icons.chat_outlined,
        'title': 'Engage with Residents',
        'description': 'Respond to student complaints, resolve issues quickly, and maintain a high rating to boost your hostel\'s visibility.',
      }
    ];
  }
}
