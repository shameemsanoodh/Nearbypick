import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/constants/app_categories.dart';
import '../../../core/models/models.dart';
import '../../../core/providers/providers.dart';
import '../../../core/utils/geo_utils.dart';

class MerchantOnboardingScreen extends StatefulWidget {
  final int initialStep;
  const MerchantOnboardingScreen({super.key, this.initialStep = 1});
  @override
  State<MerchantOnboardingScreen> createState() => _MerchantOnboardingScreenState();
}

class _MerchantOnboardingScreenState extends State<MerchantOnboardingScreen> {
  late int _step;
  final _pageCtrl = PageController();
  bool _isSaving = false;

  // Step 1 – Owner info
  final _ownerCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  // Step 2 – Shop basics
  final _shopCtrl  = TextEditingController();
  final _descCtrl  = TextEditingController();

  // Step 3 – Categories
  final Set<String> _categories = {};

  // Step 4 – Product tags
  final _tagCtrl = TextEditingController();
  final List<String> _tags = [];

  // Step 5 – Timing
  TimeOfDay _openTime  = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _closeTime = const TimeOfDay(hour: 21, minute: 0);
  final Set<String> _workDays = {'Mon','Tue','Wed','Thu','Fri','Sat'};

  // Step 6 – Location
  double? _lat, _lng;
  final _addressCtrl = TextEditingController();
  final _cityCtrl    = TextEditingController();

  // Step 7 – Payment
  final _upiCtrl     = TextEditingController();
  final _upiNameCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _step = widget.initialStep;
  }

  @override
  void dispose() {
    for (final c in [_ownerCtrl, _phoneCtrl, _shopCtrl, _descCtrl,
        _tagCtrl, _addressCtrl, _cityCtrl, _upiCtrl, _upiNameCtrl]) {
      c.dispose();
    }
    _pageCtrl.dispose();
    super.dispose();
  }

  void _next() {
    if (_step < 7) {
      setState(() => _step++);
      _pageCtrl.nextPage(
          duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    } else {
      _save();
    }
  }

  void _prev() {
    if (_step > 1) {
      setState(() => _step--);
      _pageCtrl.previousPage(
          duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
  }

  String _timeStr(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2,'0')}:${t.minute.toString().padLeft(2,'0')}';

  Future<void> _pickTime(bool isOpen) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isOpen ? _openTime : _closeTime,
    );
    if (picked != null) setState(() => isOpen ? _openTime = picked : _closeTime = picked);
  }

  Future<void> _getLocation() async {
    try {
      final perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) return;
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      setState(() { _lat = pos.latitude; _lng = pos.longitude; });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Location error: $e'), backgroundColor: AppColors.error),
      );
    }
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      final authUser = context.read<AuthProvider>().firebaseUser;
      if (authUser == null) throw 'Not authenticated';
      final uid = authUser.uid;

      final geohash = (_lat != null && _lng != null)
          ? GeoUtils.encode(_lat!, _lng!, precision: 6)
          : '';

      final merchant = Merchant(
        merchantId: '',
        userId: uid,
        shopName: _shopCtrl.text.trim(),
        ownerName: _ownerCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        categories: _categories.toList(),
        productTags: _tags,
        openingTime: _timeStr(_openTime),
        closingTime: _timeStr(_closeTime),
        workingDays: _workDays.toList(),
        location: (_lat != null && _lng != null)
            ? GeoPoint(_lat!, _lng!)
            : null,
        address: _addressCtrl.text.trim(),
        city: _cityCtrl.text.trim(),
        upiId: _upiCtrl.text.trim(),
        upiName: _upiNameCtrl.text.trim(),
        geohash: geohash,
        createdAt: DateTime.now(),
      );

      final merchantProv = context.read<MerchantProvider>();
      final merchantId = await merchantProv.createMerchant(merchant);

      // Link merchant to user profile
      await FirebaseFirestore.instance.collection('users').doc(uid).set(
        {'merchantId': merchantId, 'role': 'merchant'},
        SetOptions(merge: true),
      );

      if (mounted) context.go('/m-dashboard');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text('Step $_step of 7'),
        leading: _step > 1
            ? BackButton(onPressed: _prev)
            : null,
        automaticallyImplyLeading: _step > 1,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(6),
          child: LinearProgressIndicator(
            value: _step / 7,
            backgroundColor: AppColors.shimmerBase,
            valueColor: const AlwaysStoppedAnimation(AppColors.primary),
            minHeight: 6,
          ),
        ),
      ),
      body: PageView(
        controller: _pageCtrl,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          _Step1(ownerCtrl: _ownerCtrl, phoneCtrl: _phoneCtrl),
          _Step2(shopCtrl: _shopCtrl, descCtrl: _descCtrl),
          _Step3(selected: _categories, onToggle: (c) => setState(() =>
              _categories.contains(c) ? _categories.remove(c) : _categories.add(c))),
          _Step4(tags: _tags, tagCtrl: _tagCtrl, onAdd: () {
            final t = _tagCtrl.text.trim();
            if (t.isNotEmpty && !_tags.contains(t)) setState(() { _tags.add(t); _tagCtrl.clear(); });
          }, onRemove: (t) => setState(() => _tags.remove(t))),
          _Step5(openTime: _openTime, closeTime: _closeTime, workDays: _workDays,
            onOpenTap: () => _pickTime(true),
            onCloseTap: () => _pickTime(false),
            onDayToggle: (d) => setState(() =>
                _workDays.contains(d) ? _workDays.remove(d) : _workDays.add(d))),
          _Step6(lat: _lat, lng: _lng, addressCtrl: _addressCtrl, cityCtrl: _cityCtrl,
            onGetLocation: _getLocation),
          _Step7(upiCtrl: _upiCtrl, upiNameCtrl: _upiNameCtrl),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: ElevatedButton(
            onPressed: _isSaving ? null : _next,
            child: _isSaving
                ? const SizedBox(width: 22, height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Text(_step == 7 ? 'Complete Setup' : 'Continue'),
          ),
        ),
      ),
    );
  }
}

