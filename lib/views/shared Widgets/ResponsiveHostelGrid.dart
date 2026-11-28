// lib/views/shared Widgets/ResponsiveHostelGrid.dart
// ─────────────────────────────────────────────────────────────────────────────
// Displays hostels as an adaptive multi-column Grid on Web / Desktop and a
// seamless vertical list on Mobile devices.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:fyp/routes/AppRoutes.dart';
import 'package:fyp/utils/Responsive.dart';
import 'package:fyp/views/shared%20Widgets/HostelCard.dart';
import 'package:get/get.dart';

class ResponsiveHostelGrid extends StatelessWidget {
  final List<dynamic> hostels;
  final ScrollPhysics? physics;
  final bool shrinkWrap;
  final EdgeInsetsGeometry padding;
  final void Function(dynamic hostel)? onTap;

  const ResponsiveHostelGrid({
    super.key,
    required this.hostels,
    this.physics,
    this.shrinkWrap = false,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isWide = Responsive.isWide(context);

    if (isWide) {
      return GridView.builder(
        physics: physics,
        shrinkWrap: shrinkWrap,
        padding: padding,
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 380,
          mainAxisExtent: 355,
          crossAxisSpacing: 20,
          mainAxisSpacing: 20,
        ),
        itemCount: hostels.length,
        itemBuilder: (ctx, i) {
          final hostel = hostels[i];
          return HostelCard(
            hostel: hostel,
            onTap: () {
              if (onTap != null) {
                onTap!(hostel);
              } else {
                Get.toNamed(AppRoutes.hostelDetail, arguments: hostel);
              }
            },
          );
        },
      );
    }

    return ListView.builder(
      physics: physics,
      shrinkWrap: shrinkWrap,
      padding: padding,
      itemCount: hostels.length,
      itemBuilder: (ctx, i) {
        final hostel = hostels[i];
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: HostelCard(
            hostel: hostel,
            onTap: () {
              if (onTap != null) {
                onTap!(hostel);
              } else {
                Get.toNamed(AppRoutes.hostelDetail, arguments: hostel);
              }
            },
          ),
        );
      },
    );
  }
}
