import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/kontrakan_model.dart';
import '../theme/app_theme.dart';

class ReceiptPdfGenerator {
  static Future<Uint8List> generateHoldReceipt(HoldBookingModel hold) async {
    final doc = pw.Document();
    final remainingAmount = hold.totalAmount - hold.dpAmount;
    final dateText = AppTheme.formatDateFull(hold.bookingDate);
    final durationText = hold.isSplitBill
        ? '${hold.durationMonths} Bulan (Patungan ${hold.splitWithCount} Orang)'
        : '${hold.durationMonths} Bulan (Sewa Mandiri)';

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header Banner
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(18),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#ECFDF5'),
                  border: pw.Border.all(
                    color: PdfColor.fromHex('#059669'),
                    width: 1.2,
                  ),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'KONTRAKANKITA',
                          style: pw.TextStyle(
                            fontSize: 18,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColor.fromHex('#047857'),
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Kwitansi Digital Pembayaran DP / Hold Unit',
                          style: pw.TextStyle(
                            fontSize: 11,
                            color: PdfColor.fromHex('#0F172A'),
                          ),
                        ),
                      ],
                    ),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: pw.BoxDecoration(
                        color: PdfColor.fromHex('#059669'),
                        borderRadius: pw.BorderRadius.circular(4),
                      ),
                      child: pw.Text(
                        'TERVERIFIKASI',
                        style: pw.TextStyle(
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),

              // Booking Metadata
              _buildRow('ID Booking', hold.id.toUpperCase()),
              _buildRow('Tanggal Transaksi', dateText),
              _buildRow('Status Pembayaran', hold.paymentStatus),
              pw.Divider(color: PdfColor.fromHex('#E2E8F0'), height: 24),

              // Property Details
              pw.Text(
                'Detail Unit Kontrakan',
                style: pw.TextStyle(
                  fontSize: 13,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColor.fromHex('#0F172A'),
                ),
              ),
              pw.SizedBox(height: 10),
              _buildRow('Nama Properti', hold.kontrakanTitle),
              _buildRow('Durasi & Skema', durationText),
              _buildRow('Kode PIN Keybox Digital', hold.selfCheckInCode),
              pw.Divider(color: PdfColor.fromHex('#E2E8F0'), height: 24),

              // Payment Breakdown
              pw.Text(
                'Rincian Pembayaran',
                style: pw.TextStyle(
                  fontSize: 13,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColor.fromHex('#0F172A'),
                ),
              ),
              pw.SizedBox(height: 10),
              _buildRow('Total Biaya Sewa', AppTheme.formatRupiah(hold.totalAmount)),
              _buildRow(
                'DP Pengunci Unit (24 Jam)',
                AppTheme.formatRupiah(hold.dpAmount),
              ),
              _buildRow(
                'Sisa Pelunasan saat Check-in',
                AppTheme.formatRupiah(remainingAmount),
                isBold: true,
              ),
              pw.SizedBox(height: 28),

              // Footer Note
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#F8FAFC'),
                  border: pw.Border.all(color: PdfColor.fromHex('#CBD5E1')),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Text(
                  'Kwitansi ini diterbitkan secara otomatis oleh sistem KontrakanKita sebagai bukti pembayaran DP yang sah untuk menahan unit selama 24 jam.',
                  style: pw.TextStyle(
                    fontSize: 9,
                    color: PdfColor.fromHex('#475569'),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );

    return doc.save();
  }

  static pw.Widget _buildRow(String label, String value, {bool isBold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 8),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Expanded(
            flex: 4,
            child: pw.Text(
              label,
              style: pw.TextStyle(
                fontSize: 11,
                color: PdfColor.fromHex('#64748B'),
              ),
            ),
          ),
          pw.SizedBox(width: 12),
          pw.Expanded(
            flex: 6,
            child: pw.Text(
              value,
              textAlign: pw.TextAlign.right,
              style: pw.TextStyle(
                fontSize: 11,
                fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
                color: PdfColor.fromHex('#0F172A'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