// ─── Step Widgets ─────────────────────────────────────────────────────────────
class _Step1 extends StatelessWidget {
  final TextEditingController ownerCtrl, phoneCtrl;
  const _Step1({required this.ownerCtrl, required this.phoneCtrl});
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _Header(icon: Icons.person_rounded, title: 'Owner Information',
            subtitle: 'Tell us about you'),
        const SizedBox(height: 28),
        _FieldLabel('Full Name'),
        const SizedBox(height: 8),
        TextField(controller: ownerCtrl, decoration: const InputDecoration(hintText: 'Your full name')),
        const SizedBox(height: 20),
        _FieldLabel('Business Phone'),
        const SizedBox(height: 8),
        TextField(controller: phoneCtrl, keyboardType: TextInputType.phone,
            decoration: const InputDecoration(prefixText: '+91  ', hintText: '9876543210')),
      ]),
    );
  }
}

class _Step2 extends StatelessWidget {
  final TextEditingController shopCtrl, descCtrl;
  const _Step2({required this.shopCtrl, required this.descCtrl});
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _Header(icon: Icons.store_rounded, title: 'Shop Details',
            subtitle: 'Let customers know about your shop'),
        const SizedBox(height: 28),
        _FieldLabel('Shop Name'),
        const SizedBox(height: 8),
        TextField(controller: shopCtrl, decoration: const InputDecoration(hintText: 'e.g. Sharma Electronics')),
        const SizedBox(height: 20),
        _FieldLabel('Description'),
        const SizedBox(height: 8),
        TextField(controller: descCtrl, maxLines: 4,
            decoration: const InputDecoration(hintText: 'Tell customers what you sell...')),
      ]),
    );
  }
}

