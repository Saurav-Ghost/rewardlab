import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'firebase_sync_service.dart';

// ============================================================
// StorageService - handles all local data for the app
//
// SECURITY FEATURES:
// 1. Date rollback detection — freezes earning if phone date
//    goes backwards (prevents streak/daily cap exploitation)
// 2. Balance integrity check — verifies balance matches the
//    sum of all transactions (detects direct SharedPreferences
//    editing on rooted phones)
// 3. Rate limiting — minimum 3-second cooldown between ad
//    watches (prevents rapid-tap race conditions)
// 4. Suspicious activity flag — if any tampering detected,
//    earning is frozen and a warning is shown
// ============================================================

class Transaction {
  final String id;
  final int amount;       // positive = credit, negative = debit
  final String source;    // 'ad', 'checkin', 'redeem', 'mission'
  final String description;
  final DateTime timestamp;

  Transaction({
    required this.id,
    required this.amount,
    required this.source,
    required this.description,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'amount': amount,
        'source': source,
        'description': description,
        'timestamp': timestamp.toIso8601String(),
      };

  factory Transaction.fromJson(Map<String, dynamic> json) => Transaction(
        id: json['id'],
        amount: json['amount'],
        source: json['source'],
        description: json['description'],
        timestamp: DateTime.parse(json['timestamp']),
      );
}

class StorageService extends ChangeNotifier {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  SharedPreferences? _prefs;

  // App state (in memory)
  String username = '';
  int balance = 0;
  int totalEarned = 0;
  int todayEarned = 0;       // tracks earnings today (for home screen stat)
  String todayDate = '';
  int adsWatchedToday = 0;
  int streakCount = 0;
  String lastCheckInDate = '';
  String missionsRewardedToday = '';
  List<Transaction> transactions = [];

  // Security state
  String _lastKnownDate = '';           // tracks max date seen (detect rollback)
  bool _suspiciousActivity = false;     // freezes earning if tampering detected
  int _lastAdWatchMs = 0;               // rate limiting timestamp
  int _accountCount = 0;                // device-level account counter
  String _earnedDates = '';             // track all dates user earned on
  bool _dailyResetThisSession = false;  // only 1 daily reset per app session
  String _sessionStartDate = '';        // date when app started

  // Constants
  static const int pointsPerAd = 10;
  static const int maxAdsPerDay = 30;
  static const int checkInBonus = 10;
  static const int streakDay7Bonus = 100;
  static const int pointsPerRupee = 100;
  static const int _adCooldownMs = 3000;  // 3 seconds between ads
  static const int _maxAccountsPerDevice = 3;

  bool _initialized = false;

  // Helper: namespace storage keys by username
  String _key(String base) => username.isEmpty ? base : '${base}_$username';

  // === SECURITY: Date rollback detection ===
  bool get isFrozen => _suspiciousActivity;
  String get freezeReason {
    if (_suspiciousActivity) return 'Suspicious activity detected. Earning frozen.';
    return '';
  }

  void _checkDateIntegrity() {
    final today = DateTime.now().toIso8601String().substring(0, 10);

    // If we've seen a later date before, current date is in the past
    // This means the user changed their phone date backwards
    if (_lastKnownDate.isNotEmpty && today.compareTo(_lastKnownDate) < 0) {
      _suspiciousActivity = true;
      _saveSecurityState();
      return;
    }

    // Update last known date
    if (_lastKnownDate.isEmpty || today.compareTo(_lastKnownDate) > 0) {
      _lastKnownDate = today;
      _saveSecurityState();
    }
  }

  // Check if user already earned on this date (prevents date-change exploit)
  bool _hasEarnedOnDate(String date) {
    return _earnedDates.split(',').contains(date);
  }

  // Mark a date as earned
  void _markEarnedDate(String date) {
    if (_earnedDates.isEmpty) {
      _earnedDates = date;
    } else if (!_hasEarnedOnDate(date)) {
      _earnedDates = '$_earnedDates,$date';
      // Keep only last 30 dates to prevent unbounded growth
      final parts = _earnedDates.split(',');
      if (parts.length > 30) {
        _earnedDates = parts.sublist(parts.length - 30).join(',');
      }
    }
    _saveSecurityState();
  }

