import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/models/models.dart';

class BroadcastScreen extends StatefulWidget {
  final String broadcastId;
  const BroadcastScreen({super.key, required this.broadcastId});

  @override
  State<BroadcastScreen> createState() => _BroadcastScreenState();
}

class _BroadcastScreenState extends State<BroadcastScreen>
    with SingleTickerProviderStateMixin {
  Broadcast? _broadcast;
  List<BroadcastResponse> _responses = [];
  late StreamSubscription _broadcastSub;
  late StreamSubscription _responsesSub;
  late AnimationController _pulseCtrl;
  int _countdown = 150;
  Timer? _timer;
  bool _expired = false;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);

    _broadcastSub = FirebaseFirestore.instance
        .collection('broadcasts')
        .doc(widget.broadcastId)
        .snapshots()
        .listen((doc) {
      if (doc.exists) {
        setState(() {
          _broadcast = Broadcast.fromFirestore(doc);
          if (_broadcast!.status != BroadcastStatus.active) {
            _expired = true;
            _timer?.cancel();
            _pulseCtrl.stop();
          }
        });
      }
    });

    _responsesSub = FirebaseFirestore.instance
        .collection('broadcastResponses')
        .where('broadcastId', isEqualTo: widget.broadcastId)
        .snapshots()
        .listen((snap) {
      setState(() {
        _responses = snap.docs
            .map((d) => BroadcastResponse.fromFirestore(d))
            .toList();
        _responses.sort(
            (a, b) => (a.respondedAt ?? DateTime(0)).compareTo(b.respondedAt ?? DateTime(0)));
      });
    });

    _startCountdown();
  }

  void _startCountdown() {
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      setState(() {
        if (_countdown > 0) {
          _countdown--;
        } else {
          _expired = true;
          t.cancel();
          _pulseCtrl.stop();
        }
      });
    });
  }

  @override
  void dispose() {
    _broadcastSub.cancel();
    _responsesSub.cancel();
    _pulseCtrl.dispose();
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Broadcast'),
        leading: BackButton(onPressed: () {
          if (context.canPop()) context.pop();
          else context.go('/search');
        }),
      ),
      body: Column(
        children: [
          // ─── Status Banner ──────────────────────────────────────────────────
          _StatusBanner(
            expired: _expired,
            countdown: _countdown,
            broadcast: _broadcast,
            pulseCtrl: _pulseCtrl,
          ),

          // ─── Detected Info ──────────────────────────────────────────────────
          if (_broadcast?.detectedCategory.isNotEmpty == true)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: AppColors.accent.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.smart_toy_rounded,
                        color: AppColors.accent, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('AI Detected',
                              style: AppTextStyles.label(
                                  color: AppColors.accent)),
                          Text(
                            '${_broadcast!.detectedCategory} · ${_broadcast!.detectedProducts.take(3).join(', ')}',
                            style: AppTextStyles.body(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // ─── Responses ──────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Text('Merchant Responses',
                    style: AppTextStyles.h3(
                        color: isDark
                            ? Colors.white
                            : AppColors.textPrimary)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${_responses.length}',
                    style: AppTextStyles.label(color: AppColors.primary),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: _responses.isEmpty
                ? _WaitingAnimation(expired: _expired)
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _responses.length,
                    itemBuilder: (ctx, i) => _ResponseCard(
                      response: _responses[i],
                      onAccept: () => context.push('/reserve', extra: {
                        'merchantId': _responses[i].merchantId,
                        'broadcastId': widget.broadcastId,
                        'proposedPrice': _responses[i].proposedPrice,
                        'merchantMessage': _responses[i].merchantMessage,
                      }),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

// ─── Status Banner ────────────────────────────────────────────────────────────
class _StatusBanner extends StatelessWidget {
  final bool expired;
  final int countdown;
  final Broadcast? broadcast;
  final AnimationController pulseCtrl;

  const _StatusBanner({
    required this.expired,
    required this.countdown,
    required this.broadcast,
    required this.pulseCtrl,
  });

  @override
  Widget build(BuildContext context) {
    if (expired) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        color: AppColors.error.withValues(alpha: 0.1),
        child: Column(
          children: [
            const Icon(Icons.timer_off_rounded,
                color: AppColors.error, size: 36),
            const SizedBox(height: 8),
            Text('Broadcast Expired',
                style: AppTextStyles.h3(color: AppColors.error)),
            Text(
              'No more responses. Review offers received.',
              style: AppTextStyles.caption(),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.accent],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          AnimatedBuilder(
            animation: pulseCtrl,
            builder: (_, __) => Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white
                    .withValues(alpha: 0.2 + pulseCtrl.value * 0.2),
              ),
              child: const Icon(Icons.campaign_rounded,
                  color: Colors.white, size: 28),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '"${broadcast?.userQuery ?? ''}"',
                  style: AppTextStyles.bodyMedium(color: Colors.white),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  'Broadcasting to nearby shops...',
                  style: AppTextStyles.caption(
                      color: Colors.white.withValues(alpha: 0.8)),
                ),
              ],
            ),
          ),
          // Countdown ring
          SizedBox(
            width: 56,
            height: 56,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: countdown / 150,
                  backgroundColor:
                      Colors.white.withValues(alpha: 0.3),
                  valueColor: const AlwaysStoppedAnimation(Colors.white),
                  strokeWidth: 4,
                ),
                Text(
                  '$countdown',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Waiting Animation ────────────────────────────────────────────────────────
class _WaitingAnimation extends StatelessWidget {
  final bool expired;
  const _WaitingAnimation({required this.expired});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!expired)
            const SizedBox(
              width: 60,
              height: 60,
              child: CircularProgressIndicator(
                  strokeWidth: 3, color: AppColors.primary),
            )
          else
            const Icon(Icons.inbox_rounded,
                size: 60, color: AppColors.textMuted),
          const SizedBox(height: 16),
          Text(
            expired ? 'No responses received' : 'Waiting for merchants...',
            style: AppTextStyles.body(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

// ─── Response Card ────────────────────────────────────────────────────────────
class _ResponseCard extends StatelessWidget {
  final BroadcastResponse response;
  final VoidCallback onAccept;

  const _ResponseCard({required this.response, required this.onAccept});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.success.withValues(alpha: 0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.store_rounded,
                    color: AppColors.success, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      response.merchantName ?? 'Merchant',
                      style: AppTextStyles.bodyMedium(
                        color: isDark
                            ? Colors.white
                            : AppColors.textPrimary,
                      ),
                    ),
                    if (response.proposedPrice != null)
                      Text(
                        '₹${response.proposedPrice!.toStringAsFixed(0)}',
                        style: AppTextStyles.label(
                            color: AppColors.success),
                      ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.check_circle_rounded,
                        color: AppColors.success, size: 14),
                    const SizedBox(width: 4),
                    Text('Available',
                        style: AppTextStyles.caption(
                            color: AppColors.success)),
                  ],
                ),
              ),
            ],
          ),
          if (response.merchantMessage.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.bgLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                response.merchantMessage,
                style: AppTextStyles.body(color: AppColors.textSecondary),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () =>
                      context.push('/shop/${response.merchantId}'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                  ),
                  child: const Text('View Shop'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: onAccept,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                  ),
                  child: const Text('Reserve'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
