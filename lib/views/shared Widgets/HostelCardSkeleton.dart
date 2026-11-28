import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

/// A reusable rectangular placeholder box for shimmer effects.
class ShimmerSkeletonBox extends StatelessWidget {
  final double width;
  final double height;
  final double borderRadius;

  const ShimmerSkeletonBox({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = 8,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}

/// A shimmer skeleton that mirrors the structure of [HostelCard].
class HostelCardSkeleton extends StatelessWidget {
  const HostelCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = isDark ? Colors.grey.shade800 : Colors.grey.shade300;
    final highlightColor = isDark ? Colors.grey.shade700 : Colors.grey.shade100;

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      elevation: 2,
      child: Shimmer.fromColors(
        baseColor: baseColor,
        highlightColor: highlightColor,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Image skeleton
            Container(
              height: 160,
              width: double.infinity,
              color: Colors.white,
            ),

              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    // Title & Rating skeleton
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ShimmerSkeletonBox(width: 140, height: 18, borderRadius: 4),
                        ShimmerSkeletonBox(width: 45, height: 16, borderRadius: 4),
                      ],
                    ),
                    SizedBox(height: 8),

                    // Location & Registration skeleton
                    Row(
                      children: [
                        ShimmerSkeletonBox(width: 14, height: 14, borderRadius: 7),
                        SizedBox(width: 6),
                        ShimmerSkeletonBox(width: 90, height: 14, borderRadius: 4),
                        Spacer(),
                        ShimmerSkeletonBox(width: 60, height: 14, borderRadius: 4),
                      ],
                    ),
                    SizedBox(height: 12),

                    // Rent & Gender preference badge skeleton
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ShimmerSkeletonBox(width: 110, height: 18, borderRadius: 4),
                        ShimmerSkeletonBox(width: 55, height: 18, borderRadius: 10),
                      ],
                    ),
                    SizedBox(height: 12),

                    // Availability & Score skeleton
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ShimmerSkeletonBox(width: 130, height: 14, borderRadius: 4),
                        ShimmerSkeletonBox(width: 60, height: 16, borderRadius: 4),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A list of shimmer skeleton cards for loading states.
class HostelListSkeleton extends StatelessWidget {
  final int itemCount;
  final EdgeInsetsGeometry padding;
  final bool shrinkWrap;
  final ScrollPhysics? physics;

  const HostelListSkeleton({
    super.key,
    this.itemCount = 4,
    this.padding = const EdgeInsets.all(16),
    this.shrinkWrap = false,
    this.physics,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: padding,
      shrinkWrap: shrinkWrap,
      physics: physics,
      itemCount: itemCount,
      itemBuilder: (_, __) => const Padding(
        padding: EdgeInsets.only(bottom: 16),
        child: HostelCardSkeleton(),
      ),
    );
  }
}
