import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// A shimmering placeholder block, used instead of blank screens while
/// data is loading for the first time.
class SkeletonBox extends StatefulWidget {
  final double height;
  final double? width;
  final BorderRadius borderRadius;

  const SkeletonBox({
    super.key,
    this.height = 16,
    this.width,
    this.borderRadius = const BorderRadius.all(Radius.circular(8)),
  });

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).brightness == Brightness.dark
        ? AppColors.darkSurfaceAlt
        : AppColors.lightSurfaceAlt;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Container(
          height: widget.height,
          width: widget.width,
          decoration: BoxDecoration(
            color: Color.lerp(base, base.withOpacity(0.4), _controller.value),
            borderRadius: widget.borderRadius,
          ),
        );
      },
    );
  }
}

/// Skeleton layout mirroring the dashboard: a couple of stat-card rows and
/// a chart-shaped block, so the first load doesn't flash a blank page.
class DashboardSkeleton extends StatelessWidget {
  const DashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SkeletonBox(height: 90),
          const SizedBox(height: 12),
          Row(
            children: const [
              Expanded(child: SkeletonBox(height: 80)),
              SizedBox(width: 12),
              Expanded(child: SkeletonBox(height: 80)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: const [
              Expanded(child: SkeletonBox(height: 80)),
              SizedBox(width: 12),
              Expanded(child: SkeletonBox(height: 80)),
            ],
          ),
          const SizedBox(height: 20),
          const SkeletonBox(height: 220),
        ],
      ),
    );
  }
}

/// Skeleton for list-style screens (History).
class ListSkeleton extends StatelessWidget {
  final int itemCount;

  const ListSkeleton({super.key, this.itemCount = 8});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: itemCount,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, __) => const SkeletonBox(height: 64),
    );
  }
}
