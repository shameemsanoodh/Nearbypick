import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/models/models.dart';
import '../../../core/providers/providers.dart';
import '../../../core/constants/app_categories.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  String? _selectedCategory;
  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _startBroadcast() async {
    final query = _controller.text.trim();
    if (query.isEmpty) {
      setState(() => _error = 'Please describe what you need');
      return;
    }
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Get location
      bool svcEnabled = await Geolocator.isLocationServiceEnabled();
      if (!svcEnabled) throw 'Location services are disabled';

      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
        if (perm == LocationPermission.denied) throw 'Location permission denied';
      }
      if (perm == LocationPermission.deniedForever) {
        throw 'Location permission permanently denied. Enable in Settings.';
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium),
      );

      final userProv = context.read<UserProvider>();
      final user = userProv.user;
      if (user == null) throw 'Please complete your profile first';

      final broadcast = Broadcast(
        broadcastId: '',
        userId: user.userId,
        userQuery: query,
        userLocation: GeoPoint(pos.latitude, pos.longitude),
        radius: user.searchRadius,
        status: BroadcastStatus.active,
        createdAt: DateTime.now(),
      );

      final ref = await FirebaseFirestore.instance
          .collection('broadcasts')
          .add(broadcast.toMap());

      if (!mounted) return;
      context.push('/broadcast/${ref.id}');
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Search & Broadcast'),
        leading: null,
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero text
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.accent],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.campaign_rounded,
                      color: Colors.white, size: 36),
                  const SizedBox(height: 12),
                  Text(
                    'Broadcast your need',
                    style: AppTextStyles.h2(color: Colors.white),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Tell us what you\'re looking for and nearby shops will respond instantly.',
                    style: AppTextStyles.body(
                        color: Colors.white.withValues(alpha: 0.85)),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
            Text('What are you looking for?',
                style: AppTextStyles.h3(
                    color: isDark ? Colors.white : AppColors.textPrimary)),
            const SizedBox(height: 12),

            // Query input
            TextField(
              controller: _controller,
              maxLines: 3,
              decoration: InputDecoration(
                hintText:
                    'e.g. "iPhone 15 Pro Max 256GB" or "Red roses bouquet"',
                errorText: _error,
                prefixIcon: const Icon(Icons.search_rounded,
                    color: AppColors.primary),
              ),
              onChanged: (_) => setState(() => _error = null),
            ),

            const SizedBox(height: 20),
            Text('Category (optional)',
                style: AppTextStyles.label()),
            const SizedBox(height: 12),

            // Category grid
            SizedBox(
              height: 200,
              child: GridView.builder(
                scrollDirection: Axis.horizontal,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 0.5,
                ),
                itemCount: AppCategories.all.length,
                itemBuilder: (ctx, i) {
                  final cat = AppCategories.all[i];
                  final isSelected = _selectedCategory == cat.name;
                  return GestureDetector(
                    onTap: () => setState(
                      () => _selectedCategory =
                          isSelected ? null : cat.name,
                    ),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? cat.color
                            : cat.color.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: cat.color.withValues(alpha: 0.3),
                          width: isSelected ? 0 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(cat.icon,
                              color: isSelected ? Colors.white : cat.color,
                              size: 18),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              cat.name,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: isSelected
                                    ? Colors.white
                                    : cat.color,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isSelected)
                            const Icon(Icons.check_circle_rounded,
                                color: Colors.white, size: 14),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 24),

            // Broadcast button
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _startBroadcast,
              icon: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.send_rounded),
              label: Text(_isLoading ? 'Broadcasting...' : 'Broadcast Now'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 56),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),

            const SizedBox(height: 16),
            _BroadcastInfoRow(
              icon: Icons.timer_rounded,
              text: 'Broadcast expires in 150 seconds',
            ),
            _BroadcastInfoRow(
              icon: Icons.location_on_rounded,
              text: 'Shops within your set radius will be notified',
            ),
            _BroadcastInfoRow(
              icon: Icons.smart_toy_rounded,
              text: 'AI detects category & matches best shops',
            ),
          ],
        ),
      ),
    );
  }
}

class _BroadcastInfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _BroadcastInfoRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: AppTextStyles.caption()),
          ),
        ],
      ),
    );
  }
}
