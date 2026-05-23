import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/models/models.dart';
import '../../../core/providers/providers.dart';

class ReserveScreen extends StatefulWidget {
  final String merchantId;
  final String broadcastId;
  final double? proposedPrice;
  final String merchantMessage;

  const ReserveScreen({
    super.key,
    required this.merchantId,
    required this.broadcastId,
    this.proposedPrice,
    this.merchantMessage = '',
  });

  @override
  State<ReserveScreen> createState() => _ReserveScreenState();
}

class _ReserveScreenState extends State<ReserveScreen> {
  Merchant? _merchant;
  bool _isLoading = true;
  bool _isReserving = false;
  final _descCtrl = TextEditingController();
  double? _agreePrice;
  bool _upiSelected = true;

  @override
  void initState() {
    super.initState();
    _agreePrice = widget.proposedPrice;
    _loadMerchant();
  }

  Future<void> _loadMerchant() async {
    final doc = await FirebaseFirestore.instance
        .collection('merchants')
        .doc(widget.merchantId)
        .get();
    if (doc.exists) {
      setState(() {
        _merchant = Merchant.fromFirestore(doc);
        _isLoading = false;
        // UPI available only if merchant has upiId
        _upiSelected = _merchant?.upiId.isNotEmpty ?? false;
      });
    } else {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _createReservation() async {
    setState(() => _isReserving = true);
    try {
      final user = context.read<UserProvider>().user;
      if (user == null) throw 'User not logged in';
      if (_merchant == null) throw 'Merchant not found';

      final amount = _agreePrice ?? 0.0;
      final upiId = _upiSelected ? _merchant!.upiId : '';
      final upiName = _upiSelected ? _merchant!.upiName : '';

      final reservation = Reservation(
        reservationId: '',
        userId: user.userId,
        merchantId: widget.merchantId,
        broadcastId: widget.broadcastId,
        shopName: _merchant!.shopName,
        productDescription: _descCtrl.text.trim(),
        amount: amount,
        upiId: upiId,
        upiName: upiName,
        status: ReservationStatus.pending,
        createdAt: DateTime.now(),
      );

      final ref = await FirebaseFirestore.instance
          .collection('reservations')
          .add(reservation.toMap());

      // If UPI and has upiId, launch UPI deep link
      if (_upiSelected && upiId.isNotEmpty && amount > 0) {
        final upiUrl =
            'upi://pay?pa=$upiId&pn=${Uri.encodeComponent(_merchant!.shopName)}'
            '&am=${amount.toStringAsFixed(2)}'
            '&tn=NearbyPick-${ref.id.substring(0, 8)}&cu=INR';
        final uri = Uri.parse(upiUrl);
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
          await ref.update({'status': 'payment_initiated'});
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Reservation created successfully!'),
            backgroundColor: AppColors.success,
          ),
        );
        context.go('/reservations');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isReserving = false);
    }
  }

  @override
  void dispose() {
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Reserve & Pay')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── Merchant Card ────────────────────────────────────────────
            if (_merchant != null) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.2)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 8,
                    )
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.store_rounded,
                          color: AppColors.primary, size: 28),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _merchant!.shopName,
                            style: AppTextStyles.bodyMedium(
                                color: isDark
                                    ? Colors.white
                                    : AppColors.textPrimary),
                          ),
                          Text(
                            _merchant!.address.isNotEmpty
                                ? _merchant!.address
                                : 'Nearby',
                            style: AppTextStyles.caption(),
                          ),
                        ],
                      ),
                    ),
                    _OpenBadge(isOpen: _merchant!.isOpen),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],

            // ─── Merchant message ─────────────────────────────────────────
            if (widget.merchantMessage.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: AppColors.accent.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.message_rounded,
                        color: AppColors.accent, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        widget.merchantMessage,
                        style: AppTextStyles.body(
                            color: AppColors.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],

            // ─── Price ────────────────────────────────────────────────────
            Text('Agreed Price (₹)', style: AppTextStyles.label()),
            const SizedBox(height: 8),
            TextFormField(
              initialValue: _agreePrice?.toStringAsFixed(0) ?? '',
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                prefixText: '₹ ',
                hintText: 'Enter agreed price',
              ),
              onChanged: (v) =>
                  setState(() => _agreePrice = double.tryParse(v)),
            ),

            const SizedBox(height: 20),

            // ─── Product Description ──────────────────────────────────────
            Text('Product / Service Description',
                style: AppTextStyles.label()),
            const SizedBox(height: 8),
            TextField(
              controller: _descCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Describe what you need (product, quantity, etc.)',
              ),
            ),

            const SizedBox(height: 20),

            // ─── Payment Method ───────────────────────────────────────────
            Text('Payment Method', style: AppTextStyles.label()),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _PaymentOption(
                    label: 'UPI',
                    icon: Icons.account_balance_wallet_rounded,
                    isSelected: _upiSelected,
                    onTap: () => setState(() => _upiSelected = true),
                    enabled: _merchant?.upiId.isNotEmpty ?? false,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _PaymentOption(
                    label: 'Cash',
                    icon: Icons.money_rounded,
                    isSelected: !_upiSelected,
                    onTap: () => setState(() => _upiSelected = false),
                    enabled: true,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // ─── Reserve Button ───────────────────────────────────────────
            ElevatedButton.icon(
              onPressed: _isReserving ? null : _createReservation,
              icon: _isReserving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : Icon(_upiSelected
                      ? Icons.payment_rounded
                      : Icons.bookmark_add_rounded),
              label: Text(_isReserving
                  ? 'Processing...'
                  : _upiSelected
                      ? 'Reserve & Pay via UPI'
                      : 'Reserve & Pay Cash'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 56),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),

            const SizedBox(height: 12),
            Text(
              _upiSelected
                  ? '* UPI deep link will open your preferred UPI app'
                  : '* Pay directly at the shop when you visit',
              style: AppTextStyles.caption(color: AppColors.textMuted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
          ],
        ),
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isOpen
            ? AppColors.success.withValues(alpha: 0.1)
            : AppColors.closedBadge.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        isOpen ? 'Open' : 'Closed',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: isOpen ? AppColors.success : AppColors.closedBadge,
        ),
      ),
    );
  }
}

class _PaymentOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;
  final bool enabled;

  const _PaymentOption({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
    required this.enabled,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary
              : (isDark ? AppColors.surfaceDark : Colors.white),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? AppColors.primary
                : (enabled
                    ? AppColors.primary.withValues(alpha: 0.3)
                    : Colors.grey.withValues(alpha: 0.2)),
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isSelected
                  ? Colors.white
                  : (enabled ? AppColors.primary : Colors.grey),
              size: 28,
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: isSelected
                    ? Colors.white
                    : (enabled ? AppColors.textPrimary : Colors.grey),
              ),
            ),
            if (!enabled)
              Text('Unavailable',
                  style: AppTextStyles.caption(color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}
