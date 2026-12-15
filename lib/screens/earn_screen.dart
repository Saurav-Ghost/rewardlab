import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/storage_service.dart';
import '../services/ad_service.dart';
import '../utils/theme.dart';

class EarnScreen extends StatefulWidget {
  const EarnScreen({super.key});

  @override
  State<EarnScreen> createState() => _EarnScreenState();
}

class _EarnScreenState extends State<EarnScreen> {
  final _storage = StorageService();
  final _adService = AdService();
  bool _watchingAd = false;
  String _adStatus = '';

  Future<void> _watchAd() async {
    if (!_storage.canWatchAd || _watchingAd) return;
    if (_storage.isFrozen) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Earning is frozen due to suspicious activity. Use Reset in Missions tab to clear.'),
          backgroundColor: AppTheme.error,
          duration: Duration(seconds: 4),
        ),
      );
      return;
    }

    setState(() {
      _watchingAd = true;
      _adStatus = 'Loading ad...';
    });

    // Try real AdMob rewarded ad
    if (_adService.isAdReady) {
      setState(() => _adStatus = 'Ad playing...');
      await _adService.showRewardedAd(
        onComplete: (completed) {
          if (!mounted) return;
          if (completed) {
            HapticFeedback.mediumImpact();
            _creditAdPoints();
          } else {
            HapticFeedback.lightImpact();
            setState(() => _watchingAd = false);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Ad not completed. No points earned.'),
                backgroundColor: AppTheme.warning,
                duration: Duration(seconds: 2),
              ),
            );
          }
        },
      );
    } else {
      // Fallback: simulated ad if no real ad loaded
      setState(() => _adStatus = 'Ad playing (simulated)...');
      for (var i = 5; i > 0; i--) {
        if (!mounted) return;
        setState(() => _adStatus = 'Ad playing... ${i}s');
        await Future.delayed(const Duration(seconds: 1));
      }
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      _creditAdPoints();
    }
  }

  void _creditAdPoints() {
    final txCountBefore = _storage.transactions.length;
    final tx = _storage.watchAd();
    setState(() => _watchingAd = false);

    if (tx != null && mounted) {
      HapticFeedback.lightImpact();
      final newTxs = _storage.transactions.take(_storage.transactions.length - txCountBefore).toList();
      final missionTxs = newTxs.where((t) => t.source == 'mission').toList();

      if (missionTxs.isNotEmpty) {
        final missionMsg = missionTxs.map((t) => '+${t.amount} ${t.description.replaceAll('Mission bonus: ', '')}').join(' | ');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ad: +${tx.amount} pts | MISSION BONUS: $missionMsg'),
            backgroundColor: const Color(0xFFFFD700),
            duration: const Duration(seconds: 4),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('+${tx.amount} points earned!'),
            backgroundColor: AppTheme.success,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  void _checkIn() {
    if (!_storage.canCheckIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Already checked in today. Come back tomorrow!'),
          backgroundColor: AppTheme.warning,
        ),
      );
      return;
    }
    final tx = _storage.checkIn();
    if (tx != null) {
      HapticFeedback.mediumImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Check-in bonus: +${tx.amount} points! (Streak: ${_storage.streakCount} days)'),
          backgroundColor: AppTheme.success,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Earn Points')),
      body: AnimatedBuilder(
        animation: _storage,
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Rewarded ad card
              _SectionCard(
                icon: Icons.play_circle_fill,
                iconColor: AppTheme.primary,
                title: 'Watch & Earn',
                subtitle: 'Watch a short video ad and earn ${StorageService.pointsPerAd} points',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _infoPill('Today', '${_storage.adsWatchedToday}/${StorageService.maxAdsPerDay}'),
                        const SizedBox(width: 8),
                        _infoPill('Remaining', '${_storage.adsRemaining}'),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: (_watchingAd || !_storage.canWatchAd) ? null : _watchAd,
                        icon: _watchingAd
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.play_arrow),
                        label: Text(
                          _watchingAd
                              ? _adStatus
                              : (_storage.canWatchAd ? 'Watch Ad (+${StorageService.pointsPerAd} pts)' : 'Daily limit reached'),
                        ),
                      ),
                    ),
                    if (_watchingAd) ...[
                      const SizedBox(height: 16),
                      Container(
                        height: 140,
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.movie, size: 40, color: AppTheme.textSecondary),
                              const SizedBox(height: 8),
                              Text(
                                _adStatus,
                                style: const TextStyle(color: AppTheme.textSecondary, fontSize: 14),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Real video ad from Google AdMob (test mode)',
                                style: TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Daily check-in card
              _SectionCard(
                icon: Icons.calendar_today,
                iconColor: AppTheme.warning,
                title: 'Daily Check-in',
                subtitle: 'Check in daily to build your streak and earn bonus points',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _infoPill('Streak', '${_storage.streakCount} day${_storage.streakCount == 1 ? '' : 's'}'),
                        const SizedBox(width: 8),
                        _infoPill('Bonus', '+${StorageService.checkInBonus} pts'),
                        if (_storage.streakCount == 6) ...[
                          const SizedBox(width: 8),
                          _infoPill('Tomorrow!', '+${StorageService.checkInBonus + StorageService.streakDay7Bonus} pts', highlight: true),
                        ],
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _storage.canCheckIn ? _checkIn : null,
                        icon: const Icon(Icons.check_circle_outline),
                        label: Text(_storage.canCheckIn ? 'Check In Today' : 'Checked In Already'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Streak visualization (7 days)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(7, (i) {
                        final dayNum = i + 1;
                        final isCompleted = _storage.streakCount >= dayNum;
                        final isToday = _storage.streakCount == dayNum - 1 && _storage.canCheckIn;
                        final isDay7 = dayNum == 7;
                        return Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: isCompleted
                                ? (isDay7 ? AppTheme.warning : AppTheme.primary)
                                : (isToday ? AppTheme.primary.withOpacity(0.3) : AppTheme.surfaceLight),
                            borderRadius: BorderRadius.circular(10),
                            border: isToday ? Border.all(color: AppTheme.primary, width: 2) : null,
                          ),
                          child: Center(
                            child: Text(
                              '$dayNum',
                              style: TextStyle(
                                color: isCompleted ? Colors.white : AppTheme.textSecondary,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Day 7 gives +100 bonus points',
                      style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Info box
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.surfaceLight),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info_outline, color: AppTheme.primary, size: 18),
                        SizedBox(width: 8),
                        Text(
                          'How earnings work',
                          style: TextStyle(fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                        ),
                      ],
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Real video ads from Google AdMob (test mode - no real revenue). If no ad is loaded yet, a simulated 5-second ad plays as fallback. Points awarded only when you complete watching. Daily notifications remind you to check in. Economy: 10 pts/ad, 30 ads/day max, mission bonuses at 5/15/30 ads.',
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

  Widget _infoPill(String label, String value, {bool highlight = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: highlight ? AppTheme.warning.withOpacity(0.15) : AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: highlight ? AppTheme.warning : AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Widget child;
  const _SectionCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}