  // Persist security state separately so it survives data resets
  void _saveSecurityState() {
    _prefs?.setString('_lastKnownDate', _lastKnownDate);
    _prefs?.setBool('_suspiciousActivity', _suspiciousActivity);
    _prefs?.setString('_earnedDates', _earnedDates);
    _prefs?.setInt('_accountCount', _accountCount);
  }

  // === SECURITY: Balance integrity check ===
  void _verifyBalanceIntegrity() {
    int computedBalance = 0;
    for (final tx in transactions) {
      computedBalance += tx.amount;
    }

    // If stored balance doesn't match sum of transactions, it was tampered
    if (balance != computedBalance) {
      _suspiciousActivity = true;
      // Reset to computed value (the truth from transaction ledger)
      balance = computedBalance;
    }

    // Also verify totalEarned is not less than balance (impossible legitimately)
    if (totalEarned < balance) {
      _suspiciousActivity = true;
      totalEarned = balance;
    }
  }

  Future<void> init() async {
    if (_initialized) return;
    _prefs = await SharedPreferences.getInstance();

    // Load device-level security data (persists across resets)
    _lastKnownDate = _prefs?.getString('_lastKnownDate') ?? '';
    _accountCount = _prefs?.getInt('_accountCount') ?? 0;
    _suspiciousActivity = _prefs?.getBool('_suspiciousActivity') ?? false;
    _earnedDates = _prefs?.getString('_earnedDates') ?? '';

    username = _prefs?.getString('currentUser') ?? '';
    if (username.isNotEmpty) {
      _loadUserData();
      _checkAndResetDaily();
      _checkDateIntegrity();
      _verifyBalanceIntegrity();
    }
    _initialized = true;
    notifyListeners();
  }

