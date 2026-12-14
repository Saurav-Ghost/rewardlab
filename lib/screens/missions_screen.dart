import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../services/storage_service.dart';
import '../utils/theme.dart';

class MissionsScreen extends StatelessWidget {
  const MissionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final storage = StorageService();

    return Scaffold(
      appBar: AppBar(title: const Text('Missions & Levels')),
      body: AnimatedBuilder(
        animation: storage,
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Security warning banner
              if (storage.isFrozen) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.error.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.error.withOpacity(0.5)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.security, color: AppTheme.error, size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Account Frozen',
                              style: TextStyle(color: AppTheme.error, fontWeight: FontWeight.w700, fontSize: 14),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              storage.freezeReason,
                              style: const TextStyle(color: AppTheme.error, fontSize: 12),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Tap "Reset all data" below to clear.',
                              style: TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              // Current level banner
              _CurrentLevelCard(storage: storage),
              const SizedBox(height: 20),

              // Tier benefits
              const Text(
                'Tier Benefits',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 4),
              const Text(
                'Tier benefits unlock as you earn more points',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 16),

              _TierCard(
                name: 'Bronze',
                threshold: '0 - 499 pts',
                color: 0xFFCD7F32,
                multiplier: '1.0x',
                benefits: ['Standard earning rate', '10 pts per ad', 'Daily check-in bonus'],
                isCurrent: storage.levelName == 'Bronze',
                isUnlocked: storage.totalEarned >= 0,
              ),
              _TierCard(
                name: 'Silver',
                threshold: '500 - 1,999 pts',
                color: 0xFFC0C0C0,
                multiplier: '',
                benefits: ['Priority redemption queue', 'Exclusive missions', 'Higher daily limits (coming soon)'],
                isCurrent: storage.levelName == 'Silver',
                isUnlocked: storage.totalEarned >= 500,
              ),
              _TierCard(
                name: 'Gold',
                threshold: '2,000+ pts',
                color: 0xFFFFD700,
                multiplier: '',
                benefits: ['Instant redemption', 'VIP support channel', 'Max earning rate (coming soon)'],
                isCurrent: storage.levelName == 'Gold',
                isUnlocked: storage.totalEarned >= 2000,
              ),
              const SizedBox(height: 24),

              // Daily missions
              const Text(
                'Daily Missions',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 12),
              _MissionRow(
                title: 'Watch 5 ads',
                progress: storage.adsWatchedToday.clamp(0, 5),
                target: 5,
                reward: 10,
                isClaimed: storage.wasMissionRewarded('ad5'),
              ),
              _MissionRow(
                title: 'Watch 15 ads',
                progress: storage.adsWatchedToday.clamp(0, 15),
                target: 15,
                reward: 20,
                isClaimed: storage.wasMissionRewarded('ad15'),
              ),
              _MissionRow(
                title: 'Watch 30 ads (max)',
                progress: storage.adsWatchedToday.clamp(0, 30),
                target: 30,
                reward: 50,
                isClaimed: storage.wasMissionRewarded('ad30'),
              ),
              _MissionRow(
                title: 'Daily check-in',
                progress: storage.canCheckIn ? 0 : 1,
                target: 1,
                reward: 10,
                isClaimed: !storage.canCheckIn,
              ),
              const SizedBox(height: 24),

              // Account and testing tools
              const Text(
                'Account & Testing',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    final stats = '''RewardLab Stats
User: ${storage.username}
Balance: ${storage.balance} pts (${storage.balanceInRupees.toStringAsFixed(2)})
Today: ${storage.todayEarned} pts earned
Ads: ${storage.adsWatchedToday}/30 today
Streak: ${storage.streakCount} days
Level: ${storage.levelName}
Total earned: ${storage.totalEarned} pts
Redemptions: ${storage.transactions.where((t) => t.source == 'redeem').length}
Transactions: ${storage.transactions.length}
Frozen: ${storage.isFrozen ? 'YES' : 'No'}''';
                    Share.share(stats, subject: 'RewardLab Stats - ${storage.username}');
                  },
                  icon: const Icon(Icons.share),
                  label: const Text('Share My Stats'),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _confirmLogout(context, storage),
                  icon: const Icon(Icons.logout, color: AppTheme.textSecondary),
                  label: Text('Logout (${storage.username})', style: const TextStyle(color: AppTheme.textSecondary)),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _confirmReset(context, storage),
                  icon: const Icon(Icons.restart_alt, color: AppTheme.error),
                  label: const Text('Reset all data (testing)', style: TextStyle(color: AppTheme.error)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppTheme.error),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'RewardLab v0.9 - CYBER EDITION',
                style: TextStyle(fontSize: 11, color: AppTheme.primary, letterSpacing: 1),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                'Account ${storage.accountCount} of ${storage.maxAccounts} on this device',
                style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary),
                textAlign: TextAlign.center,
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmLogout(BuildContext context, StorageService storage) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Logout?'),
        content: const Text(
          'Your balance, streak and history are saved on this phone. You can log back in with the same username to continue, or use a different name to start fresh.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              storage.logout();
            },
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }

