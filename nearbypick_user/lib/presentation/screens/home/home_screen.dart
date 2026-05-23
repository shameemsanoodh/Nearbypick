import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';
import 'package:geolocator/geolocator.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/models/models.dart';
import '../../../core/providers/providers.dart';
import '../../../core/constants/app_categories.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Position? _position;
  bool _locationLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initLocation());
  }

  Future<void> _initLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() => _locationLoading = false);
        return;
      }
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.deniedForever) {
        setState(() => _locationLoading = false);
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium),
      );
      setState(() {
        _position = pos;
        _locationLoading = false;
      });
      if (mounted) {
        final user = context.read<UserProvider>().user;
        final radius = user?.searchRadius ?? 5.0;
        context.read<ShopListProvider>().startListening(
          lat: pos.latitude,
          lng: pos.longitude,
          radiusKm: radius,
        );
      }
    } catch (_) {
      setState(() => _locationLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final userProv = context.watch<UserProvider>();
    final shopProv = context.watch<ShopListProvider>();
    final notifProv = context.watch<NotificationsProvider>();
    final user = userProv.user;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _initLocation,
        child: CustomScrollView(
          slivers: [
            // ─── App Bar ─────────────────────────────────────────────────────
            SliverAppBar(
              floating: true,
              snap: true,
              backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
              elevation: 0,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hello, ${user?.name.split(' ').first ?? 'there'} 👋',
                    style: AppTextStyles.h3(
                      color: isDark ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                  Row(
                    children: [
                      const Icon(Icons.location_on_rounded,
                          color: AppColors.primary, size: 14),
                      const SizedBox(width: 4),
                      Text(
                        _locationLoading
                            ? 'Getting location...'
                            : _position != null
                                ? 'Near you'
                                : 'Location unavailable',
                        style: AppTextStyles.caption(),
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                Stack(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.notifications_rounded),
                      onPressed: () => context.push('/notifications'),
                    ),
                    if (notifProv.unreadCount > 0)
                      Positioned(
                        right: 8,
                        top: 8,
                        child: Container(
                          width: 16,
                          height: 16,
                          decoration: const BoxDecoration(
                            color: AppColors.error,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              '${notifProv.unreadCount}',
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 9),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),

            // ─── Hero Search Bar ──────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: GestureDetector(
                  onTap: () => context.go('/search'),
                  child: Container(
                    height: 52,
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E2538) : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        )
                      ],
                    ),
                    child: Row(
                      children: [
                        const SizedBox(width: 16),
                        const Icon(Icons.search_rounded,
                            color: AppColors.primary, size: 22),
                        const SizedBox(width: 12),
                        Text(
                          'What are you looking for?',
                          style: AppTextStyles.body(color: AppColors.textMuted),
                        ),
                        const Spacer(),
                        Container(
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Search',
                            style: AppTextStyles.caption(
                                color: AppColors.primary),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // ─── Category Scroll ──────────────────────────────────────────────
            SliverToBoxAdapter(
              child: _CategoryScroll(
                selected: shopProv.selectedCategory,
                onSelect: (cat) => shopProv.selectCategory(cat),
              ),
            ),

            // ─── Section Header ───────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    Text(
                      shopProv.selectedCategory != null
                          ? '${shopProv.selectedCategory} Shops'
                          : 'Shops Near You',
                      style: AppTextStyles.h3(
                        color: isDark ? Colors.white : AppColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    if (!_locationLoading && _position != null)
                      Text(
                        '${shopProv.shops.length} found',
                        style: AppTextStyles.caption(),
                      ),
                  ],
                ),
              ),
            ),

            // ─── Shop Cards ───────────────────────────────────────────────────
            if (_locationLoading || shopProv.isLoading)
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, i) => const _ShopCardShimmer(),
                  childCount: 4,
                ),
              )
            else if (!_locationLoading && _position == null)
              const SliverFillRemaining(
                child: Center(
                  child: _LocationErrorWidget(),
                ),
              )
            else if (shopProv.shops.isEmpty)
              const SliverFillRemaining(
                child: Center(
                  child: _EmptyShopsWidget(),
                ),
              )
            else
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) {
                    final shop = shopProv.shops[i];
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 6),
                      child: _ShopCard(
                        merchant: shop,
                        userLat: _position?.latitude ?? 0,
                        userLng: _position?.longitude ?? 0,
                        onTap: () =>
                            context.push('/shop/${shop.merchantId}'),
                      ),
                    );
                  },
                  childCount: shopProv.shops.length,
                ),
              ),

            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }
}