class _Step3 extends StatelessWidget {
  final Set<String> selected;
  final ValueChanged<String> onToggle;
  const _Step3({required this.selected, required this.onToggle});
  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.all(24), child:
        _Header(icon: Icons.category_rounded, title: 'Shop Categories',
            subtitle: 'Select all that apply (min 1)')),
      Expanded(
        child: GridView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 0.9),
          itemCount: AppCategories.all.length,
          itemBuilder: (ctx, i) {
            final cat = AppCategories.all[i];
            final isSel = selected.contains(cat.name);
            return GestureDetector(
              onTap: () => onToggle(cat.name),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                decoration: BoxDecoration(
                  color: isSel ? cat.color : cat.color.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: cat.color.withValues(alpha: 0.4)),
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(cat.icon, color: isSel ? Colors.white : cat.color, size: 28),
                  const SizedBox(height: 6),
                  Text(cat.name, textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600,
                          color: isSel ? Colors.white : cat.color), maxLines: 2),
                ]),
              ),
            );
          },
        ),
      ),
    ]);
  }
}

class _Step4 extends StatelessWidget {
  final List<String> tags;
  final TextEditingController tagCtrl;
  final VoidCallback onAdd;
  final ValueChanged<String> onRemove;
  const _Step4({required this.tags, required this.tagCtrl, required this.onAdd, required this.onRemove});
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _Header(icon: Icons.label_rounded, title: 'Product Tags',
            subtitle: 'Add keywords for what you sell'),
        const SizedBox(height: 28),
        Row(children: [
          Expanded(child: TextField(controller: tagCtrl,
              decoration: const InputDecoration(hintText: 'e.g. iPhone, Samsung, Rice...'))),
          const SizedBox(width: 12),
          ElevatedButton(onPressed: onAdd,
              style: ElevatedButton.styleFrom(minimumSize: const Size(60, 52)),
              child: const Icon(Icons.add)),
        ]),
        const SizedBox(height: 16),
        if (tags.isEmpty)
          Padding(padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(child: Text('Add at least 3 product tags',
                  style: AppTextStyles.body(color: AppColors.textMuted))))
        else
          Wrap(spacing: 8, runSpacing: 8,
            children: tags.map((t) => Chip(
              label: Text(t),
              onDeleted: () => onRemove(t),
              backgroundColor: AppColors.primary.withValues(alpha: 0.08),
              deleteIconColor: AppColors.primary,
              labelStyle: AppTextStyles.caption(color: AppColors.primary),
            )).toList()),
      ]),
    );
  }
}

class _Step5 extends StatelessWidget {
  final TimeOfDay openTime, closeTime;
  final Set<String> workDays;
  final VoidCallback onOpenTap, onCloseTap;
  final ValueChanged<String> onDayToggle;
  const _Step5({required this.openTime, required this.closeTime, required this.workDays,
      required this.onOpenTap, required this.onCloseTap, required this.onDayToggle});

  @override
  Widget build(BuildContext context) {
    const days = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _Header(icon: Icons.schedule_rounded, title: 'Business Hours',
            subtitle: 'Set your working times and days'),
        const SizedBox(height: 28),
        Row(children: [
          Expanded(child: _TimeBox(label: 'Opens at',
              time: '${openTime.hour.toString().padLeft(2,'0')}:${openTime.minute.toString().padLeft(2,'0')}',
              onTap: onOpenTap)),
          const SizedBox(width: 16),
          Expanded(child: _TimeBox(label: 'Closes at',
              time: '${closeTime.hour.toString().padLeft(2,'0')}:${closeTime.minute.toString().padLeft(2,'0')}',
              onTap: onCloseTap)),
        ]),
        const SizedBox(height: 24),
        _FieldLabel('Working Days'),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8,
          children: days.map((d) {
            final isSel = workDays.contains(d);
            return GestureDetector(
              onTap: () => onDayToggle(d),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: isSel ? AppColors.primary : AppColors.bgLight,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: isSel ? AppColors.primary : AppColors.shimmerBase),
                ),
                child: Text(d, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13,
                    color: isSel ? Colors.white : AppColors.textSecondary)),
              ),
            );
          }).toList()),
      ]),
    );
  }
}

