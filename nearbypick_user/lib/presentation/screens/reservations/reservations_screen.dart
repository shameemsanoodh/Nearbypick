import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/models/models.dart';
import '../../../core/providers/providers.dart';
import '../../../core/services/firebase_service.dart';

class ReservationsScreen extends StatefulWidget {
  const ReservationsScreen({super.key});
  @override
  State<ReservationsScreen> createState() => _ReservationsScreenState();
}

class _ReservationsScreenState extends State<ReservationsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserProvider>().user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Reservations'),
        bottom: TabBar(
          controller: _tabCtrl,
          tabs: const [
            Tab(text: 'Active'),
            Tab(text: 'Completed'),
            Tab(text: 'Cancelled'),
          ],
        ),
      ),
      body: user == null
          ? const Center(child: Text('Please log in to see reservations'))
          : StreamBuilder<List<Reservation>>(
              stream: FirestoreService()
                  .userReservationsStream(user.userId),
              builder: (ctx, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: 4,
                    itemBuilder: (_, __) => const _ReservationShimmer(),
                  );
                }
                final all = snap.data ?? [];
                final active = all
                    .where((r) =>
                        r.status == ReservationStatus.pending ||
                        r.status == ReservationStatus.paymentInitiated)
                    .toList();
                final completed = all
                    .where((r) =>
                        r.status == ReservationStatus.completed ||
                        r.status == ReservationStatus.paid)
                    .toList();
                final cancelled = all
                    .where((r) =>
                        r.status == ReservationStatus.cancelled)
                    .toList();

                return TabBarView(
                  controller: _tabCtrl,
                  children: [
                    _ReservationList(
                        reservations: active,
                        emptyMsg: 'No active reservations'),
                    _ReservationList(
                        reservations: completed,
                        emptyMsg: 'No completed reservations'),
                    _ReservationList(
                        reservations: cancelled,
                        emptyMsg: 'No cancelled reservations'),
                  ],
                );
              },
            ),
    );
  }
}

class _ReservationList extends StatelessWidget {
  final List<Reservation> reservations;
  final String emptyMsg;

  const _ReservationList(
      {required this.reservations, required this.emptyMsg});

  @override
  Widget build(BuildContext context) {
    if (reservations.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.bookmark_border_rounded,
                size: 60, color: AppColors.textMuted),
            const SizedBox(height: 16),
            Text(emptyMsg,
                style:
                    AppTextStyles.body(color: AppColors.textSecondary)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: reservations.length,
      itemBuilder: (ctx, i) =>
          _ReservationCard(reservation: reservations[i]),
    );
  }
}

class _ReservationCard extends StatelessWidget {
  final Reservation reservation;
  const _ReservationCard({required this.reservation});

  Color get _statusColor {
    switch (reservation.status) {
      case ReservationStatus.pending:
        return AppColors.warning;
      case ReservationStatus.paymentInitiated:
        return AppColors.accent;
      case ReservationStatus.paid:
        return AppColors.success;
      case ReservationStatus.completed:
        return AppColors.success;
      case ReservationStatus.cancelled:
        return AppColors.error;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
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
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.store_rounded,
                    color: AppColors.primary, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reservation.shopName.isNotEmpty
                          ? reservation.shopName
                          : 'Shop #${reservation.merchantId.substring(0, 6)}',
                      style: AppTextStyles.bodyMedium(
                          color: isDark
                              ? Colors.white
                              : AppColors.textPrimary),
                    ),
                    if (reservation.createdAt != null)
                      Text(
                        _formatDate(reservation.createdAt!),
                        style: AppTextStyles.caption(),
                      ),
                  ],
                ),
              ),
              _StatusChip(
                label: reservation.status.label,
                color: _statusColor,
              ),
            ],
          ),
          if (reservation.amount > 0) ...[
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.currency_rupee_rounded,
                    size: 16, color: AppColors.textSecondary),
                Text(
                  reservation.amount.toStringAsFixed(0),
                  style: AppTextStyles.bodyMedium(
                      color: AppColors.success),
                ),
                const Spacer(),
                const Icon(Icons.payment_rounded,
                    size: 16, color: AppColors.textMuted),
                const SizedBox(width: 4),
                Text(
                  reservation.upiId.isNotEmpty ? 'UPI' : 'CASH',
                  style: AppTextStyles.caption(),
                ),
              ],
            ),
          ],
          if (reservation.productDescription.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              reservation.productDescription,
              style: AppTextStyles.caption(color: AppColors.textSecondary),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () =>
                context.push('/shop/${reservation.merchantId}'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 38),
              padding: const EdgeInsets.symmetric(vertical: 8),
            ),
            child: const Text('View Shop'),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    return '${dt.day}/${dt.month}/${dt.year}  ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final Color color;
  const _StatusChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(label,
          style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color)),
    );
  }
}

class _ReservationShimmer extends StatelessWidget {
  const _ReservationShimmer();
  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.shimmerBase,
      highlightColor: AppColors.shimmerHigh,
      child: Container(
        height: 110,
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }
}
