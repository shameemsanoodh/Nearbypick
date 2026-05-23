import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_theme.dart';

class AdminAnalyticsScreen extends StatefulWidget {
  const AdminAnalyticsScreen({super.key});
  @override
  State<AdminAnalyticsScreen> createState() => _AdminAnalyticsScreenState();
}

class _AdminAnalyticsScreenState extends State<AdminAnalyticsScreen> {
  bool _isLoading = true;
  Map<String, int> _usersByCity = {};
  Map<String, int> _merchantsByCategory = {};
  int _totalReservations = 0;
  int _completedReservations = 0;
  double _totalRevenue = 0;
  List<Map<String, dynamic>> _weeklyBroadcasts = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadAnalytics());
  }

  Future<void> _loadAnalytics() async {
    setState(() => _isLoading = true);
    try {
      final db = FirebaseFirestore.instance;
      final results = await Future.wait([
        db.collection('users').get(),
        db.collection('merchants').get(),
        db.collection('reservations').get(),
        db.collection('broadcasts').get(),
      ]);

      // Users by city
      final cityCount = <String, int>{};
      for (final doc in results[0].docs) {
        final city = (doc.data()['city'] as String?) ?? 'Unknown';
        if (city.isNotEmpty) cityCount[city] = (cityCount[city] ?? 0) + 1;
      }
      final sortedCities = cityCount.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final topCities = Map.fromEntries(sortedCities.take(5));

      // Merchants by category
      final catCount = <String, int>{};
      for (final doc in results[1].docs) {
        final cats = (doc.data()['categories'] as List?)?.cast<String>() ?? [];
        for (final cat in cats) catCount[cat] = (catCount[cat] ?? 0) + 1;
      }
      final sortedCats = catCount.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final topCats = Map.fromEntries(sortedCats.take(5));

      // Reservations stats
      int completed = 0;
      double revenue = 0;
      for (final doc in results[2].docs) {
        final data = doc.data();
        if (data['status'] == 'completed') {
          completed++;
          revenue += (data['amount'] as num?)?.toDouble() ?? 0;
        }
      }

      // Weekly broadcasts
      final now = DateTime.now();
      final weekData = List.generate(7, (i) {
        final day = now.subtract(Duration(days: 6 - i));
        return {'day': DateFormat('EEE').format(day), 'date': day, 'count': 0};
      });
      for (final doc in results[3].docs) {
        final ts = doc.data()['createdAt'];
        DateTime? createdAt;
        if (ts is Timestamp) createdAt = ts.toDate();
        if (createdAt == null) continue;
        for (final d in weekData) {
          final date = d['date'] as DateTime;
          if (createdAt.year == date.year && createdAt.month == date.month && createdAt.day == date.day) {
            d['count'] = (d['count'] as int) + 1;
          }
        }
      }

      setState(() {
        _usersByCity = topCities;
        _merchantsByCategory = topCats;
        _totalReservations = results[2].size;
        _completedReservations = completed;
        _totalRevenue = revenue;
        _weeklyBroadcasts = weekData;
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
        title: const Text('Platform Analytics'),
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _loadAnalytics)],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Revenue summary
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: Alignment.topLeft, end: Alignment.bottomRight),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Total Revenue', style: AppTextStyles.body(color: Colors.white70)),
                        Text('₹${NumberFormat('#,##,##0').format(_totalRevenue)}', style: AppTextStyles.h1(color: Colors.white)),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            _MiniStat(label: 'Total Bookings', value: '$_totalReservations'),
                            const SizedBox(width: 24),
                            _MiniStat(label: 'Completed', value: '$_completedReservations'),
                            const SizedBox(width: 24),
                            _MiniStat(
                              label: 'Completion Rate',
                              value: _totalReservations > 0
                                  ? '${((_completedReservations / _totalReservations) * 100).toStringAsFixed(1)}%'
                                  : '0%',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // Weekly broadcasts chart
                  if (_weeklyBroadcasts.isNotEmpty) ...[
                    Text('Weekly Broadcasts', style: AppTextStyles.h3()),
                    const SizedBox(height: AppSpacing.sm),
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
                          maxY: (_weeklyBroadcasts.map((d) => (d['count'] as int).toDouble()).reduce((a, b) => a > b ? a : b) + 2).clamp(5, double.infinity),
                          barGroups: _weeklyBroadcasts.asMap().entries.map((e) => BarChartGroupData(
                            x: e.key,
                            barRods: [BarChartRodData(toY: (e.value['count'] as int).toDouble(), color: AppColors.accent, width: 18, borderRadius: const BorderRadius.vertical(top: Radius.circular(4)))],
                          )).toList(),
                          titlesData: FlTitlesData(
                            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (value, meta) {
                                  final idx = value.toInt();
                                  if (idx < 0 || idx >= _weeklyBroadcasts.length) return const SizedBox();
                                  return Text(_weeklyBroadcasts[idx]['day'] as String, style: AppTextStyles.caption(color: isDark ? Colors.white60 : AppColors.textMuted));
                                },
                              ),
                            ),
                          ),
                          gridData: FlGridData(show: true, horizontalInterval: 1, getDrawingHorizontalLine: (v) => FlLine(color: isDark ? Colors.white10 : Colors.grey.shade100, strokeWidth: 1), drawVerticalLine: false),
                          borderData: FlBorderData(show: false),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],

                  // Top cities
                  if (_usersByCity.isNotEmpty) ...[
                    Text('Users by City', style: AppTextStyles.h3()),
                    const SizedBox(height: AppSpacing.sm),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.06), blurRadius: 8, offset: const Offset(0, 2))],
                      ),
                      child: Column(
                        children: _usersByCity.entries.map((e) {
                          final maxVal = _usersByCity.values.reduce((a, b) => a > b ? a : b);
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                SizedBox(width: 90, child: Text(e.key, style: AppTextStyles.body(), overflow: TextOverflow.ellipsis)),
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(value: e.value / maxVal, backgroundColor: isDark ? Colors.white10 : Colors.grey.shade100, valueColor: const AlwaysStoppedAnimation(AppColors.primary), minHeight: 8),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text('${e.value}', style: AppTextStyles.bodyMedium(color: AppColors.primary)),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],

                  // Top categories
                  if (_merchantsByCategory.isNotEmpty) ...[
                    Text('Top Merchant Categories', style: AppTextStyles.h3()),
                    const SizedBox(height: AppSpacing.sm),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.06), blurRadius: 8, offset: const Offset(0, 2))],
                      ),
                      child: Column(
                        children: _merchantsByCategory.entries.map((e) {
                          final maxVal = _merchantsByCategory.values.reduce((a, b) => a > b ? a : b);
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                SizedBox(width: 90, child: Text(e.key, style: AppTextStyles.body(), overflow: TextOverflow.ellipsis)),
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(value: e.value / maxVal, backgroundColor: isDark ? Colors.white10 : Colors.grey.shade100, valueColor: const AlwaysStoppedAnimation(AppColors.accent), minHeight: 8),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text('${e.value}', style: AppTextStyles.bodyMedium(color: AppColors.accent)),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                ],
              ),
            ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  const _MiniStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.white70)),
      ],
    );
  }
}
