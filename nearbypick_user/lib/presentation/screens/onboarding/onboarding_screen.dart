import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/constants/app_categories.dart';
import '../../../core/providers/providers.dart';
import '../../../core/models/models.dart';
import '../../../core/services/firebase_service.dart';
import '../../../core/utils/geo_utils.dart';

class OnboardingScreen extends StatefulWidget {
  final int initialStep;
  const OnboardingScreen({super.key, this.initialStep = 1});
  @override
  State<OnboardingScreen> createState() => _State();
}

class _State extends State<OnboardingScreen> {
  late int _step;
  final _storageService = StorageService();

  // Step 1 data
  final _nameCtrl = TextEditingController();
  Uint8List? _profileImageBytes;
  String? _photoUrl;

  // Step 2 data
  String _autoDetectedBrand = '';
  String _autoDetectedModel = '';
  List<DeviceInfo> _devices = [];

  // Step 3 data
  final Set<String> _selectedCategories = {};

  // Step 4 data
  GeoPoint? _location;
  String _address = '';
  String _city = '';
  bool _locationLoading = false;

  // Step 5 data
  bool _hasTwoWheeler = false;
  bool _hasFourWheeler = false;
  String? _homeType;
  int _householdMembers = 2;
  bool _hasPet = false;
  String? _petType;
  final Set<String> _appsUsed = {};

  // Step 6 data
  double _searchRadius = 3.0;

  @override
  void initState() {
    super.initState();
    _step = widget.initialStep;
    _detectDevice();
  }

  Future<void> _detectDevice() async {
    try {
      final info = DeviceInfoPlugin();
      if (kIsWeb) {
        final webInfo = await info.webBrowserInfo;
        setState(() {
          _autoDetectedBrand = webInfo.browserName.name;
          _autoDetectedModel = 'Web Browser';
          _devices = [DeviceInfo(brand: webInfo.browserName.name, model: 'Web Browser', isPersonal: true)];
        });
      } else {
        final android = await info.androidInfo;
        setState(() {
          _autoDetectedBrand = android.manufacturer;
          _autoDetectedModel = android.model;
          _devices = [DeviceInfo(brand: android.manufacturer, model: android.model, isPersonal: true)];
        });
      }
    } catch (_) {
      setState(() {
        _autoDetectedBrand = 'Unknown';
        _autoDetectedModel = 'Device';
      });
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final img = await picker.pickImage(source: ImageSource.gallery, maxWidth: 512, maxHeight: 512);
    if (img != null) {
      final bytes = await img.readAsBytes();
      setState(() => _profileImageBytes = bytes);
    }
  }

  Future<void> _getLocation() async {
    setState(() => _locationLoading = true);
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location permission denied. Please enable in settings.')),
          );
        }
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      final placemarks = await placemarkFromCoordinates(pos.latitude, pos.longitude);
      final place = placemarks.isNotEmpty ? placemarks.first : null;

