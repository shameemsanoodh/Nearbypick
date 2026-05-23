import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shimmer/shimmer.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/models/models.dart';

class ShopDetailScreen extends StatelessWidget {
  final String merchantId;
  const ShopDetailScreen({super.key, required this.merchantId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('merchants')
          .doc(merchantId)
          .snapshots(),
      builder: (ctx, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const _ShopDetailShimmer();
        }
        if (!snap.hasData || !snap.data!.exists) {
          return Scaffold(
            appBar: AppBar(title: const Text('Shop')),
            body: const Center(child: Text('Shop not found')),
          );
        }
        final merchant = Merchant.fromFirestore(snap.data!);
        return _ShopDetailBody(merchant: merchant);
      },
    );
  }
}

class _ShopDetailBody extends StatelessWidget {
  final Merchant merchant;
  const _ShopDetailBody({required this.merchant});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isOpen = merchant.isOpen;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // ─── Sliver App Bar with banner ──────────────────────────────────
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  merchant.coverImageUrl.isNotEmpty
                      ? Image.network(merchant.coverImageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              const _BannerPlaceholder())
                      : const _BannerPlaceholder(),
                  // Gradient overlay
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.black54],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ─── Shop Header ───────────────────────────────────────
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.2),
                          ),
                        ),
                        child: merchant.logoUrl.isNotEmpty
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: Image.network(merchant.logoUrl,
                                    fit: BoxFit.cover),
                              )
                            : const Icon(Icons.store_rounded,
                                color: AppColors.primary, size: 30),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              merchant.shopName,
                              style: AppTextStyles.h2(
                                  color: isDark
                                      ? Colors.white
                                      : AppColors.textPrimary),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              merchant.categories.join(' · '),
                              style: AppTextStyles.body(
                                  color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      _OpenBadge(isOpen: isOpen),
                    ],
                  ),

                  if (merchant.description.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      merchant.description,
                      style: AppTextStyles.body(
                          color: AppColors.textSecondary),
                    ),
                  ],

                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 16),

                  // ─── Info Rows ─────────────────────────────────────────
                  if (merchant.address.isNotEmpty)
                    _InfoRow(
                      icon: Icons.location_on_rounded,
                      text: merchant.address,
                    ),
                  if (merchant.phone.isNotEmpty)
                    _InfoRow(
                      icon: Icons.phone_rounded,
                      text: merchant.phone,
                    ),
                  _InfoRow(
                    icon: Icons.access_time_rounded,
                    text: '${merchant.openingTime ?? '--'} – ${merchant.closingTime ?? '--'}',
                  ),

                  const SizedBox(height: 20),

                  // ─── Product Tags ──────────────────────────────────────
                  if (merchant.productTags.isNotEmpty) ...[
                    Text('Products & Services',
                        style: AppTextStyles.h3(
                            color: isDark
                                ? Colors.white
                                : AppColors.textPrimary)),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: merchant.productTags
                          .map((tag) => Chip(
                                label: Text(tag),
                                backgroundColor: AppColors.primary
                                    .withValues(alpha: 0.08),
                                labelStyle: AppTextStyles.caption(
                                    color: AppColors.primary),
                              ))
                          .toList(),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // ─── Payment Methods ───────────────────────────────────
                  if (merchant.upiId.isNotEmpty || true) ...[
                    Text('Payment Methods',
                        style: AppTextStyles.h3(
                            color: isDark
                                ? Colors.white
                                : AppColors.textPrimary)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        if (merchant.upiId.isNotEmpty)
                          _PaymentChip(
                              label: 'UPI',
                              icon: Icons.payment_rounded),
                        if (true)
                          _PaymentChip(
                              label: 'Cash',
                              icon: Icons.money_rounded),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],

                  // ─── Action Buttons ────────────────────────────────────
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => context.go('/search'),
                          icon: const Icon(Icons.campaign_rounded),
                          label: const Text('Broadcast Query'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: isOpen
                              ? () => context.push('/reserve', extra: {
                                    'merchantId': merchant.merchantId,
                                    'broadcastId': '',
                                  })
                              : null,
                          icon: const Icon(Icons.bookmark_add_rounded),
                          label: const Text('Reserve Now'),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Helper Widgets ───────────────────────────────────────────────────────────
class _BannerPlaceholder extends StatelessWidget {
  const _BannerPlaceholder();
  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primary.withValues(alpha: 0.15),
      child: const Center(
        child: Icon(Icons.store_mall_directory_rounded,
            size: 64, color: AppColors.primary),
      ),
    );
  }
}

class _OpenBadge extends StatelessWidget {
  final bool isOpen;
  const _OpenBadge({required this.isOpen});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isOpen
            ? AppColors.success.withValues(alpha: 0.12)
            : AppColors.closedBadge.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isOpen
              ? AppColors.success.withValues(alpha: 0.3)
              : AppColors.closedBadge.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: isOpen ? AppColors.success : AppColors.closedBadge,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            isOpen ? 'Open Now' : 'Closed',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: isOpen ? AppColors.success : AppColors.closedBadge,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _InfoRow({required this.icon, required this.text});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: AppTextStyles.body()),
          ),
        ],
      ),
    );
  }
}

class _PaymentChip extends StatelessWidget {
  final String label;
  final IconData icon;
  const _PaymentChip({required this.label, required this.icon});
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.success),
          const SizedBox(width: 6),
          Text(label,
              style: AppTextStyles.label(color: AppColors.success)),
        ],
      ),
    );
  }
}

// ─── Shimmer ──────────────────────────────────────────────────────────────────
class _ShopDetailShimmer extends StatelessWidget {
  const _ShopDetailShimmer();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Shimmer.fromColors(
        baseColor: AppColors.shimmerBase,
        highlightColor: AppColors.shimmerHigh,
        child: Column(
          children: [
            Container(height: 220, color: Colors.white),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14))),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                                width: 160,
                                height: 20,
                                color: Colors.white),
                            const SizedBox(height: 8),
                            Container(
                                width: 120,
                                height: 14,
                                color: Colors.white),
                          ],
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
    );
  }
}
