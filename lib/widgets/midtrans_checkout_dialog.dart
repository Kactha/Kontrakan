import 'dart:async';
import 'package:flutter/material.dart';
import '../services/midtrans_service.dart';
import '../theme/app_theme.dart';
import '../utils/web_actions.dart';

/// Displays a Midtrans Snap checkout & live verification dialog.
/// Returns `true` when Midtrans confirms the payment is settled/captured.
class MidtransCheckoutDialog extends StatefulWidget {
  final String orderId;
  final String redirectUrl;
  final int amount;
  final String title;
  final bool isSandbox;

  const MidtransCheckoutDialog({
    super.key,
    required this.orderId,
    required this.redirectUrl,
    required this.amount,
    required this.title,
    required this.isSandbox,
  });

  static Future<bool> show(
    BuildContext context, {
    required String orderId,
    required String redirectUrl,
    required int amount,
    required String title,
    required bool isSandbox,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => MidtransCheckoutDialog(
        orderId: orderId,
        redirectUrl: redirectUrl,
        amount: amount,
        title: title,
        isSandbox: isSandbox,
      ),
    );
    return result ?? false;
  }

  @override
  State<MidtransCheckoutDialog> createState() => _MidtransCheckoutDialogState();
}

class _MidtransCheckoutDialogState extends State<MidtransCheckoutDialog> {
  Timer? _pollTimer;
  bool _checking = false;
  String _statusText = 'Menunggu pembayaran di Midtrans...';
  String _rawStatus = 'pending';

  @override
  void initState() {
    super.initState();
    openExternalUrl(widget.redirectUrl);
    _pollTimer = Timer.periodic(
      const Duration(seconds: 4),
      (_) => _checkStatus(silent: true),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkStatus({bool silent = false}) async {
    if (_checking) return;
    if (!silent) {
      setState(() {
        _checking = true;
        _statusText = 'Memeriksa status ke Midtrans...';
      });
    } else {
      _checking = true;
    }

    final res = await MidtransService.checkStatus(widget.orderId);
    if (!mounted) return;

    _checking = false;
    if (res.isPaid) {
      _pollTimer?.cancel();
      Navigator.pop(context, true);
      return;
    }

    setState(() {
      _rawStatus = res.transactionStatus;
      if (res.error != null) {
        _statusText = res.error!;
      } else if (res.transactionStatus == 'pending') {
        _statusText = 'Menunggu pembayaran diselesaikan di halaman Midtrans...';
      } else if (res.transactionStatus == 'expire' ||
          res.transactionStatus == 'cancel' ||
          res.transactionStatus == 'deny') {
        _statusText =
            'Transaksi ${res.transactionStatus}. Silakan buat ulang pembayaran.';
      } else {
        _statusText = 'Status Midtrans: ${res.transactionStatus}';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isFailed = _rawStatus == 'expire' ||
        _rawStatus == 'cancel' ||
        _rawStatus == 'deny';

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppTheme.primarySubtle,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.payment_rounded,
              color: AppTheme.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pembayaran Midtrans',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                Text(
                  widget.isSandbox ? 'Mode Sandbox (Uji Coba)' : 'Mode Live',
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Order ID: ${widget.orderId}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Total: ${AppTheme.formatRupiah(widget.amount)}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isFailed ? AppTheme.statusRedBg : AppTheme.statusAmberBg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isFailed
                    ? AppTheme.statusRedBorder
                    : AppTheme.statusAmberBorder,
              ),
            ),
            child: Row(
              children: [
                if (_checking)
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  Icon(
                    isFailed
                        ? Icons.error_outline
                        : Icons.hourglass_top_rounded,
                    size: 16,
                    color: isFailed
                        ? AppTheme.statusRedText
                        : AppTheme.statusAmberText,
                  ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _statusText,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: isFailed
                          ? AppTheme.statusRedText
                          : AppTheme.statusAmberText,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.open_in_new_rounded, size: 15),
              label: const Text(
                'Buka Halaman Pembayaran Midtrans',
                style: TextStyle(fontSize: 12),
              ),
              onPressed: () => openExternalUrl(widget.redirectUrl),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        ElevatedButton.icon(
          icon: const Icon(Icons.verified_outlined, size: 16),
          label: const Text('Cek Status'),
          onPressed: _checking ? null : () => _checkStatus(silent: false),
        ),
      ],
    );
  }
}