      setState(() {
        _location = GeoPoint(pos.latitude, pos.longitude);
        _address = [place?.street, place?.locality, place?.subAdministrativeArea]
            .where((s) => s != null && s.isNotEmpty)
            .join(', ');
        _city = place?.locality ?? '';
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to get location: $e')),
        );
      }
    } finally {
      setState(() => _locationLoading = false);
    }
  }

  Future<void> _completeOnboarding() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    // Upload profile photo if selected
    if (_profileImageBytes != null) {
      try {
        _photoUrl = await _storageService.uploadFileBytes(
          fileBytes: _profileImageBytes!,
          path: 'users/$uid/profile.jpg',
          contentType: 'image/jpeg',
        );
      } catch (_) {}
    }

    final updateData = {
      'name': _nameCtrl.text.trim(),
      'photoUrl': _photoUrl ?? '',
      'deviceBrand': _autoDetectedBrand,
      'deviceModel': _autoDetectedModel,
      'allDevices': _devices.map((d) => d.toMap()).toList(),
      'categoryPreferences': _selectedCategories.toList(),
      'location': _location ?? const GeoPoint(0, 0),
      'address': _address,
      'city': _city,
      'vehicleTwoWheeler': _hasTwoWheeler,
      'vehicleFourWheeler': _hasFourWheeler,
      'homeType': _homeType,
      'householdMembers': _householdMembers,
      'hasPet': _hasPet,
      'petType': _petType,
      'appsUsed': _appsUsed.toList(),
      'searchRadius': _searchRadius,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    await FirebaseFirestore.instance.collection('users').doc(uid).update(updateData);

    final userProvider = context.read<UserProvider>();
    await userProvider.loadUser(uid);
    userProvider.listenToUser(uid);

    if (mounted) context.go('/home');
  }

  void _nextStep() {
    if (_step < 6) setState(() => _step++);
    else _completeOnboarding();
  }

  void _prevStep() {
    if (_step > 1) setState(() => _step--);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgLight,
      body: SafeArea(
        child: Column(
          children: [
            _ProgressHeader(step: _step, totalSteps: 6, onBack: _step > 1 ? _prevStep : null),
            Expanded(child: _buildStep()),
            _BottomNav(
              step: _step,
              onNext: _nextStep,
              canNext: _canProceed(),
              isLast: _step == 6,
            ),
          ],
        ),
      ),
    );
  }

  bool _canProceed() {
    switch (_step) {
      case 1: return _nameCtrl.text.trim().isNotEmpty;
      case 3: return _selectedCategories.length >= 3;
      case 4: return _location != null;
      default: return true;
    }
  }

  Widget _buildStep() {
    switch (_step) {
      case 1: return _Step1(nameCtrl: _nameCtrl, profileImageBytes: _profileImageBytes, onPickImage: _pickImage, onChange: () => setState(() {}));
      case 2: return _Step2(
        brand: _autoDetectedBrand, model: _autoDetectedModel,
        devices: _devices,
        onDevicesChanged: (d) => setState(() => _devices = d),
      );
      case 3: return _Step3(selected: _selectedCategories, onToggle: (id) => setState(() {
        if (_selectedCategories.contains(id)) _selectedCategories.remove(id);
        else _selectedCategories.add(id);
      }));
      case 4: return _Step4(
        location: _location, address: _address,
        isLoading: _locationLoading, onGetLocation: _getLocation,
        onAddressChanged: (a) => setState(() => _address = a),
      );
      case 5: return _Step5(
        hasTwoWheeler: _hasTwoWheeler, hasFourWheeler: _hasFourWheeler,
        homeType: _homeType, householdMembers: _householdMembers,
        hasPet: _hasPet, petType: _petType, appsUsed: _appsUsed,
        onChanged: (data) => setState(() {
          _hasTwoWheeler = data['hasTwoWheeler'] ?? _hasTwoWheeler;
          _hasFourWheeler = data['hasFourWheeler'] ?? _hasFourWheeler;
          _homeType = data['homeType'] ?? _homeType;
          _householdMembers = data['householdMembers'] ?? _householdMembers;
          _hasPet = data['hasPet'] ?? _hasPet;
          _petType = data['petType'] ?? _petType;
          if (data['appsUsed'] != null) _appsUsed.clear();
          if (data['appsUsed'] != null) _appsUsed.addAll(data['appsUsed'] as Set<String>);
        }),
      );
      case 6: return _Step6(
        radius: _searchRadius,
        onChanged: (r) => setState(() => _searchRadius = r),
      );
      default: return const SizedBox();
    }
  }
}

// ── Progress Header
class _ProgressHeader extends StatelessWidget {
  final int step, totalSteps;
  final VoidCallback? onBack;
  const _ProgressHeader({required this.step, required this.totalSteps, this.onBack});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            if (onBack != null)
              IconButton(icon: const Icon(Icons.arrow_back_ios_new, size: 18), onPressed: onBack)
            else
              const SizedBox(width: 48),
            Expanded(
              child: Column(children: [
                Text('Step $step of $totalSteps', style: AppTextStyles.caption()),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: step / totalSteps,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                    minHeight: 6,
                  ),
                ),
              ]),
            ),
            const SizedBox(width: 48),
          ],
        ),
      ),
    ]);
  }
}

// ── Bottom Nav
class _BottomNav extends StatelessWidget {
  final int step;
  final VoidCallback onNext;
  final bool canNext, isLast;
  const _BottomNav({required this.step, required this.onNext, required this.canNext, required this.isLast});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (step == 3) Text('Select at least 3 categories', style: AppTextStyles.caption()),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: canNext ? onNext : null,
            child: Text(isLast ? 'Complete Setup' : 'Continue', style: AppTextStyles.button()),
          ),
        ],
      ),
    );
  }
}

