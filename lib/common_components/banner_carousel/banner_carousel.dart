import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:sipup_app/common_components/motion/motion.dart';
import 'package:sipup_app/common_components/art/app_art.dart';
import 'package:sipup_app/data/models/catalog_models.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Auto-sliding banners (admin managed). Tapping calls [onTap] with the banner.
class BannerCarousel extends StatefulWidget {
  final List<AppBanner> banners;
  final ValueChanged<AppBanner>? onTap;
  final double height;

  const BannerCarousel({super.key, required this.banners, this.onTap, this.height = 150});

  @override
  State<BannerCarousel> createState() => _BannerCarouselState();
}

class _BannerCarouselState extends State<BannerCarousel> {
  final _page = PageController(viewportFraction: 0.92);
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || widget.banners.length < 2 || !_page.hasClients) return;
      final next = (_index + 1) % widget.banners.length;
      _page.animateToPage(next, duration: const Duration(milliseconds: 450), curve: Curves.easeOut);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.banners.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        SizedBox(
          height: widget.height.h,
          child: PageView.builder(
            controller: _page,
            padEnds: widget.banners.length == 1,
            itemCount: widget.banners.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (_, i) => Padding(
              padding: EdgeInsets.only(right: 8.w),
              child: Pressable(child: _BannerCard(banner: widget.banners[i], onTap: widget.onTap)),
            ),
          ),
        ),
        if (widget.banners.length > 1) ...[
          SizedBox(height: 8.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < widget.banners.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: EdgeInsets.symmetric(horizontal: 3.w),
                  width: i == _index ? 18.w : 6.w,
                  height: 6.w,
                  decoration: BoxDecoration(
                    color: i == _index ? ColorsPath.primary : ColorsPath.progressTrack,
                    borderRadius: BorderRadius.circular(6.r),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _BannerCard extends StatelessWidget {
  final AppBanner banner;
  final ValueChanged<AppBanner>? onTap;

  const _BannerCard({required this.banner, this.onTap});

  /// Picture that fits what the banner opens.
  String get _art {
    final text = '${banner.link} ${banner.title}'.toLowerCase();
    if (text.contains('subscription') || text.contains('20l') || text.contains('can ')) return Art.can;
    if (text.contains('payout') || text.contains('stock') || text.contains('products') || text.contains('shop')) return Art.shop;
    if (text.contains('min') || text.contains('deliver')) return Art.scooter;
    return Art.hero;
  }

  @override
  Widget build(BuildContext context) {
    final gradient = LinearGradient(colors: banner.colors.map(Color.new).toList());
    return GestureDetector(
      onTap: onTap == null ? null : () => onTap!(banner),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20.r),
        child: Container(
          decoration: BoxDecoration(gradient: gradient),
          child: Stack(
            children: [
              if (banner.image != null)
                Positioned.fill(
                  child: Image.network(banner.image!, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox.shrink()),
                ),
              if (banner.image != null)
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [Colors.black.withValues(alpha: 0.55), Colors.transparent]),
                    ),
                  ),
                ),
              if (banner.image == null) ...[
                Positioned(
                  right: -30.w,
                  top: -26.h,
                  child: CircleAvatar(radius: 78.r, backgroundColor: ColorsPath.white.withValues(alpha: 0.12)),
                ),
                Positioned(
                  right: 8.w,
                  top: 12.h,
                  bottom: 12.h,
                  width: 102.w,
                  child: Floating(distance: 6, child: ArtImage(_art)),
                ),
              ],
              Padding(
                padding: EdgeInsets.all(16.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 164.w,
                      child: Text(banner.title,
                          maxLines: 2,
                          style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w800, color: ColorsPath.white, height: 1.2)),
                    ),
                    if (banner.subtitle.isNotEmpty) ...[
                      SizedBox(height: 4.h),
                      SizedBox(
                        width: 164.w,
                        child: Text(banner.subtitle,
                            maxLines: 2, style: TextStyle(fontSize: 11.sp, color: ColorsPath.white.withValues(alpha: 0.9))),
                      ),
                    ],
                    if (banner.ctaLabel.isNotEmpty) ...[
                      SizedBox(height: 10.h),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                        decoration: BoxDecoration(color: ColorsPath.white, borderRadius: BorderRadius.circular(20.r)),
                        child: Text(banner.ctaLabel,
                            style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w800, color: ColorsPath.primary)),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Horizontal brand cards (first one is "20L Can").
class BrandChipsRow extends StatelessWidget {
  final List<BrandChip> brands;
  final String? selected;
  final ValueChanged<BrandChip> onTap;
  final bool showAll;
  final VoidCallback? onAll;

  const BrandChipsRow({super.key, required this.brands, required this.onTap, this.selected, this.showAll = false, this.onAll});

  @override
  Widget build(BuildContext context) {
    final items = [
      if (showAll) const BrandChip(id: 'all', name: 'All'),
      ...brands,
    ];
    return SizedBox(
      height: 84.h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.zero,
        itemCount: items.length,
        separatorBuilder: (_, _) => SizedBox(width: 10.w),
        itemBuilder: (_, i) {
          final b = items[i];
          final isSelected = b.id == 'all' ? selected == null : selected == b.name;
          return GestureDetector(
            onTap: () => b.id == 'all' ? onAll?.call() : onTap(b),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 76.w,
              padding: EdgeInsets.all(8.w),
              decoration: BoxDecoration(
                color: isSelected ? ColorsPath.primary : ColorsPath.white,
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(color: isSelected ? ColorsPath.primary : ColorsPath.border),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 36.w,
                    height: 36.w,
                    decoration: BoxDecoration(
                      color: isSelected ? ColorsPath.white.withValues(alpha: 0.2) : ColorsPath.pillBackground,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    clipBehavior: Clip.antiAlias,
                    child: b.logo != null
                        ? Image.network(b.logo!, fit: BoxFit.cover, errorBuilder: (_, _, _) => _initials(b, isSelected))
                        : b.isCategory
                            ? ArtImage(Art.can, height: 30.w)
                            : b.id == 'all'
                                ? Icon(Icons.apps, size: 18.sp, color: isSelected ? ColorsPath.white : ColorsPath.primary)
                                : _initials(b, isSelected),
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    b.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w700,
                      color: isSelected ? ColorsPath.white : ColorsPath.textPrimary,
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

  Widget _initials(BrandChip b, bool selected) => Text(
        b.name.trim().isEmpty ? '?' : b.name.trim().substring(0, 1).toUpperCase(),
        style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w800, color: selected ? ColorsPath.white : ColorsPath.primary),
      );
}
