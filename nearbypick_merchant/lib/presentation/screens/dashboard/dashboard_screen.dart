import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/models/models.dart';
import '../../../core/providers/providers.dart';
import '../../../core/services/firebase_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  void _init() {
    final auth = context.read<AuthProvider>();
    final uid = auth.firebaseUser?.uid;
    if (uid == null) return;
    context.read<NotificationsProvider>().startListening(uid);
  }

  @override
  Widget build(BuildContext context) {
    final merchantProv = context.watch<MerchantProvider>();
    final notifProv = context.watch<NotificationsProvider>();
    final merchant = merchantProv.merchant;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: merchant == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () async =>
                  merchantProv.loadMerchant(merchant.merchantId),
              child: CustomScrollView(
                slivers: [
                  // ─── App Bar ──────────────────────────────────────────
                  SliverAppBar(
                    floating: true, snap: true,
                    title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('NearbyPick',
                          style: AppTextStyles.h3(
                              color: isDark ? Colors.white : AppColors.primary)),
                      Text('Merchant Dashboard',
                          style: AppTextStyles.caption()),
                    ]),
                    actions: [
                      Stack(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.notifications_rounded),
                            onPressed: () {},
                          ),
                          if (notifProv.unreadCount > 0)
                            Positioned(right: 8, top: 8,
                              child: Container(width: 14, height: 14,
                                decoration: const BoxDecoration(
                                    color: AppColors.error, shape: BoxShape.circle),
                                child: Center(child: Text('${notifProv.unreadCount}',
                                    style: const TextStyle(color: Colors.white, fontSize: 8))))),
                        ],
                      ),
                    ],
                  ),

                  // ─── Status Card ──────────────────────────────────────
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: _StatusCard(merchant: merchant, merchantProv: merchantProv),
                    ),
                  ),

                  // ─── Stats Row ─────────────────────────────────────────
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: _TodayStats(merchantId: merchant.merchantId),
                    ),
                  ),

                  // ─── Active Broadcasts ────────────────────────────────
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                      child: Text('Active Broadcasts',
                          style: AppTextStyles.h3(
                              color: isDark ? Colors.white : AppColors.textPrimary)),
                    ),
                  ),

                  StreamBuilder<List<Broadcast>>(
                    stream: FirestoreService()
                        .merchantBroadcastsStream(merchant.merchantId),
                    builder: (ctx, snap) {
                      if (snap.connectionState == ConnectionState.waiting) {
                        return const SliverToBoxAdapter(
                            child: Center(child: CircularProgressIndicator()));
                      }
                      final broadcasts = snap.data ?? [];
                      if (broadcasts.isEmpty) {
                        return SliverToBoxAdapter(
                          child: _EmptyBroadcasts(),
                        );
                      }
                      return SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (ctx, i) => Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                            child: _BroadcastCard(
                              broadcast: broadcasts[i],
                              merchantId: merchant.merchantId,
                            ),
                          ),
                          childCount: broadcasts.length,
                        ),
                      );
                    },
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 24)),
                ],
              ),
            ),
    );
  }
}

// ─── Status Card (Open/Closed Toggle) ────────────────────────────────────────
class _StatusCard extends StatelessWidget {
  final Merchant merchant;
  final MerchantProvider merchantProv;
  const _StatusCard({required this.merchant, required this.merchantProv});

  @override
  Widget build(BuildContext context) {
    final isOpen = merchant.isOpen;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isOpen
              ? [AppColors.success, const Color(0xFF16A34A)]
              : [AppColors.closedBadge, const Color(0xFF475569)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(isOpen ? 'Your Shop is OPEN' : 'Your Shop is CLOSED',
                style: AppTextStyles.h2(color: Colors.white)),
            const SizedBox(height: 4),
            Text(
              isOpen
                  ? 'Receiving customer broadcasts'
                  : 'Tap to open and start receiving orders',
              style: AppTextStyles.body(
                  color: Colors.white.withValues(alpha: 0.85)),
            ),
            const SizedBox(height: 12),
            Text(
              '${merchant.openingTime} – ${merchant.closingTime}',
              style: AppTextStyles.caption(
                  color: Colors.white.withValues(alpha: 0.7)),
            ),
          ]).let((w) => Expanded(child: w)),
          Switch.adaptive(
            value: isOpen,
            onChanged: (_) => merchantProv.toggleShopStatus(),
            activeColor: Colors.white,
            activeTrackColor: Colors.white.withValues(alpha: 0.4),
            inactiveThumbColor: Colors.white70,
            inactiveTrackColor: Colors.white24,
          ),
        ],
      ),
    );
  }
}

extension _LetExtension<T> on T {
  R let<R>(R Function(T) block) => block(this);
}

