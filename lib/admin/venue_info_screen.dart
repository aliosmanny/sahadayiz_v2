// lib/admin/venue_info_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sahadayiz2/theme/app_theme.dart';

class VenueInfoScreen extends StatefulWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final TextEditingController addressController;
  final TextEditingController phoneController;
  final TextEditingController workingHoursController;
  final TextEditingController priceController;
  final Future<void> Function() onUpdate;

  const VenueInfoScreen({
    super.key,
    required this.formKey,
    required this.nameController,
    required this.addressController,
    required this.phoneController,
    required this.workingHoursController,
    required this.priceController,
    required this.onUpdate,
  });

  @override
  State<VenueInfoScreen> createState() => _VenueInfoScreenState();
}

class _VenueInfoScreenState extends State<VenueInfoScreen> {
  bool _isSaving = false;
  String _selectedCategory = 'basic'; // basic, contact, pricing

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;

    return Column(
      children: [
        _buildTopBar(colors),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: widget.formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildQuickStats(colors),
                  const SizedBox(height: 20),
                  _buildCategorySelector(colors),
                  const SizedBox(height: 20),
                  _buildCategoryContent(colors, theme),
                  const SizedBox(height: 24),
                  _buildSaveButton(colors),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTopBar(AppColors colors) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: colors.accent.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.stadium, color: colors.accent, size: 28),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Saha Yönetimi',
                  style: TextStyle(
                    color: colors.primaryText,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Halı saha bilgilerini düzenleyin',
                  style: TextStyle(
                    color: colors.secondaryText,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStats(AppColors colors) {
    final hasName = widget.nameController.text.isNotEmpty;
    final hasAddress = widget.addressController.text.isNotEmpty;
    final hasPhone = widget.phoneController.text.isNotEmpty;
    final hasHours = widget.workingHoursController.text.isNotEmpty;
    final hasPrice = widget.priceController.text.isNotEmpty;

    final completedFields = [hasName, hasAddress, hasPhone, hasHours, hasPrice]
        .where((e) => e)
        .length;
    final completionPercentage = (completedFields / 5 * 100).toInt();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            colors.accent.withOpacity(0.15),
            colors.accent.withOpacity(0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.accent.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Profil Tamamlanma',
                    style: TextStyle(
                      color: colors.secondaryText,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '%$completionPercentage',
                    style: TextStyle(
                      color: colors.primaryText,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: completionPercentage == 100
                      ? Colors.green.withOpacity(0.2)
                      : Colors.orange.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  completionPercentage == 100
                      ? Icons.check_circle
                      : Icons.pending,
                  color: completionPercentage == 100
                      ? Colors.green
                      : Colors.orange,
                  size: 32,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: completionPercentage / 100,
              backgroundColor: colors.background,
              color: completionPercentage == 100 ? Colors.green : colors.accent,
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            completionPercentage == 100
                ? '✓ Tüm bilgiler tamamlandı'
                : '${5 - completedFields} alan daha doldurulmalı',
            style: TextStyle(
              color: colors.secondaryText,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategorySelector(AppColors colors) {
    return Row(
      children: [
        Expanded(
          child: _buildCategoryButton(
            'Temel Bilgiler',
            'basic',
            Icons.info,
            colors,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildCategoryButton(
            'İletişim',
            'contact',
            Icons.contact_phone,
            colors,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildCategoryButton(
            'Fiyatlandırma',
            'pricing',
            Icons.payments,
            colors,
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryButton(String label, String category, IconData icon, AppColors colors) {
    final isSelected = _selectedCategory == category;
    return GestureDetector(
      onTap: () => setState(() => _selectedCategory = category),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isSelected ? colors.accent : colors.cardBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? colors.accent : colors.accent.withOpacity(0.2),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
            BoxShadow(
              color: colors.accent.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ]
              : null,
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.white : colors.secondaryText,
              size: 24,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : colors.secondaryText,
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryContent(AppColors colors, ThemeData theme) {
    switch (_selectedCategory) {
      case 'basic':
        return _buildBasicInfo(colors, theme);
      case 'contact':
        return _buildContactInfo(colors, theme);
      case 'pricing':
        return _buildPricingInfo(colors, theme);
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildBasicInfo(AppColors colors, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Temel Bilgiler', Icons.info, colors),
        const SizedBox(height: 16),
        _buildInfoCard(
          colors,
          theme,
          [
            _buildTextField(
              colors,
              theme,
              widget.nameController,
              'Halı Saha Adı',
              'Sahanızın adını girin',
              Icons.business,
            ),
            const SizedBox(height: 16),
            _buildTextField(
              colors,
              theme,
              widget.addressController,
              'Adres',
              'Tam adres bilgisi',
              Icons.location_on,
              maxLines: 3,
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildInfoTip(
          colors,
          'İpucu: Açık ve net bir saha adı seçin. Müşterilerinizin sizi kolayca bulmasını sağlar.',
          Icons.lightbulb_outline,
        ),
      ],
    );
  }

  Widget _buildContactInfo(AppColors colors, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('İletişim Bilgileri', Icons.contact_phone, colors),
        const SizedBox(height: 16),
        _buildInfoCard(
          colors,
          theme,
          [
            _buildTextField(
              colors,
              theme,
              widget.phoneController,
              'Telefon',
              '0XXX XXX XX XX',
              Icons.phone,
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 16),
            _buildTextField(
              colors,
              theme,
              widget.workingHoursController,
              'Çalışma Saatleri',
              'Örn: 09:00 - 23:00',
              Icons.access_time,
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildContactPreview(colors),
      ],
    );
  }

  Widget _buildPricingInfo(AppColors colors, ThemeData theme) {
    final price = double.tryParse(widget.priceController.text) ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Fiyatlandırma', Icons.payments, colors),
        const SizedBox(height: 16),
        _buildInfoCard(
          colors,
          theme,
          [
            _buildTextField(
              colors,
              theme,
              widget.priceController,
              'Saatlik Fiyat (₺)',
              'Örn: 500',
              Icons.attach_money,
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (price > 0) _buildPriceCalculator(colors, price),
      ],
    );
  }

  Widget _buildPriceCalculator(AppColors colors, double hourlyPrice) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.green.withOpacity(0.1),
            Colors.green.withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.green.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.calculate, color: Colors.green, size: 20),
              const SizedBox(width: 8),
              Text(
                'Gelir Hesaplayıcı',
                style: TextStyle(
                  color: colors.primaryText,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildPriceRow('1 Saat', '₺${hourlyPrice.toStringAsFixed(0)}', colors),
          const SizedBox(height: 8),
          _buildPriceRow('Günlük (8 saat)', '₺${(hourlyPrice * 8).toStringAsFixed(0)}', colors),
          const SizedBox(height: 8),
          _buildPriceRow('Haftalık (56 saat)', '₺${(hourlyPrice * 56).toStringAsFixed(0)}', colors),
          const SizedBox(height: 8),
          Divider(color: colors.secondaryText.withOpacity(0.2)),
          const SizedBox(height: 8),
          _buildPriceRow(
            'Aylık Potansiyel (240 saat)',
            '₺${(hourlyPrice * 240).toStringAsFixed(0)}',
            colors,
            isHighlight: true,
          ),
        ],
      ),
    );
  }

  Widget _buildPriceRow(String label, String value, AppColors colors, {bool isHighlight = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: isHighlight ? colors.primaryText : colors.secondaryText,
            fontSize: isHighlight ? 15 : 13,
            fontWeight: isHighlight ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: isHighlight ? Colors.green : colors.primaryText,
            fontSize: isHighlight ? 18 : 15,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildContactPreview(AppColors colors) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.accent.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.preview, color: colors.accent, size: 18),
              const SizedBox(width: 8),
              Text(
                'Müşteri Görünümü',
                style: TextStyle(
                  color: colors.primaryText,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (widget.phoneController.text.isNotEmpty)
            _buildPreviewItem(
              Icons.phone,
              widget.phoneController.text,
              colors,
            ),
          if (widget.workingHoursController.text.isNotEmpty)
            _buildPreviewItem(
              Icons.access_time,
              widget.workingHoursController.text,
              colors,
            ),
        ],
      ),
    );
  }

  Widget _buildPreviewItem(IconData icon, String text, AppColors colors) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, color: colors.accent, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: colors.secondaryText,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon, AppColors colors) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: colors.accent.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: colors.accent, size: 20),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: TextStyle(
            color: colors.primaryText,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoTip(AppColors colors, String text, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.blue.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.blue, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: colors.secondaryText,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(AppColors colors, ThemeData theme, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.accent.withOpacity(0.1),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _buildTextField(
      AppColors colors,
      ThemeData theme,
      TextEditingController controller,
      String label,
      String hint,
      IconData icon, {
        TextInputType keyboardType = TextInputType.text,
        int maxLines = 1,
      }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: colors.accent, size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: colors.primaryText,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          style: TextStyle(color: colors.primaryText, fontSize: 15),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              color: colors.secondaryText.withOpacity(0.5),
              fontSize: 14,
            ),
            filled: true,
            fillColor: colors.background.withOpacity(0.5),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: colors.accent.withOpacity(0.1),
                width: 1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: colors.accent,
                width: 2,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: Colors.red.withOpacity(0.5),
                width: 1,
              ),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Colors.red,
                width: 2,
              ),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return '$label boş bırakılamaz';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildSaveButton(AppColors colors) {
    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: colors.accent.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: _isSaving
            ? null
            : () async {
          if (widget.formKey.currentState!.validate()) {
            setState(() => _isSaving = true);
            try {
              await widget.onUpdate();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Row(
                      children: [
                        Icon(Icons.check_circle, color: Colors.white),
                        SizedBox(width: 12),
                        Text('Değişiklikler başarıyla kaydedildi!'),
                      ],
                    ),
                    backgroundColor: Colors.green,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                );
              }
            } catch (e) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Row(
                      children: [
                        const Icon(Icons.error, color: Colors.white),
                        const SizedBox(width: 12),
                        Text('Hata: $e'),
                      ],
                    ),
                    backgroundColor: Colors.red,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                );
              }
            } finally {
              if (mounted) {
                setState(() => _isSaving = false);
              }
            }
          }
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.accent,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          disabledBackgroundColor: colors.accent.withOpacity(0.5),
        ),
        child: _isSaving
            ? const SizedBox(
          height: 20,
          width: 20,
          child: CircularProgressIndicator(
            color: Colors.white,
            strokeWidth: 2,
          ),
        )
            : const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.save_rounded, size: 22),
            SizedBox(width: 12),
            Text(
              'DEĞİŞİKLİKLERİ KAYDET',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}