// ─── Category Horizontal Scroll ───────────────────────────────────────────────
class _CategoryScroll extends StatelessWidget {
  final String? selected;
  final ValueChanged<String?> onSelect;
  const _CategoryScroll({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 90,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: AppCategories.all.length + 1,
        itemBuilder: (ctx, i) {
          if (i == 0) {
            final isSelected = selected == null;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: _CategoryChip(
                icon: Icons.shopping_bag_rounded,
                label: 'All',
                color: AppColors.primary,
                isSelected: isSelected,
                onTap: () => onSelect(null),
              ),
            );
          }
          final cat = AppCategories.all[i - 1];
          final isSelected = selected == cat.name;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: _CategoryChip(
              icon: cat.icon,
              label: cat.name,
              color: cat.color,
              isSelected: isSelected,
              onTap: () => onSelect(isSelected ? null : cat.name),
            ),
          );
        },
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 70,
        decoration: BoxDecoration(
          color: isSelected ? color : color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(14),
          border: isSelected
              ? null
              : Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: isSelected ? Colors.white : color, size: 22),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Shop Card ────────────────────────────────────────────────────────────────
class _ShopCard extends StatelessWidget {
  final Merchant merchant;
  final double userLat;
  final double userLng;
  final VoidCallback onTap;

  const _ShopCard({
    required this.merchant,
    required this.userLat,
    required this.userLng,
    required this.onTap,
  });

  double get _distKm {
    if (merchant.location == null) return 0;
    // Haversine approx
    const r = 6371.0;
    final lat1 = userLat * 3.14159 / 180;
    final lat2 = merchant.location!.latitude * 3.14159 / 180;
    final dLat = (merchant.location!.latitude - userLat) * 3.14159 / 180;
    final dLng = (merchant.location!.longitude - userLng) * 3.14159 / 180;
    final a = (dLat / 2) * (dLat / 2) +
        (dLng / 2) * (dLng / 2) * (lat1 + lat2).abs();
    return r * 2 * (a > 1 ? 1 : (a < 0 ? 0 : a));
  }

  @override
  Widget build(BuildContext context) {
    final isOpen = merchant.isOpen;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 300),
        opacity: isOpen ? 1.0 : 0.6,
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Shop image / banner
              ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
                child: ColorFiltered(
                  colorFilter: isOpen
                      ? const ColorFilter.mode(
                          Colors.transparent, BlendMode.saturation)
                      : const ColorFilter.matrix([
                          0.2126, 0.7152, 0.0722, 0, 0,
                          0.2126, 0.7152, 0.0722, 0, 0,
                          0.2126, 0.7152, 0.0722, 0, 0,
                          0, 0, 0, 1, 0,
                        ]),
                  child: merchant.coverImageUrl.isNotEmpty
                      ? Image.network(
                          merchant.coverImageUrl,
                          height: 140,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              const _ShopBannerPlaceholder(),
                        )
                      : const _ShopBannerPlaceholder(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    // Shop logo
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: merchant.logoUrl.isNotEmpty
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.network(merchant.logoUrl,
                                  fit: BoxFit.cover),
                            )
                          : const Icon(Icons.store_rounded,
                              color: AppColors.primary, size: 24),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            merchant.shopName,
                            style: AppTextStyles.bodyMedium(
                              color: isDark
                                  ? Colors.white
                                  : AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            merchant.categories.take(2).join(' · '),
                            style: AppTextStyles.caption(),
                            maxLines: 1,
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _StatusBadge(isOpen: isOpen),
                        const SizedBox(height: 4),
                        Text(
                          '${_distKm.toStringAsFixed(1)} km',
                          style: AppTextStyles.caption(
                              color: AppColors.textMuted),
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
    );
  }
}

class _ShopBannerPlaceholder extends StatelessWidget {
  const _ShopBannerPlaceholder();
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 140,
      color: AppColors.primary.withValues(alpha: 0.1),
      child: const Center(
        child: Icon(Icons.store_mall_directory_rounded,
            size: 48, color: AppColors.primary),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final bool isOpen;
  const _StatusBadge({required this.isOpen});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isOpen
            ? AppColors.success.withValues(alpha: 0.12)
            : AppColors.closedBadge.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: isOpen ? AppColors.success : AppColors.closedBadge,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            isOpen ? 'Open' : 'Closed',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: isOpen ? AppColors.success : AppColors.closedBadge,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Shimmer Placeholder ──────────────────────────────────────────────────────
class _ShopCardShimmer extends StatelessWidget {
  const _ShopCardShimmer();
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Shimmer.fromColors(
        baseColor: AppColors.shimmerBase,
        highlightColor: AppColors.shimmerHigh,
        child: Container(
          height: 220,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}

// ─── Empty / Error Widgets ────────────────────────────────────────────────────
class _EmptyShopsWidget extends StatelessWidget {
  const _EmptyShopsWidget();
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.store_outlined, size: 64, color: AppColors.textMuted),
          const SizedBox(height: 16),
          Text('No shops found nearby',
              style: AppTextStyles.h3(color: AppColors.textSecondary)),
          const SizedBox(height: 8),
          Text(
            'Try increasing your search radius in Profile settings.',
            style: AppTextStyles.body(color: AppColors.textMuted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _LocationErrorWidget extends StatelessWidget {
  const _LocationErrorWidget();
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.location_off_rounded,
              size: 64, color: AppColors.textMuted),
          const SizedBox(height: 16),
          Text('Location Required',
              style: AppTextStyles.h3(color: AppColors.textSecondary)),
          const SizedBox(height: 8),
          Text(
            'Enable location permission to see shops near you.',
            style: AppTextStyles.body(color: AppColors.textMuted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
