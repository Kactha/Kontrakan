import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/supabase_config.dart';

class MidtransTransactionResult {
  final String? orderId;
  final String? token;
  final String? redirectUrl;
  final bool isSandbox;
  final String? error;
  final bool missingServerKey;

  const MidtransTransactionResult({
    this.orderId,
    this.token,
    this.redirectUrl,
    this.isSandbox = true,
    this.error,
    this.missingServerKey = false,
  });

  bool get isSuccess =>
      error == null &&
      (redirectUrl?.isNotEmpty ?? false) &&
      (orderId?.isNotEmpty ?? false);
}

class MidtransStatusResult {
  final String orderId;
  final String transactionStatus;
  final String? paymentType;
  final bool isPaid;
  final String? error;

  const MidtransStatusResult({
    required this.orderId,
    required this.transactionStatus,
    this.paymentType,
    required this.isPaid,
    this.error,
  });
}

class MidtransService {
  static Map<String, String> _headers() {
    final token = (SupabaseConfig.accessToken?.isNotEmpty ?? false)
        ? SupabaseConfig.accessToken!
        : SupabaseConfig.anonKey;
    return {
      'apikey': SupabaseConfig.anonKey,
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };
  }

  /// Calls the Supabase Edge Function `midtrans-create-transaction` to generate
  /// a Midtrans Snap token & redirect URL securely (Server Key stays server-side).
  static Future<MidtransTransactionResult> createTransaction({
    required String kontrakanId,
    required String kontrakanTitle,
    required int amount,
    required String paymentKind, // 'dp' | 'pelunasan'
    int durationMonths = 1,
    bool isSplitBill = false,
    int splitWithCount = 1,
    String? userId,
    String? customerName,
    String? customerEmail,
    String? customerPhone,
  }) async {
    if (!SupabaseConfig.isConfigured) {
      return const MidtransTransactionResult(
        error: 'Supabase belum dikonfigurasi.',
      );
    }

    try {
      final uri = Uri.parse(
        '${SupabaseConfig.url}/functions/v1/midtrans-create-transaction',
      );
      final res = await http
          .post(
            uri,
            headers: _headers(),
            body: jsonEncode({
              'kontrakan_id': kontrakanId,
              'kontrakan_title': kontrakanTitle,
              'amount': amount,
              'payment_kind': paymentKind,
              'duration_months': durationMonths,
              'is_split_bill': isSplitBill,
              'split_with_count': splitWithCount,
              'user_id': userId,
              'customer_name': customerName,
              'customer_email': customerEmail,
              'customer_phone': customerPhone,
            }),
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 503 && data['code'] == 'MISSING_MIDTRANS_KEY') {
        return MidtransTransactionResult(
          error: (data['error'] ?? 'MIDTRANS_SERVER_KEY belum diatur.').toString(),
          missingServerKey: true,
        );
      }
      if (res.statusCode >= 400) {
        return MidtransTransactionResult(
          error: (data['error'] ?? 'Gagal membuat transaksi Midtrans (${res.statusCode}).')
              .toString(),
        );
      }

      return MidtransTransactionResult(
        orderId: data['order_id']?.toString(),
        token: data['token']?.toString(),
        redirectUrl: data['redirect_url']?.toString(),
        isSandbox: (data['is_sandbox'] as bool?) ?? true,
      );
    } catch (e) {
      return MidtransTransactionResult(
        error: 'Gagal menghubungi server Midtrans: $e',
      );
    }
  }

  /// Checks the live payment status of [orderId] via `midtrans-check-status`.
  static Future<MidtransStatusResult> checkStatus(String orderId) async {
    if (!SupabaseConfig.isConfigured) {
      return MidtransStatusResult(
        orderId: orderId,
        transactionStatus: 'error',
        isPaid: false,
        error: 'Supabase belum dikonfigurasi.',
      );
    }

    try {
      final uri = Uri.parse(
        '${SupabaseConfig.url}/functions/v1/midtrans-check-status',
      );
      final res = await http
          .post(
            uri,
            headers: _headers(),
            body: jsonEncode({'order_id': orderId}),
          )
          .timeout(const Duration(seconds: 12));

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode >= 400) {
        return MidtransStatusResult(
          orderId: orderId,
          transactionStatus: 'error',
          isPaid: false,
          error: (data['error'] ?? 'Gagal memeriksa status Midtrans.').toString(),
        );
      }

      return MidtransStatusResult(
        orderId: orderId,
        transactionStatus: (data['transaction_status'] ?? 'pending').toString(),
        paymentType: data['payment_type']?.toString(),
        isPaid: (data['is_paid'] as bool?) ?? false,
      );
    } catch (e) {
      return MidtransStatusResult(
        orderId: orderId,
        transactionStatus: 'error',
        isPaid: false,
        error: 'Gagal mengecek status pembayaran: $e',
      );
    }
  }
}
