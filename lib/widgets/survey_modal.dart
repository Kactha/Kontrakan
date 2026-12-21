import 'package:flutter/material.dart';
import '../models/kontrakan_model.dart';
import '../data/mock_data.dart';
import '../theme/app_theme.dart';

class SurveyModal extends StatefulWidget {
  final KontrakanModel kontrakan;
  final VoidCallback onSurveyScheduled;

  const SurveyModal({
    super.key,
    required this.kontrakan,
    required this.onSurveyScheduled,
  });

  static Future<void> show(
    BuildContext context, {
    required KontrakanModel kontrakan,
    required VoidCallback onSurveyScheduled,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => SurveyModal(
        kontrakan: kontrakan,
        onSurveyScheduled: onSurveyScheduled,
      ),
    );
  }

  @override
  State<SurveyModal> createState() => _SurveyModalState();
}

class _SurveyModalState extends State<SurveyModal> {
  int _selectedDayOffset = 1; // 0: Hari ini, 1: Besok, 2: Lusa
  int _selectedTimeIndex = 1;
  int _selectedSurveyTypeIndex = 0; // 0: Tatap Muka, 1: Self-Survey Keybox
  final TextEditingController _notesController = TextEditingController();

  final List<String> _surveyTypes = [
    'Tatap Muka Langsung dengan Pemilik',
    'Self-Survey Mandiri (Akses Keybox Digital)',
  ];

  final List<String> _timeSlots = [
    '09:00 - 10:30 WIB (Pagi)',
    '13:30 - 15:00 WIB (Siang)',
    '16:30 - 18:00 WIB (Sore)',
    '19:00 - 20:30 WIB (Malam)',
  ];

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  DateTime get _chosenDate =>
      DateTime.now().add(Duration(days: _selectedDayOffset));

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        top: 16,
        left: 16,
        right: 16,
      ),
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.primarySubtle,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.calendar_month_outlined,
                    color: AppTheme.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Jadwalkan Survei (Gratis)',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.kontrakan.title,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1, color: AppTheme.border),
            const SizedBox(height: 12),

            // Pilihan Hari Kunjungan
            const Text(
              'Pilih Hari Kunjungan',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _buildDayChip(0, 'Hari Ini', DateTime.now()),
                const SizedBox(width: 8),
                _buildDayChip(
                  1,
                  'Besok',
                  DateTime.now().add(const Duration(days: 1)),
                ),
                const SizedBox(width: 8),
                _buildDayChip(
                  2,
                  'Lusa',
                  DateTime.now().add(const Duration(days: 2)),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Pilihan Jam Survei
            const Text(
              'Pilih Jam Survei',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(_timeSlots.length, (i) {
                final isSelected = _selectedTimeIndex == i;
                return InkWell(
                  onTap: () => setState(() => _selectedTimeIndex = i),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppTheme.primarySubtle
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isSelected ? AppTheme.primary : AppTheme.border,
                        width: 1,
                      ),
                    ),
                    child: Text(
                      _timeSlots[i],
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: isSelected
                            ? AppTheme.primary
                            : AppTheme.textPrimary,
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 16),

            // Metode Survei (Clean selectable cards)
            const Text(
              'Metode Survei',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Column(
              children: [
                _buildMethodOption(
                  0,
                  'Tatap Muka dengan Pemilik',
                  'Didampingi ${widget.kontrakan.ownerName} saat mengecek unit',
                  Icons.person_outline,
                ),
                const SizedBox(height: 8),
                _buildMethodOption(
                  1,
                  'Self-Survey Mandiri (Keybox PIN)',
                  'Kunci ada di kotak gembok/titip warung depan gang',
                  Icons.key_outlined,
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Catatan
            const Text(
              'Catatan untuk Pemilik (Opsional)',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _notesController,
              style: const TextStyle(fontSize: 13),
              decoration: const InputDecoration(
                hintText:
                    'Misal: Mau tes semprotan air jetpump atau sinyal HP...',
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Submit Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.check_circle_outline, size: 18),
                label: const Text('Konfirmasi Jadwal Survei (Gratis)'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  final buyer = MockData.currentSession;
                  final newSurvey = SurveyBookingModel(
                    id: 'srv-${DateTime.now().millisecondsSinceEpoch}',
                    kontrakanId: widget.kontrakan.id,
                    kontrakanTitle: widget.kontrakan.title,
                    gangName: widget.kontrakan.gangName,
                    surveyDate: _chosenDate,
                    timeSlot: _timeSlots[_selectedTimeIndex],
                    notes: _notesController.text.isEmpty
                        ? 'Tidak ada catatan khusus'
                        : _notesController.text,
                    surveyType: _surveyTypes[_selectedSurveyTypeIndex],
                    status: MockData.ownerSettings.autoApproveSurvey
                        ? 'Disetujui Pemilik'
                        : 'Menunggu Konfirmasi',
                    ownerPhone: widget.kontrakan.ownerPhone,
                    buyerName: buyer?.name ?? 'Calon Penyewa',
                    buyerPhone: buyer?.phone ?? '081234567890',
                  );

                  MockData.mySurveys.insert(0, newSurvey);
                  MockData.notifyChanged();
                  widget.onSurveyScheduled();
                  Navigator.pop(context);

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: AppTheme.textPrimary,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      content: Row(
                        children: [
                          const Icon(
                            Icons.check_circle,
                            color: AppTheme.statusGreenText,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Survei berhasil dijadwalkan (${AppTheme.formatDate(_chosenDate)}). Cek tab "Jadwal Saya"!',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMethodOption(
    int index,
    String title,
    String subtitle,
    IconData icon,
  ) {
    final isSelected = _selectedSurveyTypeIndex == index;
    return InkWell(
      onTap: () => setState(() => _selectedSurveyTypeIndex = index),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primarySubtle : AppTheme.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? AppTheme.primary : AppTheme.border,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              size: 16,
              color: isSelected ? AppTheme.primary : AppTheme.textMuted,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? AppTheme.primaryDark
                          : AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDayChip(int offset, String title, DateTime date) {
    final isSelected = _selectedDayOffset == offset;
    final dateStr = AppTheme.formatDate(date);

    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _selectedDayOffset = offset),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? AppTheme.primarySubtle
                : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? AppTheme.primary : AppTheme.border,
              width: 1,
            ),
          ),
          child: Column(
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: isSelected ? AppTheme.primary : AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                dateStr,
                style: TextStyle(
                  fontSize: 11,
                  color: isSelected ? AppTheme.primary : AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