class _Step6 extends StatelessWidget {
  final double? lat, lng;
  final TextEditingController addressCtrl, cityCtrl;
  final VoidCallback onGetLocation;
  const _Step6({required this.lat, required this.lng, required this.addressCtrl,
      required this.cityCtrl, required this.onGetLocation});
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _Header(icon: Icons.location_on_rounded, title: 'Shop Location',
            subtitle: 'Help customers find you on the map'),
        const SizedBox(height: 28),
        ElevatedButton.icon(
          onPressed: onGetLocation,
          icon: const Icon(Icons.my_location_rounded),
          label: Text(lat != null ? 'Location captured ✓' : 'Use My Current Location'),
          style: ElevatedButton.styleFrom(
            backgroundColor: lat != null ? AppColors.success : AppColors.primary,
            minimumSize: const Size(double.infinity, 52),
          ),
        ),
        if (lat != null) ...[
          const SizedBox(height: 8),
          Container(padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10)),
            child: Row(children: [
              const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 18),
              const SizedBox(width: 8),
              Text('${lat!.toStringAsFixed(4)}, ${lng!.toStringAsFixed(4)}',
                  style: AppTextStyles.caption(color: AppColors.success)),
            ])),
        ],
        const SizedBox(height: 20),
        _FieldLabel('Full Address'),
        const SizedBox(height: 8),
        TextField(controller: addressCtrl, maxLines: 2,
            decoration: const InputDecoration(hintText: 'Street, area, landmark...')),
        const SizedBox(height: 20),
        _FieldLabel('City'),
        const SizedBox(height: 8),
        TextField(controller: cityCtrl, decoration: const InputDecoration(hintText: 'e.g. Mumbai')),
      ]),
    );
  }
}

class _Step7 extends StatelessWidget {
  final TextEditingController upiCtrl, upiNameCtrl;
  const _Step7({required this.upiCtrl, required this.upiNameCtrl});
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _Header(icon: Icons.payment_rounded, title: 'Payment Setup',
            subtitle: 'Accept UPI payments from customers'),
        const SizedBox(height: 28),
        Container(padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AppColors.accent.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.accent.withValues(alpha: 0.3))),
          child: Row(children: [
            const Icon(Icons.info_rounded, color: AppColors.accent, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text('UPI ID enables customers to pay you directly from the app.',
                style: AppTextStyles.body(color: AppColors.textSecondary))),
          ])),
        const SizedBox(height: 24),
        _FieldLabel('UPI ID'),
        const SizedBox(height: 8),
        TextField(controller: upiCtrl, decoration: const InputDecoration(hintText: 'yourname@upi')),
        const SizedBox(height: 20),
        _FieldLabel('Account Holder Name'),
        const SizedBox(height: 8),
        TextField(controller: upiNameCtrl, decoration: const InputDecoration(hintText: 'Name on UPI account')),
        const SizedBox(height: 16),
        Text('* You can also skip and accept cash payments.',
            style: AppTextStyles.caption(color: AppColors.textMuted)),
      ]),
    );
  }
}

// ─── Shared widgets ───────────────────────────────────────────────────────────
class _Header extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  const _Header({required this.icon, required this.title, required this.subtitle});
  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(width: 56, height: 56,
        decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16)),
        child: Icon(icon, color: AppColors.primary, size: 30)),
      const SizedBox(height: 16),
      Text(title, style: AppTextStyles.h2()),
      const SizedBox(height: 4),
      Text(subtitle, style: AppTextStyles.body(color: AppColors.textSecondary)),
    ]);
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);
  @override
  Widget build(BuildContext context) =>
      Text(text, style: AppTextStyles.label());
}

class _TimeBox extends StatelessWidget {
  final String label, time;
  final VoidCallback onTap;
  const _TimeBox({required this.label, required this.time, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: AppTextStyles.caption()),
          const SizedBox(height: 4),
          Text(time, style: AppTextStyles.h3(color: AppColors.primary)),
          Text('Tap to change', style: AppTextStyles.caption(color: AppColors.textMuted)),
        ]),
      ),
    );
  }
}
