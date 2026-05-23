import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/providers/providers.dart';
import '../../../core/models/models.dart';

class MerchantsScreen extends StatefulWidget {
  const MerchantsScreen({super.key});
  @override
  State<MerchantsScreen> createState() => _MerchantsScreenState();
}

class _MerchantsScreenState extends State<MerchantsScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ChangeNotifierProvider(
      create: (_) => AdminMerchantsProvider()..loadMerchants(),
      child: Consumer<AdminMerchantsProvider>(
        builder: (context, merchantsProv, _) {
          return Scaffold(
            backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
            appBar: AppBar(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              title: Text('Merchants (${merchantsProv.merchants.length})'),
              actions: [
                IconButton(
                  icon: Icon(merchantsProv.showUnverifiedOnly ? Icons.filter_alt : Icons.filter_alt_outlined),
                  onPressed: merchantsProv.toggleUnverifiedFilter,
                  tooltip: 'Show unverified only',
                ),
                IconButton(icon: const Icon(Icons.refresh), onPressed: merchantsProv.loadMerchants),
              ],
            ),
            body: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: merchantsProv.setSearch,
                    style: AppTextStyles.body(color: isDark ? Colors.white : AppColors.textPrimary),
                    decoration: InputDecoration(
                      hintText: 'Search by shop name or city...',
                      hintStyle: AppTextStyles.body(color: AppColors.textMuted),
                      prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                  ),
                ),
                if (merchantsProv.showUnverifiedOnly)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.filter_list, color: AppColors.warning, size: 16),
                          const SizedBox(width: 8),
                          Text('Showing unverified merchants only', style: AppTextStyles.caption(color: AppColors.warning)),
                        ],
                      ),
                    ),
                  ),
                Expanded(
                  child: merchantsProv.isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : merchantsProv.merchants.isEmpty
                          ? Center(child: Text('No merchants found', style: AppTextStyles.body(color: AppColors.textMuted)))
                          : ListView.builder(
                              itemCount: merchantsProv.merchants.length,
                              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                              itemBuilder: (context, idx) {
                                return _MerchantCard(
                                  merchant: merchantsProv.merchants[idx],
                                  isDark: isDark,
                                  onVerify: () => merchantsProv.verifyMerchant(merchantsProv.merchants[idx].merchantId),
                                  onToggle: (v) => merchantsProv.toggleMerchantActive(merchantsProv.merchants[idx].merchantId, v),
                                );
                              },
                            ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _MerchantCard extends StatelessWidget {
  final Merchant merchant;
  final bool isDark;
  final VoidCallback onVerify;
  final ValueChanged<bool> onToggle;

  const _MerchantCard({required this.merchant, required this.isDark, required this.onVerify, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: merchant.isVerified ? null : Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.06), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.accent.withValues(alpha: 0.15),
                backgroundImage: merchant.logoUrl.isNotEmpty ? NetworkImage(merchant.logoUrl) : null,
                child: merchant.logoUrl.isEmpty ? const Icon(Icons.store, color: AppColors.accent) : null,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(merchant.shopName, style: AppTextStyles.bodyMedium()),
                    Text(merchant.ownerName, style: AppTextStyles.caption()),
                    Text(merchant.phone, style: AppTextStyles.caption(color: AppColors.textMuted)),
                  ],
                ),
              ),
              Switch(value: merchant.isOpen, onChanged: onToggle, activeColor: AppColors.success),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              const Icon(Icons.location_on_outlined, size: 14, color: AppColors.textMuted),
              const SizedBox(width: 4),
              Expanded(child: Text(merchant.city.isNotEmpty ? merchant.city : 'Location not set', style: AppTextStyles.caption())),
              if (!merchant.isVerified)
                ElevatedButton.icon(
                  onPressed: onVerify,
                  icon: const Icon(Icons.verified, size: 14),
                  label: const Text('Verify'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    textStyle: const TextStyle(fontSize: 12),
                    minimumSize: const Size(0, 32),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.verified, color: AppColors.success, size: 12),
                      const SizedBox(width: 4),
                      Text('Verified', style: AppTextStyles.caption(color: AppColors.success)),
                    ],
                  ),
                ),
            ],
          ),
          if (merchant.categories.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: 4,
              children: merchant.categories.take(3).map((cat) => Chip(
                label: Text(cat, style: const TextStyle(fontSize: 11)),
                padding: EdgeInsets.zero,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
                backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                labelStyle: const TextStyle(fontSize: 11, color: AppColors.primary),
              )).toList(),
            ),
          ],
          Row(
            children: [
              Text('Rating: ${merchant.rating.toStringAsFixed(1)} ⭐ (${merchant.totalReviews} reviews)', style: AppTextStyles.caption()),
              const Spacer(),
              if (merchant.shopLocationUrl.isNotEmpty)
                TextButton.icon(
                  onPressed: () async {
                    final uri = Uri.tryParse(merchant.shopLocationUrl);
                    if (uri != null) await launchUrl(uri);
                  },
                  icon: const Icon(Icons.map_outlined, size: 14),
                  label: const Text('Map', style: TextStyle(fontSize: 12)),
                  style: TextButton.styleFrom(foregroundColor: AppColors.accent),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
