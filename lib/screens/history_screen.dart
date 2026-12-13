import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/storage_service.dart';
import '../utils/theme.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final storage = StorageService();

    return Scaffold(
      appBar: AppBar(title: const Text('Transaction History')),
      body: AnimatedBuilder(
        animation: storage,
        builder: (context, _) {
          if (storage.transactions.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.receipt_long, size: 64, color: AppTheme.textSecondary),
                  const SizedBox(height: 16),
                  const Text(
                    'No transactions yet',
                    style: TextStyle(color: AppTheme.textSecondary, fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Your earnings and redemptions will appear here',
                    style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                  ),
                  const SizedBox(height: 24),
                  OutlinedButton.icon(
                    onPressed: () => _showSummary(context, storage),
                    icon: const Icon(Icons.bar_chart),
                    label: const Text('View wallet summary'),
                  ),
                ],
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Summary card
              _SummaryCard(storage: storage, onTap: () => _showSummary(context, storage)),
              const SizedBox(height: 20),

              // Transaction list
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'All Transactions',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                  ),
                  Text(
                    '${storage.transactions.length} total',
                    style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ...storage.transactions.map((tx) => _TxTile(tx: tx)),
            ],
          );
        },
      ),
    );
  }

  void _showSummary(BuildContext context, StorageService storage) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Wallet Summary'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _row('Current balance', '${storage.balance} pts'),
            _row('Total earned (all time)', '${storage.totalEarned} pts'),
            _row('Today', '${storage.todayEarned} pts'),
            _row('Streak', '${storage.streakCount} days'),
            _row('Level', storage.levelName),
            _row('Transactions', '${storage.transactions.length}'),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600, color: AppTheme.textPrimary, fontSize: 13)),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final StorageService storage;
  final VoidCallback onTap;
  const _SummaryCard({required this.storage, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final adsWatched = storage.transactions.where((t) => t.source == 'ad').length;
    final checkIns = storage.transactions.where((t) => t.source == 'checkin').length;
    final redemptions = storage.transactions.where((t) => t.source == 'redeem').length;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Quick Stats',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _stat(Icons.play_circle, adsWatched, 'Ads'),
                _stat(Icons.calendar_today, checkIns, 'Check-ins'),
                _stat(Icons.redeem, redemptions, 'Redemptions'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(IconData icon, int value, String label) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: AppTheme.primary, size: 22),
          const SizedBox(height: 6),
          Text(
            '$value',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _TxTile extends StatelessWidget {
  final Transaction tx;
  const _TxTile({required this.tx});

  @override
  Widget build(BuildContext context) {
    final isCredit = tx.amount > 0;
    final iconData = _iconForSource(tx.source);
    final color = _colorForSource(tx.source);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(iconData, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.description,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.textPrimary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  DateFormat('dd MMM yyyy, HH:mm').format(tx.timestamp),
                  style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
          Text(
            '${isCredit ? '+' : ''}${tx.amount}',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: isCredit ? AppTheme.success : AppTheme.error,
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconForSource(String source) {
    switch (source) {
      case 'ad':
        return Icons.play_circle;
      case 'checkin':
        return Icons.calendar_today;
      case 'redeem':
        return Icons.redeem;
      case 'mission':
        return Icons.emoji_events;
      case 'bonus':
        return Icons.card_giftcard;
      default:
        return Icons.circle;
    }
  }

  Color _colorForSource(String source) {
    switch (source) {
      case 'ad':
        return AppTheme.primary;
      case 'checkin':
        return AppTheme.warning;
      case 'redeem':
        return AppTheme.error;
      case 'mission':
        return const Color(0xFFFFD700);
      case 'bonus':
        return const Color(0xFFFFD700);
      default:
        return AppTheme.textSecondary;
    }
  }
}