// ─── Step 1: Basic Info ────────────────────────────────────────────────────────
class _Step1 extends StatelessWidget {
  final TextEditingController nameCtrl;
  final Uint8List? profileImageBytes;
  final VoidCallback onPickImage, onChange;
  const _Step1({required this.nameCtrl, this.profileImageBytes, required this.onPickImage, required this.onChange});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: AppSpacing.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          Text('Tell us about yourself', style: AppTextStyles.h2()),
          const SizedBox(height: 32),
          Center(
            child: GestureDetector(
              onTap: onPickImage,
              child: CircleAvatar(
                radius: 56,
                backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                backgroundImage: profileImageBytes != null ? MemoryImage(profileImageBytes!) : null,
                child: profileImageBytes == null
                    ? const Icon(Icons.camera_alt, size: 36, color: AppColors.primary)
                    : null,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Center(child: Text('Tap to add photo (optional)', style: TextStyle(color: AppColors.textMuted, fontSize: 12))),
          const SizedBox(height: 32),
          Text('Full Name *', style: AppTextStyles.label()),
          const SizedBox(height: 8),
          TextField(
            controller: nameCtrl,
            onChanged: (_) => onChange(),
            decoration: const InputDecoration(hintText: 'Enter your full name'),
            textCapitalization: TextCapitalization.words,
          ),
        ],
      ),
    );
  }
}

// ─── Step 2: Devices ──────────────────────────────────────────────────────────
class _Step2 extends StatefulWidget {
  final String brand, model;
  final List<DeviceInfo> devices;
  final void Function(List<DeviceInfo>) onDevicesChanged;
  const _Step2({required this.brand, required this.model, required this.devices, required this.onDevicesChanged});
  @override
  State<_Step2> createState() => _Step2State();
}

class _Step2State extends State<_Step2> {
  late List<DeviceInfo> _devices;

  @override
  void initState() {
    super.initState();
    _devices = List.from(widget.devices);
  }

  void _addDevice() {
    String brand = AppConstants.deviceBrands[0];
    final modelCtrl = TextEditingController();
    bool isPersonal = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Add Device', style: AppTextStyles.h3()),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: brand,
                decoration: const InputDecoration(labelText: 'Brand'),
                items: AppConstants.deviceBrands.map((b) => DropdownMenuItem(value: b, child: Text(b))).toList(),
                onChanged: (v) => setSheetState(() => brand = v!),
              ),
              const SizedBox(height: 12),
              TextField(controller: modelCtrl, decoration: const InputDecoration(labelText: 'Model (e.g. Galaxy S24)')),
              const SizedBox(height: 12),
              Row(children: [
                Checkbox(value: isPersonal, onChanged: (v) => setSheetState(() => isPersonal = v!), activeColor: AppColors.primary),
                Text('This is my personal device', style: AppTextStyles.body()),
              ]),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  if (modelCtrl.text.isNotEmpty) {
                    setState(() => _devices.add(DeviceInfo(brand: brand, model: modelCtrl.text, isPersonal: isPersonal)));
                    widget.onDevicesChanged(_devices);
                    Navigator.pop(ctx);
                  }
                },
                child: const Text('Add Device'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _removeDevice(int idx) {
    setState(() => _devices.removeAt(idx));
    widget.onDevicesChanged(_devices);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: AppSpacing.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          Text('Your Devices', style: AppTextStyles.h2()),
          const SizedBox(height: 8),
          Text('Merchants use this to show you relevant offers', style: AppTextStyles.body(color: AppColors.textSecondary)),
          const SizedBox(height: 24),
          // Auto-detected card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: AppDecorations.card(),
            child: Row(children: [
              const Icon(Icons.smartphone, color: AppColors.primary, size: 32),
              const SizedBox(width: 12),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Detected: ${widget.brand} ${widget.model}', style: AppTextStyles.bodyMedium()),
                  Text('Your primary device', style: AppTextStyles.caption()),
                ],
              )),
              const Icon(Icons.check_circle, color: AppColors.success),
            ]),
          ),
          const SizedBox(height: 16),
          // Added devices as chips
          Wrap(
            spacing: 8, runSpacing: 8,
            children: _devices.skip(1).toList().asMap().entries.map((e) => Chip(
              label: Text('${e.value.brand} ${e.value.model}'),
              deleteIcon: const Icon(Icons.close, size: 16),
              onDeleted: () => _removeDevice(e.key + 1),
            )).toList(),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _addDevice,
            icon: const Icon(Icons.add),
            label: const Text('Add another device'),
          ),
        ],
      ),
    );
  }
}

