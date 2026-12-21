import 'package:flutter/material.dart';
import '../models/kontrakan_model.dart';
import '../theme/app_theme.dart';

class CostCalculatorWidget extends StatefulWidget {
  final KontrakanModel kontrakan;

  const CostCalculatorWidget({super.key, required this.kontrakan});

  @override
  State<CostCalculatorWidget> createState() => _CostCalculatorWidgetState();
}

class _CostCalculatorWidgetState extends State<CostCalculatorWidget> {
  late int _electricityEstimate;
  int _selectedUsageIndex = 1; // 0: Hemat, 1: Normal, 2: Tinggi

  final List<String> _usageLabels = ['Hemat', 'Standar', 'Tinggi (AC/PC)'];
  final List<int> _usageAddons = [-30000, 0, 70000];

  @override
  void initState() {
    super.initState();
    _electricityEstimate = widget.kontrakan.estimatedElectricity;
  }

  void _updateUsage(int index) {
    setState(() {
      _selectedUsageIndex = index;
      _electricityEstimate =
          (widget.kontrakan.estimatedElectricity + _usageAddons[index]).clamp(50000, 300000);
    });
  }

  @override
  Widget build(BuildContext context) {
    final int subtotal = widget.kontrakan.monthlyPrice +
        _electricityEstimate +
        widget.kontrakan.waterFee +
        widget.kontrakan.rtTrashFee;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with clean icon & title
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.primarySubtle,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.calculate_outlined,
                  color: AppTheme.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Simulasi Biaya Total (Transparan All-in)',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Estimasi riil pengeluaran bulanan tanpa biaya tersembunyi',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppTheme.border),
          const SizedBox(height: 12),

          // Monthly Rent
          _buildRowItem(
            'Sewa Pokok Unit / bln',
            AppTheme.formatRupiah(widget.kontrakan.monthlyPrice),
            isBold: true,
          ),
          const SizedBox(height: 12),

          // Electricity Usage
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Token Listrik Mandiri (${widget.kontrakan.electricityWatt} VA)',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  Text(
                    AppTheme.formatRupiah(_electricityEstimate),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: List.generate(_usageLabels.length, (i) {
                  final isSelected = _selectedUsageIndex == i;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InkWell(
                      onTap: () => _updateUsage(i),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: isSelected ? AppTheme.primarySubtle : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isSelected ? AppTheme.primary : AppTheme.border,
                            width: 1,
                          ),
                        ),
                        child: Text(
                          _usageLabels[i],
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                            color: isSelected ? AppTheme.primary : AppTheme.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Clean Water
          _buildRowItem(
            'Air Bersih (${widget.kontrakan.waterSource.split(' ').first})',
            widget.kontrakan.waterFee == 0
                ? 'GRATIS'
                : AppTheme.formatRupiah(widget.kontrakan.waterFee),
            isFree: widget.kontrakan.waterFee == 0,
          ),
          const SizedBox(height: 12),

          // RT Trash & Security Fee
          _buildRowItem(
            'Iuran Sampah & Keamanan RT',
            AppTheme.formatRupiah(widget.kontrakan.rtTrashFee),
          ),
          const SizedBox(height: 16),

          // Total Real Estimate Box
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.border, width: 1),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Estimasi Total Riil:',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    Text(
                      '${AppTheme.formatRupiah(subtotal)} / bln',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRowItem(String label, String value, {bool isBold = false, bool isFree = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: isBold ? AppTheme.textPrimary : AppTheme.textSecondary,
            fontWeight: isBold ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isBold ? FontWeight.w600 : FontWeight.w500,
            color: isFree ? AppTheme.statusGreenText : AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }
}