  void _loadUserData() {
    balance = _prefs?.getInt(_key('balance')) ?? 0;
    totalEarned = _prefs?.getInt(_key('totalEarned')) ?? 0;
    todayEarned = _prefs?.getInt(_key('todayEarned')) ?? 0;
    todayDate = _prefs?.getString(_key('todayDate')) ?? '';
    adsWatchedToday = _prefs?.getInt(_key('adsWatchedToday')) ?? 0;
    streakCount = _prefs?.getInt(_key('streakCount')) ?? 0;
    lastCheckInDate = _prefs?.getString(_key('lastCheckInDate')) ?? '';
    missionsRewardedToday = _prefs?.getString(_key('missionsRewardedToday')) ?? '';
    final txStr = _prefs?.getString(_key('transactions')) ?? '[]';
    try {
      final txList = jsonDecode(txStr) as List;
      transactions = txList.map((e) => Transaction.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      // JSON corruption — treat as tampering
      _suspiciousActivity = true;
      transactions = [];
    }
  }

  void _save() {
    if (username.isEmpty) return;
    _prefs?.setString('currentUser', username);
    _prefs?.setInt(_key('balance'), balance);
    _prefs?.setInt(_key('totalEarned'), totalEarned);
    _prefs?.setInt(_key('todayEarned'), todayEarned);
    _prefs?.setString(_key('todayDate'), todayDate);
    _prefs?.setInt(_key('adsWatchedToday'), adsWatchedToday);
    _prefs?.setInt(_key('streakCount'), streakCount);
    _prefs?.setString(_key('lastCheckInDate'), lastCheckInDate);
    _prefs?.setString(_key('missionsRewardedToday'), missionsRewardedToday);
    _prefs?.setString(_key('transactions'), jsonEncode(transactions.map((e) => e.toJson()).toList()));
  }

  void _checkAndResetDaily() {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    if (todayDate != today) {
      // If we already did a daily reset this session, this is a SECOND date change
      // during the same app session → user is changing their phone date → FREEZE
      if (_dailyResetThisSession) {
        _suspiciousActivity = true;
        _saveSecurityState();
        notifyListeners();
        return;  // do NOT reset counters
      }

      // First daily reset this session — allowed (could be legitimate overnight)
      todayDate = today;
      todayEarned = 0;
      adsWatchedToday = 0;
      missionsRewardedToday = '';
      _dailyResetThisSession = true;
      _save();
    }
  }

  // ---- Auth (local only, multi-user with device limit) ----
  bool get canCreateAccount => _accountCount < _maxAccountsPerDevice;
  int get accountCount => _accountCount;
  int get maxAccounts => _maxAccountsPerDevice;

  void setUsername(String name) {
    final newName = name.trim().toLowerCase();
    if (newName.isEmpty || newName == username) return;

    // Check device-level account limit
    final existingUsers = _prefs?.getStringList('_allUsers') ?? [];
    if (!existingUsers.contains(newName)) {
      if (_accountCount >= _maxAccountsPerDevice) return; // silently fail
      existingUsers.add(newName);
      _prefs?.setStringList('_allUsers', existingUsers);
      _accountCount++;
    }

    if (username.isNotEmpty) _save();

    username = newName;
    _loadUserData();
    _checkAndResetDaily();
    _checkDateIntegrity();
    _verifyBalanceIntegrity();

    _save();
    notifyListeners();
  }

  void logout() {
    if (username.isNotEmpty) _save();
    _prefs?.remove('currentUser');
    username = '';
    balance = 0;
    totalEarned = 0;
    todayEarned = 0;
    todayDate = '';
    adsWatchedToday = 0;
    streakCount = 0;
    lastCheckInDate = '';
    missionsRewardedToday = '';
    transactions.clear();
    notifyListeners();
  }

  // ---- Earning (with rate limiting + freeze check) ----
  bool get canWatchAd {
    if (_suspiciousActivity) return false;  // frozen
    return adsWatchedToday < maxAdsPerDay;
  }
  int get adsRemaining => maxAdsPerDay - adsWatchedToday;

  // Rate limiting: prevent rapid tapping
  bool get _isOnCooldown {
    final now = DateTime.now().millisecondsSinceEpoch;
    return (now - _lastAdWatchMs) < _adCooldownMs;
  }
  int get cooldownRemaining {
    final now = DateTime.now().millisecondsSinceEpoch;
    final remaining = _adCooldownMs - (now - _lastAdWatchMs);
    return remaining > 0 ? (remaining ~/ 1000) + 1 : 0;
  }

  Transaction? watchAd() {
    if (!canWatchAd || _isOnCooldown) return null;

    _checkAndResetDaily();
    _checkDateIntegrity();
    if (_suspiciousActivity) return null;

    // Anti date-change exploit: check if user already earned on this date
    final today = DateTime.now().toIso8601String().substring(0, 10);
    if (_hasEarnedOnDate(today) && adsWatchedToday == 0) {
      // User already earned on this date but daily counter was reset
      // This means they changed the date and came back — freeze them
      _suspiciousActivity = true;
      _saveSecurityState();
      notifyListeners();
      return null;
    }

    _lastAdWatchMs = DateTime.now().millisecondsSinceEpoch;
    adsWatchedToday++;

    // Mark this date as earned
    _markEarnedDate(today);

    final tx = Transaction(
      id: '${DateTime.now().millisecondsSinceEpoch}_${transactions.length}',
      amount: pointsPerAd,
      source: 'ad',
      description: 'Rewarded video ad',
      timestamp: DateTime.now(),
    );
    _applyCredit(tx);

    if (adsWatchedToday == 5) _rewardMission('ad5', 10, 'Watch 5 ads');
    if (adsWatchedToday == 15) _rewardMission('ad15', 20, 'Watch 15 ads');
    if (adsWatchedToday == 30) _rewardMission('ad30', 50, 'Watch 30 ads (max)');

    return tx;
  }

  // ---- Daily Missions ----
  bool wasMissionRewarded(String id) {
    return missionsRewardedToday.split(',').contains(id);
  }

  void _rewardMission(String id, int bonus, String description) {
    if (wasMissionRewarded(id)) return;
    if (missionsRewardedToday.isEmpty) {
      missionsRewardedToday = id;
    } else {
      missionsRewardedToday = '$missionsRewardedToday,$id';
    }
    final tx = Transaction(
      id: '${DateTime.now().millisecondsSinceEpoch}_${transactions.length}_mission_$id',
      amount: bonus,
      source: 'mission',
      description: 'Mission bonus: $description',
      timestamp: DateTime.now(),
    );
    _applyCredit(tx);
  }

  bool get canCheckIn {
    if (_suspiciousActivity) return false;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    return lastCheckInDate != today;
  }

  Transaction? checkIn() {
    if (!canCheckIn) return null;

    final today = DateTime.now();
    final todayStr = today.toIso8601String().substring(0, 10);

    final yesterday = today.subtract(const Duration(days: 1)).toIso8601String().substring(0, 10);
    if (lastCheckInDate == yesterday) {
      streakCount++;
    } else {
      streakCount = 1;
    }

    int bonus = checkInBonus;
    if (streakCount == 7) {
      bonus += streakDay7Bonus;
    } else if (streakCount % 7 == 0 && streakCount > 7) {
      bonus += streakDay7Bonus;
    }

    lastCheckInDate = todayStr;
    if (missionsRewardedToday.isEmpty) {
      missionsRewardedToday = 'checkin';
    } else if (!wasMissionRewarded('checkin')) {
      missionsRewardedToday = '$missionsRewardedToday,checkin';
    }
    final tx = Transaction(
      id: '${today.millisecondsSinceEpoch}_${transactions.length}',
      amount: bonus,
      source: 'checkin',
      description: 'Daily check-in (streak day $streakCount)',
      timestamp: today,
    );
    _applyCredit(tx);
    return tx;
  }

  void _applyCredit(Transaction tx) {
    balance += tx.amount;
    totalEarned += tx.amount;
    todayEarned += tx.amount;
    transactions.insert(0, tx);
    if (transactions.length > 500) {
      transactions.removeLast();
    }
    _save();
    // Sync to Firebase (non-blocking, runs in background)
    FirebaseSyncService().syncUser(this);
    FirebaseSyncService().syncTransaction(username, tx);
    notifyListeners();
  }

  // ---- Redeem ----
  bool canRedeem(int cost) {
    if (_suspiciousActivity) return false;
    return balance >= cost;
  }

  Transaction? redeem(int cost, String voucherName) {
    if (!canRedeem(cost)) return null;
    balance -= cost;
    final tx = Transaction(
      id: '${DateTime.now().millisecondsSinceEpoch}_${transactions.length}',
      amount: -cost,
      source: 'redeem',
      description: 'Redeemed: $voucherName (TEST - no real voucher sent)',
      timestamp: DateTime.now(),
    );
    transactions.insert(0, tx);
    if (transactions.length > 500) {
      transactions.removeLast();
    }
    _save();
    // Sync to Firebase
    FirebaseSyncService().syncUser(this);
    FirebaseSyncService().syncTransaction(username, tx);
    notifyListeners();
    return tx;
  }

  // ---- Levels ----
  String get levelName {
    if (totalEarned >= 2000) return 'Gold';
    if (totalEarned >= 500) return 'Silver';
    return 'Bronze';
  }

  int get levelColor {
    switch (levelName) {
      case 'Gold':
        return 0xFFFFD700;
      case 'Silver':
        return 0xFFC0C0C0;
      default:
        return 0xFFCD7F32;
    }
  }

  double get levelProgress {
    if (totalEarned >= 2000) return 1.0;
    if (totalEarned >= 500) return (totalEarned - 500) / 1500;
    return totalEarned / 500;
  }

  String get nextLevel {
    if (totalEarned < 500) return 'Silver (500 pts)';
    if (totalEarned < 2000) return 'Gold (2000 pts)';
    return 'Max level reached';
  }

  double get balanceInRupees => balance / pointsPerRupee;

  // ---- Reset user data ONLY (security state persists — cheaters stay frozen) ----
  void resetAll() {
    balance = 0;
    totalEarned = 0;
    todayEarned = 0;
    todayDate = '';
    adsWatchedToday = 0;
    streakCount = 0;
    lastCheckInDate = '';
    missionsRewardedToday = '';
    // NOTE: _suspiciousActivity, _lastKnownDate, _earnedDates are NOT cleared
    // If user was caught cheating, they stay frozen even after reset
    transactions.clear();

    if (username.isNotEmpty && _prefs != null) {
      _prefs?.remove(_key('balance'));
      _prefs?.remove(_key('totalEarned'));
      _prefs?.remove(_key('todayEarned'));
      _prefs?.remove(_key('todayDate'));
      _prefs?.remove(_key('adsWatchedToday'));
      _prefs?.remove(_key('streakCount'));
      _prefs?.remove(_key('lastCheckInDate'));
      _prefs?.remove(_key('missionsRewardedToday'));
      _prefs?.remove(_key('transactions'));
    }
    notifyListeners();
  }
}
