<div align="center">

<a href="https://eescalculator-df5ef.web.app"><img src="docs/images/login.png" alt="EES Calculator login page: a cutaway copper cable beside the sign-in form" width="860"></a>

# EES Calculator

**Cable costing for El Masria Electrical Solutions.**<br>
Today's copper, aluminium and plastic prices in. Coil prices, order costs and branded quotations out.

[![Live site](https://img.shields.io/badge/Live_site-open-F39A1E?logo=firebase&logoColor=white)](https://eescalculator-df5ef.web.app)
[![Flutter](https://img.shields.io/badge/Flutter-3.29+-02569B?logo=flutter&logoColor=white)](https://flutter.dev/)
[![Dart](https://img.shields.io/badge/Dart-3.7+-0175C2?logo=dart&logoColor=white)](https://dart.dev/)
[![Firebase](https://img.shields.io/badge/Firebase-Auth_and_Firestore-0F1B3D?logo=firebase&logoColor=white)](https://firebase.google.com/)
[![License: MIT](https://img.shields.io/badge/License-MIT-2B4FA3)](LICENSE)

[Open the app](https://eescalculator-df5ef.web.app) |
[Features](#features) |
[Reports](#pdf-and-word-reports) |
[Run it](#run-it-yourself) |
[Formulas](#how-prices-are-calculated)

</div>

<p dir="rtl" align="right">
حاسبة تكلفة الكابلات لشركة El Masria Electrical Solutions. اكتب أسعار النحاس والألومنيوم والبلاستيك اليوم، لتعرف ثمن كل لفة وتكلفة طلبات العملاء، ثم أصدر عرض السعر بصيغة PDF أو Word بشعار الشركة.
</p>

The app works in Arabic and English, in light and dark mode, and needs a staff account. To look around without one, [run it with sample data](#try-it-with-sample-data).

## Features

### A loading screen with a spark

A cloud strikes, and the lightning writes "ees".

<img src="docs/images/loading.gif" alt="Animation: lightning from a cloud writes the letters ees, which become the company logo" width="620">

### Price every coil at today's prices

Type the price per kilo of the metal and the plastic, and the table shows every saved product with and without 14% VAT. Search by code or description.

<img src="docs/images/price-table.png" alt="Price table with copper products, their coil prices and cost breakdown" width="860">

### Add a product and watch its price

The price updates as you type the wire diameter, number of ends, metres and weights. The app checks each number and warns you before replacing a product with the same code.

<img src="docs/images/new-product.png" alt="New product form beside a live price breakdown" width="860">

### Cost a customer order

Choose saved products, add a new one to the catalogue on the spot, or type a line by hand. The totals stay in view, and saved orders can be opened and changed later.

<img src="docs/images/customer-order.png" alt="Customer order with one line and a totals bar" width="860">

### Start from old orders

Select one order to copy it, or several to combine them. Each product is added once. If it was in only one of the orders, it keeps its quantity. If it was in more than one, you choose, with the old quantities one tap away.

<img src="docs/images/orders.png" alt="List of saved customer orders with three selected" width="860">

### Arabic or English, light or dark

Switch either one with the two buttons at the top of any page, without losing what you typed. The choice is remembered on your device. Product and customer names stay as you wrote them, and each report can be made in either language.

<img src="docs/images/english-dark.png" alt="The price table in English and dark mode" width="860">

### Use it on a phone

Tables turn into cards and totals stay at the bottom of the screen. Numbers can be typed in Western (123) or Arabic (١٢٣) digits.

<img src="docs/images/phone.png" alt="Four phone screens: login, choice of metal, price cards and a customer order" width="860">

## PDF and Word reports

Price lists and customer orders export as PDF or as an editable Word file, with the company logo, date and reference number. Files are made on your device and are not uploaded.

| | Internal | Customer |
|---|:---:|:---:|
| Items, quantities and prices | ✓ | ✓ |
| Material prices, weights and costs | ✓ | Hidden |
| Profit margin and optional 14% VAT (orders) | | ✓ |

**Quotation for a customer**

<img src="docs/images/report-quotation.png" alt="Arabic quotation with two items, VAT and a total" width="620">

**Internal cost report**

<img src="docs/images/report-internal.png" alt="Internal report with the full cost breakdown of each product" width="860">

All names and prices in these pictures are samples.

## How it works

```mermaid
flowchart LR
    A[Sign in] --> B[Choose copper<br>or aluminium]
    B --> C[Products and prices]
    B --> D[Customer orders]
    C --> E[Type material prices]
    D --> K[Open an old order]
    D --> F[New order or template<br>and material prices]
    K --> I
    E --> G[Price table]
    E --> H[New product]
    F --> I[Order lines and totals]
    G --> J[PDF or Word]
    I --> J
```

## How prices are calculated

| Value | Formula |
|---|---|
| Metal weight (kg) | metres ÷ 100 × ends × factor × diameter² (mm) |
| Factor | 0.7 for copper, 0.212 for aluminium |
| Metal cost | metal weight × metal price |
| Plastic cost | plastic weight × plastic price |
| Manufacturing | metal weight × twisting cost per kg |
| **Coil price** | metal cost + plastic cost + manufacturing |
| **Price with invoice** | coil price × 1.14 |

**Example:** 100 m of copper wire with 30 ends of 0.25 mm weighs 1.31 kg. With copper at 485.50, 0.9 kg of plastic at 62 and twisting at 18 per kg, the coil costs **716.64 EGP**, or **816.97 EGP** with VAT.

Saved products cost the same in a customer order as in the price table. Lines typed by hand include manufacturing only if you enter it. The profit margin is set when you export a quotation.

## Run it yourself

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.29 or newer.

```bash
git clone https://github.com/Nardy11/eesCalculator.git
cd eesCalculator
flutter pub get
```

### Try it with sample data

No Firebase account needed. Sign in with any email and the password `secret`.

```bash
flutter run -d chrome -t test/preview/main_preview.dart
```

### Run the real app

It connects to the company's Firebase project, so you need a staff account.

```bash
flutter run -d chrome
```

To use your own Firebase project, turn on email and password sign-in and Firestore, run `flutterfire configure`, and add a `User` document with a `name`, `email` and `role` for each person.

### Test and deploy

```bash
flutter analyze
flutter test
```

```bash
flutter build web --release
npx firebase-tools deploy --only hosting --project eescalculator-df5ef
```

## Make it yours

| To change | Edit |
|---|---|
| Phone, address, email, website and tax number on reports | `lib/config/company_info.dart` |
| Logo | `assets/logo.png` and `web/logo.png` |
| Colours | `lib/Front End/theme/app_theme.dart` |
| Formulas and VAT rate | `lib/Back End/Services/pricing.dart` |

The VAT percentage is also written in some labels, so search for `14%` if it changes.

## Project structure

```text
lib/
├── Back End/
│   ├── Controllers/   Firebase sign-in and Firestore
│   ├── Models/        Product and user
│   ├── Reports/       PDF and Word files
│   └── Services/      Formulas and number reading
├── Front End/         Pages
│   ├── theme/         Colours and styles
│   └── widgets/       Shared parts, including the cable drawing
└── config/            Company details for reports
test/                  Tests, fakes and the sample-data preview
docs/images/           Pictures in this README
firestore.rules        Proposed security rules, not deployed
```

Database fields, design rules and notes for contributors are in [CLAUDE.md](CLAUDE.md).

## Built with

[Flutter](https://flutter.dev/), [Firebase](https://firebase.google.com/) Authentication, Firestore and Hosting, the [pdf](https://pub.dev/packages/pdf) package, and [IBM Plex Sans Arabic](https://github.com/IBM/plex). The web is the main platform. The Android, iOS, Windows, macOS and Linux folders are Flutter's defaults and are not tested.

A [video of the first version](https://github.com/user-attachments/assets/145096f1-e5c6-4dc3-b659-91528bd4b84f) shows the app before the redesign.

## Status and license

This is a costing tool, not a certified electrical or engineering calculator. Check the numbers before you rely on them.

The code is available under the [MIT License](LICENSE). The bundled font has its own [license](assets/fonts/OFL.txt).
