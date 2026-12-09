import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

// ============================================================
// StorageService - handles all local data for the app
// Multi-user: each username has its own separate wallet,
// balance, streak, transactions. Switching users loads
// that user's data. No cloud, no Firebase - all on device.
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
  int totalEarned = 0;       // never decreases - used for level
  int todayEarned = 0;
  String todayDate = '';     // yyyy-mm-dd, for resetting daily counters
  int adsWatchedToday = 0;
  int streakCount = 0;
  String lastCheckInDate = '';
  String missionsRewardedToday = '';   // comma-separated: ad5,ad15,ad30,checkin
  List<Transaction> transactions = [];

  // Constants - match the economy config from your blueprint
  static const int pointsPerAd = 10;
  static const int maxAdsPerDay = 30;
  static const int checkInBonus = 10;
  static const int streakDay7Bonus = 100;
  static const int pointsPerRupee = 100;   // 100 points = 1 rupee

  bool _initialized = false;

  // Helper: namespace storage keys by username so each user has separate data
  String _key(String base) => username.isEmpty ? base : '${base}_$username';

  Future<void> init() async {
    if (_initialized) return;
    _prefs = await SharedPreferences.getInstance();
    // Load the current user (if any) from device
    username = _prefs?.getString('currentUser') ?? '';
    if (username.isNotEmpty) {
      _loadUserData();
      _checkAndResetDaily();
    }
    _initialized = true;
    notifyListeners();
  }

  // Load all data for the CURRENT username from device storage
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
    final txList = jsonDecode(txStr) as List;
    transactions = txList.map((e) => Transaction.fromJson(e as Map<String, dynamic>)).toList();
  }

  // Save all data for the CURRENT username to device storage
  void _save() {
    if (username.isEmpty) return;  // don't save if no user logged in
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
      todayDate = today;
      todayEarned = 0;
      adsWatchedToday = 0;
      missionsRewardedToday = '';   // reset daily mission rewards
      _save();
    }
  }

  // ---- Auth (local only, multi-user) ----
  void setUsername(String name) {
    final newName = name.trim().toLowerCase();
    if (newName.isEmpty || newName == username) return;

    // Save current user's data before switching (if any)
    if (username.isNotEmpty) {
      _save();
    }

    // Switch to new user
    username = newName;

    // Load this user's data (or start fresh if new user)
    _loadUserData();
    _checkAndResetDaily();

    _save();
    notifyListeners();
  }

  void logout() {
    // Save current user's data before logging out (preserves it for next login)
    if (username.isNotEmpty) {
      _save();
    }

    // Clear current user pointer
    _prefs?.remove('currentUser');
    username = '';

    // Reset in-memory state to defaults (login screen will show)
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

  // ---- Earning ----
  bool get canWatchAd => adsWatchedToday < maxAdsPerDay;
  int get adsRemaining => maxAdsPerDay - adsWatchedToday;

  Transaction? watchAd() {
    _checkAndResetDaily();
    if (!canWatchAd) return null;
    adsWatchedToday++;
    final tx = Transaction(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      amount: pointsPerAd,
      source: 'ad',
      description: 'Rewarded video ad',
      timestamp: DateTime.now(),
    );
    _applyCredit(tx);

    // Check daily mission milestones (bonus points added to wallet)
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
      id: '${DateTime.now().millisecondsSinceEpoch}_mission_$id',
      amount: bonus,
      source: 'mission',
      description: 'Mission bonus: $description',
      timestamp: DateTime.now(),
    );
    _applyCredit(tx);
  }

  bool get canCheckIn {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    return lastCheckInDate != today;
  }

  Transaction? checkIn() {
    if (!canCheckIn) return null;
    final today = DateTime.now();
    final todayStr = today.toIso8601String().substring(0, 10);

    // Check if yesterday was the last check-in (streak continues)
    final yesterday = today.subtract(const Duration(days: 1)).toIso8601String().substring(0, 10);
    if (lastCheckInDate == yesterday) {
      streakCount++;
    } else {
      streakCount = 1;   // reset streak
    }

    int bonus = checkInBonus;
    if (streakCount == 7) {
      bonus += streakDay7Bonus;   // day 7 bonus
    } else if (streakCount % 7 == 0 && streakCount > 7) {
      bonus += streakDay7Bonus;   // every 7th day after
    }

    lastCheckInDate = todayStr;
    // Mark check-in mission as done (the check-in bonus itself IS the reward)
    if (missionsRewardedToday.isEmpty) {
      missionsRewardedToday = 'checkin';
    } else if (!wasMissionRewarded('checkin')) {
      missionsRewardedToday = '$missionsRewardedToday,checkin';
    }
    final tx = Transaction(
      id: today.millisecondsSinceEpoch.toString(),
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
    // Cap transaction list to prevent unbounded growth
    if (transactions.length > 500) {
      transactions.removeLast();
    }
    _save();
    notifyListeners();
  }

  // ---- Redeem (virtual only - no real voucher) ----
  bool canRedeem(int cost) => balance >= cost;

  Transaction? redeem(int cost, String voucherName) {
    if (!canRedeem(cost)) return null;
    balance -= cost;
    final tx = Transaction(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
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

  // ---- Rupee conversion (display only) ----
  double get balanceInRupees => balance / pointsPerRupee;

  // ---- Reset everything for the CURRENT user (for testing) ----
  void resetAll() {
    balance = 0;
    totalEarned = 0;
    todayEarned = 0;
    todayDate = '';
    adsWatchedToday = 0;
    streakCount = 0;
    lastCheckInDate = '';
    missionsRewardedToday = '';
    transactions.clear();

    // Clear this user's data from device storage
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
