# RewardLab

A rewards app where you earn points by watching ads and doing daily check-ins, then redeem them for vouchers. This is a testing version — all points are virtual, no real money involved.

## Features

- Watch ads to earn points (10 pts each, max 30/day)
- Daily check-in with streak bonus (+100 on day 7)
- Level system: Bronze → Silver → Gold
- Redeem points for vouchers (virtual)
- Transaction history
- Daily missions with bonus rewards

## Built With

- Flutter
- Dart
- SharedPreferences (local storage)

## Getting Started

```bash
flutter pub get
flutter build apk --debug
```

The APK will be at `build/app/outputs/flutter-apk/app-debug.apk`

## Project Structure

```
lib/
├── main.dart                 # app entry + bottom nav
├── screens/
│   ├── login_screen.dart
│   ├── home_screen.dart
│   ├── earn_screen.dart
│   ├── redeem_screen.dart
│   ├── missions_screen.dart
│   └── history_screen.dart
├── services/
│   └── storage_service.dart  # wallet logic + local storage
└── utils/
    └── theme.dart
```

## Economy

- 100 points = ₹1 (virtual)
- 10 points per ad
- 30 ads/day max
- Check-in: +10/day, +100 on day 7
- Levels: Bronze (0+), Silver (500+), Gold (2000+)
