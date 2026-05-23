import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/providers/providers.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});
  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  bool _isLoading = true;
  int _totalReservations = 0;
  int _completedReservations = 0;
  int _cancelledReservations = 0;
  double _totalRevenue = 0;
  int _totalBroadcasts = 0;
  int _totalOffers = 0;
  List<Map<String, dynamic>> _weeklyData = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadAnalytics());
  }

  Future<void> _loadAnalytics() async {
    final merchant = context.read<MerchantProvider>().merchant;
    if (merchant == null) {
      setState(() => _isLoading = false);
      return;
    }
    try {
      final reservSnap = await FirebaseFirestore.instance
          .collection('reservations')
          .where('merchantId', isEqualTo: merchant.merchantId)
          .get();

      int completed = 0;
      int cancelled = 0;
      double revenue = 0;
      for (final doc in reservSnap.docs) {
        final data = doc.data();
        final status = data['status'] as String? ?? '';
        final amount = (data['amount'] as num?)?.toDouble() ?? 0;
        if (status == 'completed') {
          completed++;
          revenue += amount;
        } else if (status == 'cancelled') {
          cancelled++;
        }
      }

      final offersSnap = await FirebaseFirestore.instance
          .collection('merchant_offers')
          .where('merchantId', isEqualTo: merchant.merchantId)
          .get();

      final bcastSnap = await FirebaseFirestore.instance
          .collection('broadcast_responses')
          .where('merchantId', isEqualTo: merchant.merchantId)
          .get();

      final now = DateTime.now();
      final weekData = List.generate(7, (i) {
        final day = now.subtract(Duration(days: 6 - i));
        return {
          'day': DateFormat('EEE').format(day),
          'date': day,
          'reservations': 0,
          'revenue': 0.0,
        };
      });

      for (final doc in reservSnap.docs) {
        final data = doc.data();
        final ts = data['createdAt'];
        DateTime? createdAt;
        if (ts is Timestamp) createdAt = ts.toDate();
        if (createdAt == null) continue;
        for (final dayData in weekData) {
          final dayDate = dayData['date'] as DateTime;
          if (createdAt.year == dayDate.year &&
              createdAt.month == dayDate.month &&
              createdAt.day == dayDate.day) {
            dayData['reservations'] = (dayData['reservations'] as int) + 1;
            if (data['status'] == 'completed') {
              dayData['revenue'] = (dayData['revenue'] as double) +
                  ((data['amount'] as num?)?.toDouble() ?? 0);
            }
          }
        }
      }

      setState(() {
        _totalReservations = reservSnap.docs.length;
        _completedReservations = completed;
        _cancelledReservations = cancelled;
        _totalRevenue = revenue;
        _totalOffers = offersSnap.docs.length;
        _totalBroadcasts = bcastSnap.docs.length;
        _weeklyData = weekData;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text('Analytics'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() => _isLoading = true);
              _loadAnalytics();
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: AppSpacing.sm,
                    mainAxisSpacing: AppSpacing.sm,
                    childAspectRatio: 1.5,
                    children: [
                      _StatCard(label: 'Total Bookings', value: '$_totalReservations', icon: Icons.book_online, color: AppColors.primary, isDark: isDark),
                      _StatCard(label: 'Completed', value: '$_completedReservations', icon: Icons.check_circle_outline, color: AppColors.success, isDark: isDark),
                      _StatCard(label: 'Revenue (₹)', value: NumberFormat('#,##0').format(_totalRevenue), icon: Icons.currency_rupee, color: AppColors.accent, isDark: isDark),
                      _StatCard(label: 'Offers Sent', value: '$_totalOffers', icon: Icons.local_offer_outlined, color: AppColors.warning, isDark: isDark),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  if (_weeklyData.isNotEmpty) ...[
                    Text('Weekly Reservations', style: AppTextStyles.h3()),
                    const SizedBox(height: AppSpacing.md),
                    Container(
                      height: 200,
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.06), blurRadius: 8, offset: const Offset(0, 2))],
                      ),
                      child: BarChart(
                        BarChartData(
                          alignment: BarChartAlignment.spaceAround,
                          maxY: (_weeklyData.map((d) => (d['reservations'] as int).toDouble()).reduce((a, b) => a > b ? a : b) + 2).clamp(5, double.infinity),
                          barGroups: _weeklyData.asMap().entries.map((entry) {
                            return BarChartGroupData(
                              x: entry.key,
                              barRods: [
                                BarChartRodData(
                                  toY: (entry.value['reservations'] as int).toDouble(),
                                  color: AppColors.primary,
                                  width: 18,
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                                ),
                              ],
                            );
                          }).toList(),
                          titlesData: FlTitlesData(
                            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (value, meta) {
                                  final idx = value.toInt();
                                  if (idx < 0 || idx >= _weeklyData.length) return const SizedBox();
                                  return Text(_weeklyData[idx]['day'] as String, style: AppTextStyles.caption(color: isDark ? Colors.white60 : AppColors.textMuted));
                                },
                              ),
                            ),
                          ),
                          gridData: FlGridData(
                            show: true,
                            horizontalInterval: 1,
                            getDrawingHorizontalLine: (value) => FlLine(color: isDark ? Colors.white10 : Colors.grey.shade100, strokeWidth: 1),
                            drawVerticalLine: false,
                          ),
                          borderData: FlBorderData(show: false),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],

                  Text('Booking Status', style: AppTextStyles.h3()),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.06), blurRadius: 8, offset: const Offset(0, 2))],
                    ),
                    child: Column(
                      children: [
                        _StatusRow(label: 'Completed', count: _completedReservations, total: _totalReservations, color: AppColors.success, isDark: isDark),
                        const SizedBox(height: AppSpacing.sm),
                        _StatusRow(label: 'Cancelled', count: _cancelledReservations, total: _totalReservations, color: AppColors.error, isDark: isDark),
                        const SizedBox(height: AppSpacing.sm),
                        _StatusRow(label: 'Pending / Others', count: _totalReservations - _completedReservations - _cancelledReservations, total: _totalReservations, color: AppColors.warning, isDark: isDark),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.primary, AppColors.primaryDark],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.broadcast_on_personal, color: Colors.white, size: 40),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Broadcast Responses', style: AppTextStyles.h3(color: Colors.white)),
                              const SizedBox(height: 4),
                              Text('You responded to $_totalBroadcasts customer broadcasts', style: AppTextStyles.body(color: Colors.white70)),
                            ],
                          ),
                        ),
                        Text('$_totalBroadcasts', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white)),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                ],
              ),
            ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final bool isDark;

  const _StatCard({required this.label, required this.value, required this.icon, required this.color, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.06), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const Spacer(),
          Text(value, style: AppTextStyles.h2(color: color)),
          Text(label, style: AppTextStyles.caption(color: isDark ? Colors.white60 : AppColors.textMuted)),
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  final String label;
  final int count;
  final int total;
  final Color color;
  final bool isDark;

  const _StatusRow({required this.label, required this.count, required this.total, required this.color, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final pct = total > 0 ? count / total : 0.0;
    return Row(
      children: [
        SizedBox(
          width: 110,
          child: Text(label, style: AppTextStyles.body(color: isDark ? Colors.white70 : AppColors.textSecondary)),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: pct,
              backgroundColor: isDark ? Colors.white10 : Colors.grey.shade100,
              valueColor: AlwaysStoppedAnimation(color),
              minHeight: 8,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text('$count', style: AppTextStyles.bodyMedium(color: color)),
      ],
    );
  }
}
