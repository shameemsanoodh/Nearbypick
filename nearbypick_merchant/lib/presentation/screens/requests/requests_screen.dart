import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/models/models.dart';
import '../../../core/providers/providers.dart';
import '../../../core/services/firebase_service.dart';

class RequestsScreen extends StatefulWidget {
  const RequestsScreen({super.key});
  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen>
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
    final merchant = context.watch<MerchantProvider>().merchant;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Customer Requests'),
        bottom: TabBar(
          controller: _tabCtrl,
          tabs: const [
            Tab(text: 'Pending'),
            Tab(text: 'Completed'),
            Tab(text: 'All'),
          ],
        ),
      ),
      body: merchant == null
          ? const Center(child: CircularProgressIndicator())
          : StreamBuilder<List<Reservation>>(
              stream: FirestoreService()
                  .merchantReservationsStream(merchant.merchantId),
              builder: (ctx, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: 4,
                    itemBuilder: (_, __) => const _RequestShimmer(),
                  );
                }
                final all = snap.data ?? [];
                final pending = all.where((r) =>
                    r.status == ReservationStatus.pending ||
                    r.status == ReservationStatus.paymentInitiated).toList();
                final completed = all.where((r) =>
                    r.status == ReservationStatus.completed ||
                    r.status == ReservationStatus.paid).toList();

                return TabBarView(
                  controller: _tabCtrl,
                  children: [
                    _ReqList(reservations: pending, emptyMsg: 'No pending requests', showActions: true),
                    _ReqList(reservations: completed, emptyMsg: 'No completed requests', showActions: false),
                    _ReqList(reservations: all, emptyMsg: 'No requests yet', showActions: false),
                  ],
                );
              },
            ),
    );
  }
}

class _ReqList extends StatelessWidget {
  final List<Reservation> reservations;
  final String emptyMsg;
  final bool showActions;
  const _ReqList({required this.reservations, required this.emptyMsg, required this.showActions});

  @override
  Widget build(BuildContext context) {
    if (reservations.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.inbox_rounded, size: 60, color: AppColors.textMuted),
          const SizedBox(height: 16),
          Text(emptyMsg, style: AppTextStyles.body(color: AppColors.textSecondary)),
        ]),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: reservations.length,
      itemBuilder: (ctx, i) => _RequestCard(
          reservation: reservations[i], showActions: showActions),
    );
  }
}

class _RequestCard extends StatelessWidget {
  final Reservation reservation;
  final bool showActions;
  const _RequestCard({required this.reservation, required this.showActions});

  Future<void> _updateStatus(BuildContext context, ReservationStatus status) async {
    await FirebaseFirestore.instance
        .collection('reservations')
        .doc(reservation.reservationId)
        .update({
      'status': status.firestoreValue,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Status updated to ${status.label}'),
        backgroundColor: AppColors.success,
      ));
    }
  }

  Future<void> _scheduleVisit(BuildContext context) async {
    final dateTime = await _pickDateTime(context);
    if (dateTime == null) return;
    await FirebaseFirestore.instance
        .collection('reservations')
        .doc(reservation.reservationId)
        .update({
      'scheduledAt': Timestamp.fromDate(dateTime),
      'status': 'pending',
      'updatedAt': FieldValue.serverTimestamp(),
    });
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Visit scheduled'),
        backgroundColor: AppColors.success,
      ));
    }
  }

  Future<DateTime?> _pickDateTime(BuildContext context) async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(hours: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (date == null) return null;
    if (!context.mounted) return null;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (time == null) return null;
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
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
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8)],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(width: 44, height: 44,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.person_rounded, color: AppColors.primary, size: 24)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(reservation.shopName.isNotEmpty
                      ? 'Order from #${reservation.userId.substring(0, 6)}'
                      : 'Customer Order',
                  style: AppTextStyles.bodyMedium(
                      color: isDark ? Colors.white : AppColors.textPrimary)),
              if (reservation.createdAt != null)
                Text(_formatDate(reservation.createdAt!), style: AppTextStyles.caption()),
            ]),
          ),
          _StatusChip(status: reservation.status),
        ]),

        if (reservation.productDescription.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.bgLight,
              borderRadius: BorderRadius.circular(10)),
            child: Text(reservation.productDescription,
                style: AppTextStyles.body(color: AppColors.textSecondary))),
        ],

        const SizedBox(height: 10),
        Row(children: [
          if (reservation.amount > 0) ...[
            const Icon(Icons.currency_rupee_rounded, size: 16, color: AppColors.success),
            Text(reservation.amount.toStringAsFixed(0),
                style: AppTextStyles.bodyMedium(color: AppColors.success)),
            const SizedBox(width: 12),
          ],
          const Icon(Icons.payment_rounded, size: 16, color: AppColors.textMuted),
          const SizedBox(width: 4),
          Text(reservation.upiId.isNotEmpty ? 'UPI' : 'Cash',
              style: AppTextStyles.caption()),
        ]),

        if (showActions) ...[
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => _updateStatus(context, ReservationStatus.cancelled),
                style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error)),
                child: const Text('Cancel'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                onPressed: () => _scheduleVisit(context),
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38)),
                child: const Text('Schedule'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton(
                onPressed: () => _updateStatus(context, ReservationStatus.completed),
                style: ElevatedButton.styleFrom(minimumSize: const Size(0, 38)),
                child: const Text('Complete'),
              ),
            ),
          ]),
        ],
      ]),
    );
  }

  String _formatDate(DateTime dt) =>
      '${dt.day}/${dt.month}  ${dt.hour.toString().padLeft(2,'0')}:${dt.minute.toString().padLeft(2,'0')}';
}

class _StatusChip extends StatelessWidget {
  final ReservationStatus status;
  const _StatusChip({required this.status});

  Color get _color {
    switch (status) {
      case ReservationStatus.pending: return AppColors.warning;
      case ReservationStatus.paymentInitiated: return AppColors.accent;
      case ReservationStatus.paid: return AppColors.success;
      case ReservationStatus.completed: return AppColors.success;
      case ReservationStatus.cancelled: return AppColors.error;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _color.withValues(alpha: 0.3)),
      ),
      child: Text(status.label,
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: _color)),
    );
  }
}

class _RequestShimmer extends StatelessWidget {
  const _RequestShimmer();
  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.shimmerBase, highlightColor: AppColors.shimmerHigh,
      child: Container(height: 120, margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16))),
    );
  }
}
