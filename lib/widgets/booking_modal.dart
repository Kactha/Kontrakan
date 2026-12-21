import 'dart:math';
import 'package:flutter/material.dart';
import '../models/kontrakan_model.dart';
import '../data/mock_data.dart';
import '../services/midtrans_service.dart';
import '../theme/app_theme.dart';
import 'midtrans_checkout_dialog.dart';

class BookingModal extends StatefulWidget {
  final KontrakanModel kontrakan;
  final VoidCallback onBooked;

  const BookingModal({
    super.key,
    required this.kontrakan,
    required this.onBooked,
  });

  static Future<void> show(
    BuildContext context, {
    required KontrakanModel kontrakan,
    required VoidCallback onBooked,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => BookingModal(
        kontrakan: kontrakan,
        onBooked: onBooked,
      ),
    );
  }

  @override
  State<BookingModal> createState() => _BookingModalState();
}

class _BookingModalState extends State<BookingModal> {
  int _durationMonths = 1; // 1, 3, 6, 12
  int _selectedPaymentMethod = 0; // 0: Midtrans Snap, 1: Simulasi Instan
  bool _isCreatingPayment = false;

  final List<int> _durations = [1, 3, 6, 12];

  int get _dpAmount => 250000; // DP Pengunci Unit (Tahan 24 Jam)
  int get _totalRent => widget.kontrakan.monthlyPrice * _durationMonths;

  void _completeHoldBooking({String? orderId}) {
    final randomPin = 'PIN-${1000 + Random().nextInt(9000)}';
    final newHold = HoldBookingModel(
      id: orderId ?? 'hld-${DateTime.now().millisecondsSinceEpoch}',
      kontrakanId: widget.kontrakan.id,
      kontrakanTitle: widget.kontrakan.title,
      durationMonths: _durationMonths,
      totalAmount: _totalRent,
      dpAmount: _dpAmount,
      bookingDate: DateTime.now(),
      holdExpiresAt: DateTime.now().add(const Duration(hours: 24)),
      isSplitBill: false,
      splitWithCount: 1,
      paymentStatus: orderId != null
          ? 'DP Lunas via Midtrans (Unit Dikunci 24 Jam)'
          : 'DP Terverifikasi (Unit Dikunci 24 Jam)',
      selfCheckInCode: randomPin,
    );

    MockData.myHolds.insert(0, newHold);
    MockData.notifyChanged();
    widget.onBooked();
    Navigator.pop(context);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        title: const Row(
          children: [
            Icon(Icons.check_circle_rounded, color: AppTheme.primary, size: 24),
            SizedBox(width: 8),
            Text(
              'Unit Berhasil Dikunci',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Unit "${widget.kontrakan.title}" telah ditahan selama 24 jam khusus untuk Anda.',
              style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.primarySubtle,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.primaryBorder, width: 1),
              ),
              child: Column(
                children: [
                  const Text(
                    'KODE PIN AKSES KEYBOX:',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    randomPin,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primaryDark,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Gunakan kode ini pada kotak kunci di samping pintu kontrakan.',
                    style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Selesai'),
          ),
        ],
      ),
    );
  }

