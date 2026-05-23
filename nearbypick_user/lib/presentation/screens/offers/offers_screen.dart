import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/models/models.dart';
import '../../../core/providers/providers.dart';
import '../../../core/services/firebase_service.dart';

class OffersScreen extends StatelessWidget {
  const OffersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserProvider>().user;

    return Scaffold(
      appBar: AppBar(title: const Text('My Offers')),
      body: user == null
          ? const Center(child: Text('Please log in to view offers'))
          : StreamBuilder<List<MerchantOffer>>(
              stream: FirestoreService().userOffersStream(user.userId),
              builder: (ctx, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: 4,
                    itemBuilder: (_, __) => const _OfferShimmer(),
                  );
                }

                final offers = snap.data ?? [];

                if (offers.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.local_offer_outlined,
                            size: 64, color: AppColors.textMuted),
                        const SizedBox(height: 16),
                        Text('No offers yet',
                            style: AppTextStyles.h3(
                                color: AppColors.textSecondary)),
                        const SizedBox(height: 8),
                        Text(
                          'Complete your profile and enable location\nto receive personalized offers from shops.',
                          style: AppTextStyles.body(
                              color: AppColors.textMuted),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: offers.length,
                  itemBuilder: (ctx, i) => _OfferCard(offer: offers[i]),
                );
              },
            ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  final MerchantOffer offer;
  const _OfferCard({required this.offer});

  bool get _isExpired =>
      offer.validTill != null &&
      offer.validTill!.isBefore(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Opacity(
      opacity: _isExpired ? 0.6 : 1.0,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _isExpired
                ? Colors.grey.withValues(alpha: 0.2)
                : AppColors.primary.withValues(alpha: 0.25),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
            )
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: _isExpired
                    ? null
                    : const LinearGradient(
                        colors: [AppColors.primary, AppColors.accent],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                color: _isExpired ? Colors.grey.withValues(alpha: 0.1) : null,
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(16)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.local_offer_rounded,
                      color: Colors.white, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      offer.title,
                      style: TextStyle(
                        color: _isExpired ? AppColors.textSecondary : Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  if (_isExpired)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.grey.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text('Expired',
                          style: TextStyle(
                              fontSize: 11, color: Colors.grey)),
                    ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (offer.description != null)
                    Text(
                      offer.description!,
                      style: AppTextStyles.body(
                          color: AppColors.textSecondary),
                    ),

                  const SizedBox(height: 12),

                  Row(
                    children: [
                      if (offer.discountText.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.success
                                .withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: AppColors.success
                                  .withValues(alpha: 0.3),
                            ),
                          ),
                          child: Text(
                            offer.discountText,
                            style: AppTextStyles.label(
                                color: AppColors.success),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      if (offer.validTill != null)
                        Row(
                          children: [
                            const Icon(Icons.access_time_rounded,
                                size: 14,
                                color: AppColors.textMuted),
                            const SizedBox(width: 4),
                            Text(
                              'Expires ${_formatDate(offer.validTill!)}',
                              style: AppTextStyles.caption(),
                            ),
                          ],
                        ),
                    ],
                  ),

                  if (!_isExpired) ...[
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () =>
                          context.push('/shop/${offer.merchantId}'),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 42),
                      ),
                      child: const Text('View Shop'),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) =>
      '${dt.day}/${dt.month}/${dt.year}';
}

class _OfferShimmer extends StatelessWidget {
  const _OfferShimmer();
  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.shimmerBase,
      highlightColor: AppColors.shimmerHigh,
      child: Container(
        height: 130,
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }
}
