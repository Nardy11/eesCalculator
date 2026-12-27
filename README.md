# EES Calculator

Cable costing for El Masria Electrical Solutions: copper and aluminium coil prices, customer orders, and branded PDF and Word reports. The interface is in Arabic.

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev/)
[![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart&logoColor=white)](https://dart.dev/)

## What it does

- **Price table:** every saved cable at today's copper, aluminium and plastic prices, with and without 14% VAT. Search by code or description.
- **New products:** type the wire diameter, ends, metres and weights, and see the price as you type.
- **Customer orders:** add lines, see material weights and costs, and turn them into a quotation with a profit margin and VAT.
- **Reports:** PDF or Word with the company logo. *Internal* reports show the full cost breakdown; *customer* reports show items and prices only. Files are made on your device.
- **Phones and desktops:** tables become cards on small screens. Numbers can be typed in Western or Arabic digits.

> A public live deployment is not currently available. The project includes a recorded walkthrough below.

## Demo

[Watch the application walkthrough](https://github.com/user-attachments/assets/145096f1-e5c6-4dc3-b659-91528bd4b84f)

## Technology

- Flutter and Dart
- Firebase Authentication
- Cloud Firestore
- `pdf` and a built-in Word (.docx) writer for reports
- Cross-platform targets: Android, iOS, web, Windows, macOS, and Linux

## Run locally

1. Install [Flutter](https://docs.flutter.dev/get-started/install).
2. Clone the repository:
   ```bash
   git clone https://github.com/Nardy11/eesCalculator.git
   cd eesCalculator
   ```
3. Install dependencies:
   ```bash
   flutter pub get
   ```
4. Configure the Firebase project for your target platform.
5. Run the application:
   ```bash
   flutter run -d chrome
   ```

To try it without Firebase, run it with sample data and sign in with any email and the password `secret`:

```bash
flutter run -d chrome -t test/preview/main_preview.dart
```

Run the checks with `flutter analyze` and `flutter test`.

## Company details on reports

Fill in the phone, address, email, website and tax number in `lib/config/company_info.dart`. Empty ones are not printed.

## Project structure

- `lib/Front End` — application screens and user interface
- `lib/Back End` — application services and data access
- `lib/config` — company details for reports
- `lib/firebase_options.dart` — generated Firebase platform configuration
- `test/` — tests, fakes and the sample-data preview
- `firestore.rules` — proposed security rules, not deployed

Formulas, database fields and design rules are in [CLAUDE.md](CLAUDE.md).

## Status

This is an educational/product prototype and is not presented as a certified electrical or engineering calculator.