// ─── Step 3: Shopping Preferences ─────────────────────────────────────────────
class _Step3 extends StatelessWidget {
  final Set<String> selected;
  final void Function(String) onToggle;
  const _Step3({required this.selected, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: AppSpacing.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              Text('Shopping Preferences', style: AppTextStyles.h2()),
              const SizedBox(height: 4),
              Text('Select at least 3 categories (${selected.length} selected)', style: AppTextStyles.body(color: AppColors.textSecondary)),
              const SizedBox(height: 16),
            ],
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3, childAspectRatio: 0.85, crossAxisSpacing: 10, mainAxisSpacing: 10,
            ),
            itemCount: AppCategories.all.length,
            itemBuilder: (_, i) {
              final cat = AppCategories.all[i];
              final isSelected = selected.contains(cat.id);
              return GestureDetector(
                onTap: () => onToggle(cat.id),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  decoration: BoxDecoration(
                    color: isSelected ? cat.color.withValues(alpha: 0.15) : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? cat.color : Colors.grey.shade200,
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Stack(
                        alignment: Alignment.topRight,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: cat.color.withValues(alpha: 0.15),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(cat.icon, color: cat.color, size: 24),
                          ),
                          if (isSelected)
                            Container(
                              width: 18, height: 18,
                              decoration: BoxDecoration(color: cat.color, shape: BoxShape.circle),
                              child: const Icon(Icons.check, color: Colors.white, size: 12),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(cat.name, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11, fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400, color: isSelected ? cat.color : AppColors.textPrimary)),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ─── Step 4: Location ─────────────────────────────────────────────────────────
class _Step4 extends StatelessWidget {
  final GeoPoint? location;
  final String address;
  final bool isLoading;
  final VoidCallback onGetLocation;
  final void Function(String) onAddressChanged;
  const _Step4({this.location, required this.address, required this.isLoading, required this.onGetLocation, required this.onAddressChanged});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: AppSpacing.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          Text('Your Location', style: AppTextStyles.h2()),
          Text('So we can show you nearby shops', style: AppTextStyles.body(color: AppColors.textSecondary)),
          const SizedBox(height: 32),
          // Location map placeholder
          Container(
            height: 180,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
            ),
            child: location != null
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.location_on, color: AppColors.primary, size: 48),
                        const SizedBox(height: 8),
                        Text('${location!.latitude.toStringAsFixed(4)}, ${location!.longitude.toStringAsFixed(4)}',
                            style: AppTextStyles.caption(color: AppColors.primary)),
                      ],
                    ),
                  )
                : Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.map_outlined, color: AppColors.primary, size: 48),
                        const SizedBox(height: 8),
                        Text('Tap button below to detect location', style: AppTextStyles.caption()),
                      ],
                    ),
                  ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: isLoading ? null : onGetLocation,
            icon: isLoading ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.my_location),
            label: Text(isLoading ? 'Getting location...' : 'Use my current location', style: AppTextStyles.button()),
          ),
          if (address.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
              child: Row(children: [
                const Icon(Icons.check_circle, color: AppColors.success, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(address, style: AppTextStyles.body(color: AppColors.success))),
              ]),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Step 5: About You ────────────────────────────────────────────────────────
class _Step5 extends StatelessWidget {
  final bool hasTwoWheeler, hasFourWheeler, hasPet;
  final String? homeType, petType;
  final int householdMembers;
  final Set<String> appsUsed;
  final void Function(Map<String, dynamic>) onChanged;

  const _Step5({
    required this.hasTwoWheeler, required this.hasFourWheeler,
    this.homeType, required this.householdMembers,
    required this.hasPet, this.petType,
    required this.appsUsed, required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: AppSpacing.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          Text('About You', style: AppTextStyles.h2()),
          Text('All optional — helps us personalise offers', style: AppTextStyles.body(color: AppColors.textSecondary)),
          const SizedBox(height: 24),

          // Vehicles
          Text('Vehicles owned', style: AppTextStyles.label()),
          const SizedBox(height: 8),
          Row(children: [
            _CheckItem(label: 'Two-wheeler', value: hasTwoWheeler, onChanged: (v) => onChanged({'hasTwoWheeler': v})),
            const SizedBox(width: 12),
            _CheckItem(label: 'Four-wheeler', value: hasFourWheeler, onChanged: (v) => onChanged({'hasFourWheeler': v})),
          ]),
          const Divider(height: 32),

          // Home type
          Text('Housing', style: AppTextStyles.label()),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: ['own', 'rental'].map((h) => ChoiceChip(
              label: Text(h == 'own' ? 'Own Home' : 'Rental'),
              selected: homeType == h,
              onSelected: (v) => onChanged({'homeType': v ? h : null}),
              selectedColor: AppColors.primary.withValues(alpha: 0.15),
            )).toList(),
          ),
          const Divider(height: 32),

          // Household members
          Text('Household members', style: AppTextStyles.label()),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.remove_circle_outline),
                onPressed: householdMembers > 1 ? () => onChanged({'householdMembers': householdMembers - 1}) : null,
              ),
              Text('$householdMembers', style: AppTextStyles.h2()),
              IconButton(
                icon: const Icon(Icons.add_circle_outline, color: AppColors.primary),
                onPressed: householdMembers < 10 ? () => onChanged({'householdMembers': householdMembers + 1}) : null,
              ),
            ],
          ),
          const Divider(height: 32),

          // Pets
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Do you have a pet?', style: AppTextStyles.label()),
              Switch(
                value: hasPet,
                activeColor: AppColors.primary,
                onChanged: (v) => onChanged({'hasPet': v, 'petType': null}),
              ),
            ],
          ),
          if (hasPet) ...[
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: petType,
              decoration: const InputDecoration(labelText: 'Pet type'),
              items: ['Dog', 'Cat', 'Bird', 'Fish', 'Other'].map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
              onChanged: (v) => onChanged({'petType': v}),
            ),
          ],
          const Divider(height: 32),

          // Apps used
          Text('Apps you use regularly', style: AppTextStyles.label()),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8, runSpacing: 8,
            children: AppConstants.popularApps.map((app) {
              final selected = appsUsed.contains(app);
              return FilterChip(
                label: Text(app),
                selected: selected,
                selectedColor: AppColors.primary.withValues(alpha: 0.15),
                checkmarkColor: AppColors.primary,
                onSelected: (v) {
                  final newSet = Set<String>.from(appsUsed);
                  if (v) newSet.add(app); else newSet.remove(app);
                  onChanged({'appsUsed': newSet});
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _CheckItem extends StatelessWidget {
  final String label;
  final bool value;
  final void Function(bool) onChanged;
  const _CheckItem({required this.label, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Checkbox(value: value, onChanged: (v) => onChanged(v!), activeColor: AppColors.primary),
      Text(label, style: AppTextStyles.body()),
    ],
  );
}

// ─── Step 6: Search Radius ────────────────────────────────────────────────────
class _Step6 extends StatelessWidget {
  final double radius;
  final void Function(double) onChanged;
  const _Step6({required this.radius, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: AppSpacing.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          Text('Search Radius', style: AppTextStyles.h2()),
          Text('How far should we look for shops?', style: AppTextStyles.body(color: AppColors.textSecondary)),
          const SizedBox(height: 40),
          // Visual circle
          Center(
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withValues(alpha: 0.08),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.3), width: 2),
              ),
              child: Center(
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.my_location, color: AppColors.primary, size: 32),
                  const SizedBox(height: 8),
                  Text('${radius.toStringAsFixed(0)} km', style: AppTextStyles.h1(color: AppColors.primary)),
                  Text('radius', style: AppTextStyles.caption()),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 32),
          Slider(
            value: radius,
            min: 2, max: 5,
            divisions: 6,
            activeColor: AppColors.primary,
            onChanged: onChanged,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('2 km', style: AppTextStyles.caption()),
              Text('5 km (free)', style: AppTextStyles.caption()),
            ],
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
            ),
            child: Row(children: [
              const Icon(Icons.star, color: AppColors.warning, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Upgrade to Premium to search up to 15 km radius',
                  style: AppTextStyles.body(color: AppColors.warning),
                ),
              ),
            ]),
          ),
        ],
      ),
    );
  }
}
