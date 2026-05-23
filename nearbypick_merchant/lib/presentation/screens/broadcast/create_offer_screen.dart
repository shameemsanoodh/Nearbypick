import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/constants/app_categories.dart';
import '../../../core/models/models.dart';
import '../../../core/providers/providers.dart';

class CreateOfferScreen extends StatefulWidget {
  const CreateOfferScreen({super.key});
  @override
  State<CreateOfferScreen> createState() => _CreateOfferScreenState();
}

class _CreateOfferScreenState extends State<CreateOfferScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _discountCtrl = TextEditingController();
  final _radiusCtrl = TextEditingController(text: '5');

  DateTime? _validTill;
  final List<String> _selectedCategories = [];
  final List<String> _selectedBrands = [];
  bool _isLoading = false;

  final List<String> _deviceBrands = [
    'Samsung', 'OnePlus', 'Xiaomi', 'Realme', 'Vivo', 'Oppo',
    'Apple', 'Nokia', 'Motorola', 'Nothing'
  ];

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _discountCtrl.dispose();
    _radiusCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 7)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
    );
    if (picked != null) setState(() => _validTill = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final merchant = context.read<MerchantProvider>().merchant;
    if (merchant == null) return;
    setState(() => _isLoading = true);
    try {
      final offerId = const Uuid().v4();
      final offer = MerchantOffer(
        offerId: offerId,
        merchantId: merchant.merchantId,
        merchantName: merchant.shopName,
        merchantLocation: merchant.location,
        merchantGeohash: merchant.geohash,
        title: _titleCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        targetCategories: _selectedCategories,
        targetProducts: const [],
        targetDeviceBrands: _selectedBrands,
        discountText: _discountCtrl.text.trim(),
        validTill: _validTill,
        broadcastRadius: double.tryParse(_radiusCtrl.text) ?? 5.0,
        broadcastedAt: DateTime.now(),
        targetedUserIds: const [],
      );
      await FirebaseFirestore.instance
          .collection('merchant_offers')
          .doc(offerId)
          .set(offer.toMap());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Offer broadcasted successfully!'), backgroundColor: AppColors.success));
        _titleCtrl.clear();
        _descCtrl.clear();
        _discountCtrl.clear();
        _radiusCtrl.text = '5';
        setState(() {
          _selectedCategories.clear();
          _selectedBrands.clear();
          _validTill = null;
        });
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final merchant = context.watch<MerchantProvider>().merchant;

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text('Broadcast Offer'),
        elevation: 0,
      ),
      body: merchant == null
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SectionCard(
                      title: 'Offer Details',
                      isDark: isDark,
                      child: Column(
                        children: [
                          _buildField(ctrl: _titleCtrl, label: 'Offer Title', hint: 'e.g. 20% off on all electronics', isDark: isDark, validator: (v) => v == null || v.isEmpty ? 'Title is required' : null),
                          const SizedBox(height: AppSpacing.md),
                          _buildField(ctrl: _descCtrl, label: 'Description', hint: 'Describe your offer in detail...', isDark: isDark, maxLines: 3),
                          const SizedBox(height: AppSpacing.md),
                          _buildField(ctrl: _discountCtrl, label: 'Discount Text', hint: 'e.g. Flat 20% OFF or Buy 1 Get 1', isDark: isDark, validator: (v) => v == null || v.isEmpty ? 'Discount info required' : null),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _SectionCard(
                      title: 'Validity & Radius',
                      isDark: isDark,
                      child: Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: _pickDate,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                                decoration: BoxDecoration(
                                  border: Border.all(color: isDark ? Colors.white24 : Colors.grey.shade300),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.calendar_today, size: 16, color: AppColors.primary),
                                    const SizedBox(width: 8),
                                    Text(
                                      _validTill != null ? '${_validTill!.day}/${_validTill!.month}/${_validTill!.year}' : 'Valid Till',
                                      style: AppTextStyles.body(color: _validTill != null ? (isDark ? Colors.white : AppColors.textPrimary) : AppColors.textMuted),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          SizedBox(
                            width: 110,
                            child: _buildField(ctrl: _radiusCtrl, label: 'Radius (km)', hint: '5', isDark: isDark, keyboardType: TextInputType.number),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _SectionCard(
                      title: 'Target Categories',
                      isDark: isDark,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: AppCategories.all.map((cat) {
                          final selected = _selectedCategories.contains(cat.name);
                          return FilterChip(
                            label: Text(cat.name),
                            selected: selected,
                            onSelected: (v) => setState(() {
                              if (v) _selectedCategories.add(cat.name);
                              else _selectedCategories.remove(cat.name);
                            }),
                            selectedColor: AppColors.primary.withValues(alpha: 0.2),
                            checkmarkColor: AppColors.primary,
                            labelStyle: TextStyle(
                              fontSize: 12,
                              color: selected ? AppColors.primary : (isDark ? Colors.white70 : AppColors.textSecondary),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _SectionCard(
                      title: 'Target Device Brands (optional)',
                      isDark: isDark,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _deviceBrands.map((brand) {
                          final selected = _selectedBrands.contains(brand);
                          return FilterChip(
                            label: Text(brand),
                            selected: selected,
                            onSelected: (v) => setState(() {
                              if (v) _selectedBrands.add(brand);
                              else _selectedBrands.remove(brand);
                            }),
                            selectedColor: AppColors.accent.withValues(alpha: 0.2),
                            checkmarkColor: AppColors.accent,
                            labelStyle: TextStyle(
                              fontSize: 12,
                              color: selected ? AppColors.accent : (isDark ? Colors.white70 : AppColors.textSecondary),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: _isLoading
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : Text('Broadcast Offer', style: AppTextStyles.button()),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildField({
    required TextEditingController ctrl,
    required String label,
    required String hint,
    required bool isDark,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: ctrl,
      maxLines: maxLines,
      keyboardType: keyboardType,
      validator: validator,
      style: AppTextStyles.body(color: isDark ? Colors.white : AppColors.textPrimary),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: AppTextStyles.label(color: AppColors.textMuted),
        hintStyle: AppTextStyles.body(color: AppColors.textMuted),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  final bool isDark;

  const _SectionCard({required this.title, required this.child, required this.isDark});

  @override
  Widget build(BuildContext context) {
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
          child,
        ],
      ),
    );
  }
}