// ─── Today Stats ─────────────────────────────────────────────────────────────
class _TodayStats extends StatelessWidget {
  final String merchantId;
  const _TodayStats({required this.merchantId});

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('reservations')
          .where('merchantId', isEqualTo: merchantId)
          .snapshots(),
      builder: (ctx, snap) {
        int total = 0, pending = 0, completed = 0;
        double revenue = 0;

        if (snap.hasData) {
          for (final doc in snap.data!.docs) {
            final data = doc.data() as Map<String, dynamic>;
            final createdAt = data['createdAt'];
            DateTime? dt;
            if (createdAt is Timestamp) dt = createdAt.toDate();
            if (dt != null && dt.isAfter(startOfDay)) {
              total++;
              final status = data['status'] as String? ?? '';
              if (status == 'pending') pending++;
              if (status == 'completed' || status == 'paid') {
                completed++;
                revenue += (data['amount'] as num?)?.toDouble() ?? 0;
              }
            }
          }
        }

        return Row(children: [
          Expanded(child: _StatCard(value: '$total', label: "Today's Orders",
              icon: Icons.receipt_long_rounded, color: AppColors.primary)),
          const SizedBox(width: 10),
          Expanded(child: _StatCard(value: '$pending', label: 'Pending',
              icon: Icons.pending_actions_rounded, color: AppColors.warning)),
          const SizedBox(width: 10),
          Expanded(child: _StatCard(value: '₹${revenue.toInt()}', label: 'Revenue',
              icon: Icons.currency_rupee_rounded, color: AppColors.success)),
        ]);
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  final String value, label;
  final IconData icon;
  final Color color;
  const _StatCard({required this.value, required this.label,
      required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8)],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 8),
        Text(value, style: AppTextStyles.h2(
            color: isDark ? Colors.white : AppColors.textPrimary)),
        Text(label, style: AppTextStyles.caption()),
      ]),
    );
  }
}

// ─── Empty Broadcasts ─────────────────────────────────────────────────────────
class _EmptyBroadcasts extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.campaign_outlined, size: 60, color: AppColors.textMuted),
          const SizedBox(height: 16),
          Text('No active broadcasts', style: AppTextStyles.body(color: AppColors.textSecondary)),
          const SizedBox(height: 8),
          Text('Customer broadcasts matching your categories\nwill appear here in real-time.',
              style: AppTextStyles.caption(), textAlign: TextAlign.center),
        ]),
      ),
    );
  }
}

// ─── Broadcast Card ───────────────────────────────────────────────────────────
class _BroadcastCard extends StatelessWidget {
  final Broadcast broadcast;
  final String merchantId;
  const _BroadcastCard({required this.broadcast, required this.merchantId});

  int get _remainingSeconds {
    if (broadcast.expiresAt == null) return 0;
    final r = broadcast.expiresAt!.difference(DateTime.now()).inSeconds;
    return r < 0 ? 0 : r;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final remaining = _remainingSeconds;
    final expired = remaining <= 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: expired
              ? Colors.grey.withValues(alpha: 0.2)
              : AppColors.primary.withValues(alpha: 0.25),
          width: 1.5,
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.person_rounded, color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text('"${broadcast.userQuery}"',
                style: AppTextStyles.bodyMedium(
                    color: isDark ? Colors.white : AppColors.textPrimary),
                maxLines: 2),
          ),
          if (!expired)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8)),
              child: Text('${remaining}s',
                  style: AppTextStyles.caption(color: AppColors.warning)),
            ),
        ]),
        if (broadcast.detectedCategory.isNotEmpty) ...[
          const SizedBox(height: 8),
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(broadcast.detectedCategory,
                  style: AppTextStyles.caption(color: AppColors.accent)),
            ),
          ]),
        ],
        if (!expired) ...[
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => _respondBroadcast(context, false),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error),
                ),
                child: const Text('Decline'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton(
                onPressed: () => _respondBroadcast(context, true),
                style: ElevatedButton.styleFrom(minimumSize: const Size(0, 40)),
                child: const Text('Respond'),
              ),
            ),
          ]),
        ],
      ]),
    );
  }

  Future<void> _respondBroadcast(BuildContext context, bool accept) async {
    if (!accept) {
      // Reject: just log
      await FirebaseFirestore.instance.collection('broadcastResponses').add({
        'broadcastId': broadcast.broadcastId,
        'merchantId': merchantId,
        'merchantName': 'My Shop',
        'userId': broadcast.userId,
        'status': 'rejected',
        'respondedAt': FieldValue.serverTimestamp(),
      });
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Broadcast declined')));
      }
      return;
    }

    // Show price input dialog
    final priceCtrl = TextEditingController();
    final msgCtrl = TextEditingController();

    if (!context.mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Respond to Broadcast'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: priceCtrl, keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Your Price (₹)', prefixText: '₹ ')),
          const SizedBox(height: 12),
          TextField(controller: msgCtrl, maxLines: 2,
              decoration: const InputDecoration(
                  labelText: 'Message', hintText: 'I have this available...')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final merchant = context.read<MerchantProvider>().merchant;
              await FirebaseFirestore.instance
                  .collection('broadcastResponses').add({
                'broadcastId': broadcast.broadcastId,
                'merchantId': merchantId,
                'merchantName': merchant?.shopName ?? 'My Shop',
                'merchantMessage': msgCtrl.text.trim(),
                'userId': broadcast.userId,
                'status': 'accepted',
                'proposedPrice': double.tryParse(priceCtrl.text),
                'respondedAt': FieldValue.serverTimestamp(),
              });
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Response sent!'),
                      backgroundColor: AppColors.success));
              }
            },
            child: const Text('Send Response'),
          ),
        ],
      ),
    );
  }
}
