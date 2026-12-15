import 'package:cloud_firestore/cloud_firestore.dart' hide Transaction;
import 'package:firebase_core/firebase_core.dart';
import 'storage_service.dart';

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
      _db!.settings = const Settings(persistenceEnabled: true, cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED);
      _initialized = true;
    } catch (_) {}
  }

  bool get isReady => _db != null && _initialized;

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
        'lastActive': DateTime.now().toIso8601String(),
        'updatedAt': DateTime.now().toIso8601String(),
      }, SetOptions(merge: true));
    } catch (_) {}
  }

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
}
