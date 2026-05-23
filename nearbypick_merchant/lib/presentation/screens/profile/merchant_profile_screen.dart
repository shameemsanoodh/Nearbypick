import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/models/models.dart';
import '../../../core/providers/providers.dart';

class MerchantProfileScreen extends StatefulWidget {
  const MerchantProfileScreen({super.key});
  @override
  State<MerchantProfileScreen> createState() => _MerchantProfileScreenState();
}

class _MerchantProfileScreenState extends State<MerchantProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _shopNameCtrl = TextEditingController();
  final _ownerCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _openingCtrl = TextEditingController();
  final _closingCtrl = TextEditingController();
  final _upiIdCtrl = TextEditingController();
  final _upiNameCtrl = TextEditingController();
  final _shopUrlCtrl = TextEditingController();
  bool _isEditing = false;
  bool _isSaving = false;

  final List<String> _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _populateFields());
  }

  void _populateFields() {
    final merchant = context.read<MerchantProvider>().merchant;
    if (merchant == null) return;
    _shopNameCtrl.text = merchant.shopName;
    _ownerCtrl.text = merchant.ownerName;
    _descCtrl.text = merchant.description;
    _addressCtrl.text = merchant.address;
    _cityCtrl.text = merchant.city;
    _openingCtrl.text = merchant.openingTime;
    _closingCtrl.text = merchant.closingTime;
    _upiIdCtrl.text = merchant.upiId;
    _upiNameCtrl.text = merchant.upiName;
    _shopUrlCtrl.text = merchant.shopLocationUrl;
  }

  @override
  void dispose() {
    for (final c in [_shopNameCtrl, _ownerCtrl, _descCtrl, _addressCtrl, _cityCtrl, _openingCtrl, _closingCtrl, _upiIdCtrl, _upiNameCtrl, _shopUrlCtrl]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    final merchantProv = context.read<MerchantProvider>();
    final merchant = merchantProv.merchant;
    if (merchant == null) { setState(() => _isSaving = false); return; }
    try {
      await merchantProv.updateMerchant({
        'shopName': _shopNameCtrl.text.trim(),
        'ownerName': _ownerCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
        'address': _addressCtrl.text.trim(),
        'city': _cityCtrl.text.trim(),
        'openingTime': _openingCtrl.text.trim(),
        'closingTime': _closingCtrl.text.trim(),
        'upiId': _upiIdCtrl.text.trim(),
        'upiName': _upiNameCtrl.text.trim(),
        'shopLocationUrl': _shopUrlCtrl.text.trim(),
      });
      if (mounted) {
        setState(() => _isEditing = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile updated successfully!'), backgroundColor: AppColors.success));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final merchantProv = context.watch<MerchantProvider>();
    final authProv = context.watch<AuthProvider>();
    final merchant = merchantProv.merchant;

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text('Shop Profile'),
        actions: [
          if (!_isEditing)
            IconButton(icon: const Icon(Icons.edit), onPressed: () => setState(() => _isEditing = true))
          else
            TextButton(
              onPressed: () { setState(() => _isEditing = false); _populateFields(); },
              child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
            ),
        ],
      ),
      body: merchant == null
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    _buildProfileHeader(merchant, isDark),
                    const SizedBox(height: AppSpacing.lg),
                    _buildSection(
                      title: 'Shop Information', isDark: isDark,
                      children: [
                        _buildField(ctrl: _shopNameCtrl, label: 'Shop Name', icon: Icons.store, enabled: _isEditing, isDark: isDark, validator: (v) => v == null || v.isEmpty ? 'Required' : null),
                        _buildField(ctrl: _ownerCtrl, label: 'Owner Name', icon: Icons.person_outline, enabled: _isEditing, isDark: isDark),
                        _buildField(ctrl: _descCtrl, label: 'Description', icon: Icons.description_outlined, enabled: _isEditing, isDark: isDark, maxLines: 3),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _buildSection(
                      title: 'Location', isDark: isDark,
                      children: [
                        _buildField(ctrl: _addressCtrl, label: 'Address', icon: Icons.location_on_outlined, enabled: _isEditing, isDark: isDark),
                        _buildField(ctrl: _cityCtrl, label: 'City', icon: Icons.location_city_outlined, enabled: _isEditing, isDark: isDark),
                        _buildField(ctrl: _shopUrlCtrl, label: 'Google Maps URL', icon: Icons.map_outlined, enabled: _isEditing, isDark: isDark),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _buildSection(
                      title: 'Working Hours', isDark: isDark,
                      children: [
                        Row(
                          children: [
                            Expanded(child: _buildField(ctrl: _openingCtrl, label: 'Opening', icon: Icons.access_time, enabled: _isEditing, isDark: isDark, hint: '09:00')),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(child: _buildField(ctrl: _closingCtrl, label: 'Closing', icon: Icons.access_time_filled_outlined, enabled: _isEditing, isDark: isDark, hint: '21:00')),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        _buildWorkingDays(merchant, isDark),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _buildSection(
                      title: 'UPI Payment', isDark: isDark,
                      children: [
                        _buildField(ctrl: _upiIdCtrl, label: 'UPI ID', icon: Icons.payment_outlined, enabled: _isEditing, isDark: isDark, hint: 'yourname@upi'),
                        _buildField(ctrl: _upiNameCtrl, label: 'UPI Name', icon: Icons.person_outline, enabled: _isEditing, isDark: isDark),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _buildSection(
                      title: 'Categories', isDark: isDark,
                      children: [
                        merchant.categories.isEmpty
                            ? Text('No categories set.', style: AppTextStyles.body(color: AppColors.textMuted))
                            : Wrap(
                                spacing: 8, runSpacing: 6,
                                children: merchant.categories.map((cat) => Chip(
                                  label: Text(cat, style: const TextStyle(fontSize: 12)),
                                  backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                                  labelStyle: const TextStyle(fontSize: 12, color: AppColors.primary),
                                )).toList(),
                              ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: Alignment.topLeft, end: Alignment.bottomRight),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _StatItem(label: 'Rating', value: merchant.rating.toStringAsFixed(1), icon: Icons.star),
                          _StatItem(label: 'Reviews', value: '${merchant.totalReviews}', icon: Icons.reviews_outlined),
                          _StatItem(label: 'Status', value: merchant.isVerified ? 'Verified' : 'Pending', icon: merchant.isVerified ? Icons.verified : Icons.pending_outlined),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (_isEditing)
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _isSaving ? null : _saveProfile,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: _isSaving
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : Text('Save Changes', style: AppTextStyles.button()),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.md),
                    OutlinedButton.icon(
                      onPressed: () async { await authProv.signOut(); },
                      icon: const Icon(Icons.logout, color: AppColors.error),
                      label: const Text('Sign Out', style: TextStyle(color: AppColors.error)),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.error),
                        minimumSize: const Size(double.infinity, 48),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildProfileHeader(Merchant merchant, bool isDark) {
    return Column(
      children: [
        Stack(
          children: [
            CircleAvatar(
              radius: 50,
              backgroundColor: AppColors.primary.withValues(alpha: 0.15),
              backgroundImage: merchant.logoUrl.isNotEmpty ? NetworkImage(merchant.logoUrl) : null,
              child: merchant.logoUrl.isEmpty ? const Icon(Icons.store, size: 50, color: AppColors.primary) : null,
            ),
            if (_isEditing)
              Positioned(
                bottom: 0, right: 0,
                child: GestureDetector(
                  onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Image upload coming soon'))),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                    child: const Icon(Icons.camera_alt, color: Colors.white, size: 16),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(merchant.shopName, style: AppTextStyles.h2()),
        Text(merchant.phone, style: AppTextStyles.body(color: AppColors.textSecondary)),
        if (merchant.isVerified)
          Container(
            margin: const EdgeInsets.only(top: 4),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.verified, color: AppColors.success, size: 14),
                const SizedBox(width: 4),
                Text('Verified Merchant', style: AppTextStyles.caption(color: AppColors.success)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildSection({required String title, required bool isDark, required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.06), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTextStyles.h3()),
          const SizedBox(height: AppSpacing.md),
          ...children.expand((w) => [w, const SizedBox(height: AppSpacing.sm)]).toList()..removeLast(),
        ],
      ),
    );
  }

  Widget _buildField({
    required TextEditingController ctrl,
    required String label,
    required IconData icon,
    required bool enabled,
    required bool isDark,
    int maxLines = 1,
    String? hint,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: ctrl,
      enabled: enabled,
      maxLines: maxLines,
      validator: validator,
      style: AppTextStyles.body(color: isDark ? Colors.white : AppColors.textPrimary),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, size: 18, color: AppColors.textMuted),
        labelStyle: AppTextStyles.label(color: AppColors.textMuted),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        disabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.grey.shade200)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      ),
    );
  }

  Widget _buildWorkingDays(Merchant merchant, bool isDark) {
    return Wrap(
      spacing: 6,
      children: _days.map((day) {
        final active = merchant.workingDays.contains(day);
        return Chip(
          label: Text(day, style: const TextStyle(fontSize: 12)),
          backgroundColor: active ? AppColors.primary.withValues(alpha: 0.15) : Colors.transparent,
          side: BorderSide(color: active ? AppColors.primary : Colors.grey.withValues(alpha: 0.3)),
          labelStyle: TextStyle(fontSize: 12, color: active ? AppColors.primary : AppColors.textMuted),
        );
      }).toList(),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _StatItem({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 22),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
        Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 11)),
      ],
    );
  }
}
