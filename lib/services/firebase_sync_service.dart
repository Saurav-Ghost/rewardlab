import 'package:cloud_firestore/cloud_firestore.dart' hide Transaction;
import 'package:firebase_core/firebase_core.dart';
import 'storage_service.dart';

// ============================================================
// FirebaseSyncService — syncs local data to Firestore
//
// This is a SYNC layer on top of SharedPreferences:
// - Local storage is primary (app works offline)
// - Firestore is secondary (admin panel reads from here)
// - Every transaction is synced to the cloud
// - If Firestore is unavailable, app still works locally
//
// Firestore structure:
//   users/{username}/ — user summary (balance, streak, etc.)
//   users/{username}/transactions/{txId}/ — individual transactions
//
// Admin panel reads from users/ collection for live dashboard.
// ============================================================

class FirebaseSyncService {
  static final FirebaseSyncService _instance = FirebaseSyncService._internal();
  factory FirebaseSyncService() => _instance;
  FirebaseSyncService._internal();

  bool _initialized = false;
  FirebaseFirestore? _db;

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      await Firebase.initializeApp();
      _db = FirebaseFirestore.instance;
      // Configure Firestore settings
      _db!.settings = const Settings(
        persistenceEnabled: true,
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
      );
      _initialized = true;
    } catch (_) {
      // Non-fatal — app works without Firebase
    }
  }

  bool get isReady => _db != null && _initialized;

  // Sync user summary to Firestore
  Future<void> syncUser(StorageService storage) async {
    if (!isReady || storage.username.isEmpty) return;
    try {
      await _db!.collection('users').doc(storage.username).set({
        'balance': storage.balance,
        'totalEarned': storage.totalEarned,
        'todayEarned': storage.todayEarned,
        'streakCount': storage.streakCount,
        'adsWatchedToday': storage.adsWatchedToday,
        'todayDate': storage.todayDate,
        'lastCheckInDate': storage.lastCheckInDate,
        'level': storage.levelName,
        'isFrozen': storage.isFrozen,
        'lastActive': DateTime.now().toIso8601String(),
        'updatedAt': DateTime.now().toIso8601String(),
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  // Sync a single transaction to Firestore
  Future<void> syncTransaction(String username, Transaction tx) async {
    if (!isReady || username.isEmpty) return;
    try {
      await _db!.collection('users').doc(username)
          .collection('transactions').doc(tx.id).set({
        'amount': tx.amount,
        'source': tx.source,
        'description': tx.description,
        'timestamp': tx.timestamp.toIso8601String(),
      });
    } catch (_) {}
  }

  // Get all users (for admin panel)
  Future<List<Map<String, dynamic>>> getAllUsers() async {
    if (!isReady) return [];
    try {
      final snapshot = await _db!.collection('users').get();
      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['username'] = doc.id;
        return data;
      }).toList();
    } catch (_) {
      return [];
    }
  }
}
