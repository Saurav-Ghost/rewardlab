import 'package:flutter/material.dart';
import '../services/storage_service.dart';
import '../utils/theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _nameController = TextEditingController();
  final _storage = StorageService();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _enter() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a username')),
      );
      return;
    }
    // Validate: only letters and numbers, 2-20 characters
    final valid = RegExp(r'^[a-zA-Z0-9]{2,20}$').hasMatch(name);
    if (!valid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Username must be 2-20 characters, letters and numbers only (no spaces or symbols)'),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
      return;
    }
    _storage.setUsername(name);
    // The app will rebuild and show home screen because username is now set
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Logo / Title
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.account_balance_wallet,
                  color: Colors.white,
                  size: 40,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'RewardLab',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Earn points. Test the flow. Decide if this app idea works for you.',
                style: TextStyle(
                  fontSize: 14,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 40),

              // Username field
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Enter a username',
                  hintText: 'e.g. testuser1',
                  prefixIcon: Icon(Icons.person, color: AppTheme.textSecondary),
                ),
                textCapitalization: TextCapitalization.words,
                onSubmitted: (_) => _enter(),
              ),
              const SizedBox(height: 16),

              // Enter button
              ElevatedButton(
                onPressed: _enter,
                child: const Text('Start Testing'),
              ),
              const SizedBox(height: 32),

              // Test version notice
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.warning.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.warning.withOpacity(0.3)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, color: AppTheme.warning, size: 20),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'No-money testing version. All points are virtual. No real vouchers, no real ads, no real payouts.',
                        style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
