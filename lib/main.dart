import 'package:flutter/material.dart';
import 'services/storage_service.dart';
import 'services/ad_service.dart';
import 'services/notification_service.dart';
import 'services/firebase_sync_service.dart';
import 'utils/theme.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/earn_screen.dart';
import 'screens/redeem_screen.dart';
import 'screens/history_screen.dart';
import 'screens/missions_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Essential: load user data (fast, must complete before UI)
  await StorageService().init();

  // Non-essential: run these in background so they never block app startup
  _initBackgroundServices();

  runApp(const RewardLabApp());
}

void _initBackgroundServices() async {
  // Firebase — initialize with timeout, don't block app
  try {
    await FirebaseSyncService().initialize().timeout(const Duration(seconds: 5));
  } catch (_) {}

  // AdMob — initialize with timeout, don't block app
  try {
    await AdService().initialize().timeout(const Duration(seconds: 5));
  } catch (_) {}

  // Notifications — initialize with timeout, don't block app
  try {
    await NotificationService().initialize().timeout(const Duration(seconds: 5));
    await NotificationService().scheduleDailyReminder().timeout(const Duration(seconds: 5));
  } catch (_) {}

  // Sync current user data to Firebase (if available)
  try {
    final storage = StorageService();
    if (storage.username.isNotEmpty) {
      await FirebaseSyncService().syncUser(storage).timeout(const Duration(seconds: 5));
    }
  } catch (_) {}
}

class RewardLabApp extends StatelessWidget {
  const RewardLabApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RewardLab',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const _Root(),
    );
  }
}

class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    final storage = StorageService();

    return AnimatedBuilder(
      animation: storage,
      builder: (context, _) {
        if (storage.username.isEmpty) {
          return const LoginScreen();
        }
        return const MainShell();
      },
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  void _navigateTo(int index) {
    setState(() => _index = index);
  }

  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      HomeScreen(onNavigate: _navigateTo),
      const EarnScreen(),
      const RedeemScreen(),
      const MissionsScreen(),
      const HistoryScreen(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: _screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.play_circle_outline), activeIcon: Icon(Icons.play_circle), label: 'Earn'),
          BottomNavigationBarItem(icon: Icon(Icons.card_giftcard_outlined), activeIcon: Icon(Icons.card_giftcard), label: 'Redeem'),
          BottomNavigationBarItem(icon: Icon(Icons.emoji_events_outlined), activeIcon: Icon(Icons.emoji_events), label: 'Missions'),
          BottomNavigationBarItem(icon: Icon(Icons.history_outlined), activeIcon: Icon(Icons.history), label: 'History'),
        ],
      ),
    );
  }
}