  Future<void> _handlePayPressed() async {
    if (_selectedPaymentMethod == 1) {
      _completeHoldBooking();
      return;
    }

    setState(() => _isCreatingPayment = true);
    final session = MockData.currentSession;
    final tx = await MidtransService.createTransaction(
      kontrakanId: widget.kontrakan.id,
      kontrakanTitle: widget.kontrakan.title,
      amount: _dpAmount,
      paymentKind: 'dp',
      durationMonths: _durationMonths,
      isSplitBill: false,
      splitWithCount: 1,
      userId: session?.id,
      customerName: session?.name,
      customerEmail: session?.email,
      customerPhone: session?.phone,
    );
    if (!mounted) return;
    setState(() => _isCreatingPayment = false);

    if (!tx.isSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tx.missingServerKey
                ? 'MIDTRANS_SERVER_KEY belum diisi di Supabase Secrets. Kamu bisa pakai metode "Simulasi Instan" sementara atau isi Server Key Midtrans dulu.'
                : (tx.error ?? 'Gagal memulai pembayaran Midtrans.'),
          ),
          duration: const Duration(seconds: 4),
        ),
      );
      return;
    }

    final paid = await MidtransCheckoutDialog.show(
      context,
      orderId: tx.orderId!,
      redirectUrl: tx.redirectUrl!,
      amount: _dpAmount,
      title: 'DP Kunci Unit - ${widget.kontrakan.title}',
      isSandbox: tx.isSandbox,
    );
    if (!mounted) return;
    if (paid) {
      _completeHoldBooking(orderId: tx.orderId);
    }
  }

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

            // Header (Clean, minimal)
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.primarySubtle,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.lock_clock_outlined,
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
                        'Tahan Unit 24 Jam',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Kunci unit agar tidak diserobot calon penyewa lain',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Guarantee Notice Banner (Pastel subtle, 1px border)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.statusGreenBg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.statusGreenBorder, width: 1),
              ),
              child: const Row(
                children: [
                  Icon(Icons.shield_outlined, size: 16, color: AppTheme.statusGreenText),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Garansi DP 100% kembali jika kondisi fisik unit tidak sesuai foto saat survei.',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppTheme.statusGreenText,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Durasi Masa Sewa
            const Text(
              'Durasi Masa Sewa',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: _durations.map((d) {
                final isSelected = _durationMonths == d;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: InkWell(
                      onTap: () => setState(() => _durationMonths = d),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: isSelected ? AppTheme.primarySubtle : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isSelected ? AppTheme.primary : AppTheme.border,
                            width: 1,
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(
                              '$d Bulan',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                                color: isSelected ? AppTheme.primary : AppTheme.textPrimary,
                              ),
                            ),
                            if (d == 12)
                              const Text(
                                'Hemat 10%',
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFFB45309),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Metode Pembayaran (Clean modern selection cards instead of deprecated radio buttons)
            const Text(
              'Metode Pembayaran DP',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _selectedPaymentMethod = 0),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: _selectedPaymentMethod == 0 ? AppTheme.primarySubtle : AppTheme.surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: _selectedPaymentMethod == 0 ? AppTheme.primary : AppTheme.border,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _selectedPaymentMethod == 0
                                ? Icons.radio_button_checked
                                : Icons.radio_button_off,
                            size: 16,
                            color: _selectedPaymentMethod == 0 ? AppTheme.primary : AppTheme.textMuted,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Midtrans Snap',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  'QRIS, VA, GoPay, Kartu',
                                  style: TextStyle(fontSize: 10, color: AppTheme.textSecondary),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _selectedPaymentMethod = 1),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: _selectedPaymentMethod == 1 ? AppTheme.primarySubtle : AppTheme.surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: _selectedPaymentMethod == 1 ? AppTheme.primary : AppTheme.border,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _selectedPaymentMethod == 1
                                ? Icons.radio_button_checked
                                : Icons.radio_button_off,
                            size: 16,
                            color: _selectedPaymentMethod == 1 ? AppTheme.primary : AppTheme.textMuted,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Simulasi Instan',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  'Mode demo tanpa gateway',
                                  style: TextStyle(fontSize: 10, color: AppTheme.textSecondary),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Rincian Pembayaran
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.border, width: 1),
              ),
              child: Column(
                children: [
                  _summaryRow(
                    'Total Sewa ($_durationMonths Bulan)',
                    AppTheme.formatRupiah(_totalRent),
                  ),
                  const SizedBox(height: 6),
                  _summaryRow(
                    'DP Kunci Unit 24 Jam',
                    AppTheme.formatRupiah(_dpAmount),
                    isHighlight: true,
                  ),
                  const SizedBox(height: 6),
                  _summaryRow(
                    'Pelunasan saat Terima Kunci',
                    AppTheme.formatRupiah(_totalRent - _dpAmount),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Submit Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: _isCreatingPayment
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Icon(
                        _selectedPaymentMethod == 0
                            ? Icons.payment_rounded
                            : Icons.lock_outline,
                        size: 18,
                      ),
                label: Text(
                  _isCreatingPayment
                      ? 'Menyiapkan Midtrans...'
                      : _selectedPaymentMethod == 0
                      ? 'Bayar via Midtrans (${AppTheme.formatRupiah(_dpAmount)})'
                      : 'Bayar DP & Kunci Unit (${AppTheme.formatRupiah(_dpAmount)})',
                ),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _isCreatingPayment ? null : _handlePayPressed,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value,
      {bool isBold = false, bool isHighlight = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: isHighlight ? AppTheme.textPrimary : AppTheme.textSecondary,
            fontWeight: isBold || isHighlight ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isBold || isHighlight ? FontWeight.w600 : FontWeight.w500,
            color: isHighlight ? AppTheme.primary : AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }
}
