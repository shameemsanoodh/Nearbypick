import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/models/models.dart';

class BroadcastsScreen extends StatefulWidget {
  const BroadcastsScreen({super.key});
  @override
  State<BroadcastsScreen> createState() => _BroadcastsScreenState();
}

class _BroadcastsScreenState extends State<BroadcastsScreen>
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

  Stream<List<Broadcast>> _broadcastStream(String? status) {
    Query<Map<String, dynamic>> query =
        FirebaseFirestore.instance.collection('broadcasts');
    if (status != null) {
      query = query.where('status', isEqualTo: status);
    }
    return query.snapshots().map((snap) =>
        snap.docs.map((d) => Broadcast.fromFirestore(d)).toList());
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text('Broadcast Monitor'),
        bottom: TabBar(
          controller: _tabCtrl,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: const [
            Tab(text: 'Active'),
            Tab(text: 'Expired'),
            Tab(text: 'All'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _BroadcastList(stream: _broadcastStream('active'), isDark: isDark),
          _BroadcastList(stream: _broadcastStream('expired'), isDark: isDark),
          _BroadcastList(stream: _broadcastStream(null), isDark: isDark),
        ],
      ),
    );
  }
}

class _BroadcastList extends StatelessWidget {
  final Stream<List<Broadcast>> stream;
  final bool isDark;

  const _BroadcastList({required this.stream, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Broadcast>>(
      stream: stream,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Center(child: Text('Error: ${snap.error}', style: AppTextStyles.body(color: AppColors.error)));
        }
        final broadcasts = snap.data ?? [];
        if (broadcasts.isEmpty) {
          return Center(child: Text('No broadcasts found', style: AppTextStyles.body(color: AppColors.textMuted)));
        }
        return ListView.builder(
          itemCount: broadcasts.length,
          padding: const EdgeInsets.all(AppSpacing.md),
          itemBuilder: (context, idx) => _BroadcastCard(broadcast: broadcasts[idx], isDark: isDark),
        );
      },
    );
  }
}

class _BroadcastCard extends StatelessWidget {
  final Broadcast broadcast;
  final bool isDark;

  const _BroadcastCard({required this.broadcast, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final isActive = broadcast.status == BroadcastStatus.active;
    final statusColor = isActive ? AppColors.success : AppColors.textMuted;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.06), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(isActive ? Icons.broadcast_on_personal : Icons.broadcast_on_personal_outlined, color: statusColor, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(broadcast.userQuery, style: AppTextStyles.bodyMedium(), maxLines: 2, overflow: TextOverflow.ellipsis),
                    Text('User: ${broadcast.userId.length > 12 ? broadcast.userId.substring(0, 12) + '...' : broadcast.userId}', style: AppTextStyles.caption()),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(broadcast.status.value, style: AppTextStyles.caption(color: statusColor)),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (broadcast.detectedCategory.isNotEmpty)
            Row(
              children: [
                const Icon(Icons.category_outlined, size: 13, color: AppColors.accent),
                const SizedBox(width: 4),
                Text('Category: ${broadcast.detectedCategory}', style: AppTextStyles.caption(color: AppColors.accent)),
              ],
            ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.people_outline, size: 13, color: AppColors.textMuted),
              const SizedBox(width: 4),
              Text('${broadcast.notifiedMerchants.length} notified, ${broadcast.acceptedMerchants.length} accepted, ${broadcast.rejectedMerchants.length} rejected', style: AppTextStyles.caption()),
              const Spacer(),
              const Icon(Icons.radar, size: 13, color: AppColors.textMuted),
              const SizedBox(width: 4),
              Text('${broadcast.radius}km', style: AppTextStyles.caption()),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.access_time, size: 13, color: AppColors.textMuted),
              const SizedBox(width: 4),
              Text(
                broadcast.createdAt != null
                    ? DateFormat('dd/MM/yy HH:mm').format(broadcast.createdAt!)
                    : 'Unknown time',
                style: AppTextStyles.caption(),
              ),
              const Spacer(),
              Text(
                'Expires: ${broadcast.expiresAt != null ? DateFormat('dd/MM HH:mm').format(broadcast.expiresAt!) : 'N/A'}',
                style: AppTextStyles.caption(color: AppColors.textMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
