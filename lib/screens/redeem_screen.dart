import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/storage_service.dart';
import '../utils/theme.dart';

class RedeemScreen extends StatelessWidget {
  const RedeemScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final storage = StorageService();

    final catalog = [
      _Voucher(name: 'Amazon Pay ₹30', cost: 3000, icon: Icons.shopping_bag, color: 0xFFFF9900),
      _Voucher(name: 'Amazon Pay ₹50', cost: 5000, icon: Icons.shopping_bag, color: 0xFFFF9900),
      _Voucher(name: 'Amazon Pay ₹100', cost: 10000, icon: Icons.shopping_bag, color: 0xFFFF9900),
      _Voucher(name: 'Flipkart ₹50', cost: 5000, icon: Icons.shopping_cart, color: 0xFF2874F0),
      _Voucher(name: 'Flipkart ₹100', cost: 10000, icon: Icons.shopping_cart, color: 0xFF2874F0),
      _Voucher(name: 'Flipkart ₹250', cost: 25000, icon: Icons.shopping_cart, color: 0xFF2874F0),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Redeem Points')),
      body: AnimatedBuilder(
        animation: storage,
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Balance banner
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.account_balance_wallet, color: AppTheme.primary, size: 28),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Available balance', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                          Text(
                            '${storage.balance} points',
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '~ ${storage.balanceInRupees.toStringAsFixed(2)}',
                      style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              const Text(
                'Voucher Catalog',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 4),
              const Text(
                '100 points = ₹1 (virtual only in this version)',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 16),

              ...catalog.map((v) => _VoucherTile(
                    voucher: v,
                    balance: storage.balance,
                    onRedeem: () => _confirmRedeem(context, v, storage),
                  )),

              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.warning.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.warning.withOpacity(0.3)),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.warning_amber, color: AppTheme.warning, size: 18),
                        SizedBox(width: 8),
                        Text(
                          'Testing mode notice',
                          style: TextStyle(fontWeight: FontWeight.w600, color: AppTheme.warning),
                        ),
                      ],
                    ),
                    SizedBox(height: 8),
                    Text(
                      'In this no-money version, "redeem" just deducts points and records a transaction. No real voucher is sent. In production, this would trigger a server-side call to a voucher API (Xoxoday / Woohoo) and deliver the code in-app after manual review for first-time users.',
                      style: TextStyle(fontSize: 12, color: AppTheme.textSecondary, height: 1.5),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmRedeem(BuildContext context, _Voucher v, StorageService storage) {
    if (!storage.canRedeem(v.cost)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Need ${v.cost - storage.balance} more points'),
          backgroundColor: AppTheme.error,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Confirm redemption'),
        content: Text(
          'Redeem ${v.name} for ${v.cost} points?\n\nYou will have ${storage.balance - v.cost} points left.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              HapticFeedback.mediumImpact();
              storage.redeem(v.cost, v.name);
              _showSuccess(context, v);
            },
            child: const Text('Redeem'),
          ),
        ],
      ),
    );
  }

  void _showSuccess(BuildContext context, _Voucher v) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${v.name} redeemed (test - no real voucher sent)'),
        backgroundColor: AppTheme.success,
        duration: const Duration(seconds: 3),
      ),
    );
  }
}

class _Voucher {
  final String name;
  final int cost;
  final IconData icon;
  final int color;
  _Voucher({required this.name, required this.cost, required this.icon, required this.color});
}

class _VoucherTile extends StatelessWidget {
  final _Voucher voucher;
  final int balance;
  final VoidCallback onRedeem;
  const _VoucherTile({
    required this.voucher,
    required this.balance,
    required this.onRedeem,
  });

  @override
  Widget build(BuildContext context) {
    final canAfford = balance >= voucher.cost;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Color(voucher.color).withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(voucher.icon, color: Color(voucher.color), size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  voucher.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
                Text(
                  '${voucher.cost} points',
                  style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: canAfford ? onRedeem : null,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              minimumSize: Size.zero,
            ),
            child: Text(canAfford ? 'Redeem' : 'Locked'),
          ),
        ],
      ),
    );
  }
}