  void _confirmReset(BuildContext context, StorageService storage) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Reset all data?'),
        content: const Text(
          'This will erase your balance, streak, level and all transactions. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              storage.resetAll();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('All data reset'),
                  backgroundColor: AppTheme.warning,
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }
}

class _CurrentLevelCard extends StatelessWidget {
  final StorageService storage;
  const _CurrentLevelCard({required this.storage});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(storage.levelColor), Color(storage.levelColor).withOpacity(0.7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.25),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'CURRENT LEVEL',
                  style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600),
                ),
              ),
              const Spacer(),
              const Icon(Icons.emoji_events, color: Colors.white, size: 28),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            storage.levelName,
            style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Colors.white),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: storage.levelProgress,
              minHeight: 10,
              backgroundColor: Colors.white.withOpacity(0.3),
              valueColor: const AlwaysStoppedAnimation(Colors.white),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Next: ${storage.nextLevel}',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _TierCard extends StatelessWidget {
  final String name;
  final String threshold;
  final int color;
  final String multiplier;
  final List<String> benefits;
  final bool isCurrent;
  final bool isUnlocked;
  const _TierCard({
    required this.name,
    required this.threshold,
    required this.color,
    required this.multiplier,
    required this.benefits,
    required this.isCurrent,
    required this.isUnlocked,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isCurrent ? Color(color) : AppTheme.surfaceLight,
          width: isCurrent ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: isUnlocked ? Color(color) : AppTheme.surfaceLight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              isUnlocked ? Icons.emoji_events : Icons.lock,
              color: isUnlocked ? Colors.white : AppTheme.textSecondary,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (isCurrent)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Color(color).withOpacity(0.2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'CURRENT',
                          style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Color(color)),
                        ),
                      ),
                    const Spacer(),
                    if (multiplier.isNotEmpty)
                      Text(
                        multiplier,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.primary),
                      ),
                  ],
                ),
                Text(
                  threshold,
                  style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 8),
                ...benefits.map((b) => Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Row(
                        children: [
                          const Icon(Icons.check, size: 14, color: AppTheme.success),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              b,
                              style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                            ),
                          ),
                        ],
                      ),
                    )),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MissionRow extends StatelessWidget {
  final String title;
  final int progress;
  final int target;
  final int reward;
  final bool isClaimed;
  const _MissionRow({
    required this.title,
    required this.progress,
    required this.target,
    required this.reward,
    this.isClaimed = false,
  });

  @override
  Widget build(BuildContext context) {
    final isComplete = progress >= target;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.textPrimary),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: target > 0 ? (progress / target).clamp(0.0, 1.0) : 0,
                    minHeight: 6,
                    backgroundColor: AppTheme.surfaceLight,
                    valueColor: AlwaysStoppedAnimation(
                      isComplete ? AppTheme.success : AppTheme.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$progress / $target',
                  style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: isClaimed ? AppTheme.success.withOpacity(0.15) : (isComplete ? AppTheme.warning.withOpacity(0.15) : AppTheme.surfaceLight),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isClaimed ? Icons.check_circle : (isComplete ? Icons.hourglass_top : Icons.card_giftcard),
                  size: 14,
                  color: isClaimed ? AppTheme.success : (isComplete ? AppTheme.warning : AppTheme.textSecondary),
                ),
                const SizedBox(width: 4),
                Text(
                  isClaimed ? 'CLAIMED' : '+$reward',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isClaimed ? AppTheme.success : (isComplete ? AppTheme.warning : AppTheme.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
