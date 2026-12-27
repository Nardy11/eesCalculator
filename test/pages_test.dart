import 'package:ees_calculator/Back%20End/Controllers/user_controller.dart';
import 'package:ees_calculator/Back%20End/Reports/report_data.dart';
import 'package:ees_calculator/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

const _sizes = {
  'small phone': Size(360, 640),
  'tablet': Size(768, 1024),
  'desktop': Size(1440, 900),
};

late FakeAuth auth;
late FakeProducts products;
late FakeReports reports;

/// Opens the app with animations off. An overflow fails the test by itself.
Future<void> open(WidgetTester tester, Size size,
    {bool signedIn = true}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  auth = FakeAuth(current: signedIn ? FakeAuth.user : null);
  products = FakeProducts([for (final d in sampleDocuments) Map.of(d)]);
  reports = FakeReports();
  await tester.pumpWidget(EesApp(
      start: () async {}, auth: auth, products: products, reports: reports));
  await tester.pumpAndSettle();
}

Finder input(String key) => find.descendant(
    of: find.byKey(Key(key)), matching: find.byType(TextFormField));

Future<void> type(WidgetTester tester, String key, String text) async {
  await tester.ensureVisible(input(key));
  await tester.enterText(input(key), text);
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, String text) async {
  final target = find.text(text).last;
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> openPrices(WidgetTester tester, String metal) async {
  await tap(tester, metal);
  await tap(tester, 'المنتجات والأسعار');
  await type(tester, 'metalPrice', '485.5');
  await type(tester, 'plasticPrice', '٦٢');
}

Future<void> openOrder(WidgetTester tester) async {
  await tap(tester, 'النحاس');
  await tap(tester, 'طلب عميل');
  await type(tester, 'copperPrice', '485.5');
  await type(tester, 'aluminiumPrice', '142');
  await type(tester, 'plasticPrice', '62');
  await tap(tester, 'كتابة بنود الطلب');
}

/// Fields of the first order line: code, description, quantity and weights on
/// wide screens; description first on narrow ones.
Future<void> fillLine(WidgetTester tester) async {
  final fields = find.byType(EditableText);
  for (final (i, text) in ['كابل', 'A1', '250', '.612', '0', '.18'].indexed) {
    await tester.ensureVisible(fields.at(i));
    await tester.enterText(fields.at(i), text);
    await tester.pumpAndSettle();
  }
}

void main() {
  for (final MapEntry(key: name, value: size) in _sizes.entries) {
    testWidgets('login: errors, then success ($name)', (tester) async {
      await open(tester, size, signedIn: false);
      await tap(tester, 'تسجيل الدخول');
      expect(find.text('اكتب البريد الإلكتروني'), findsOneWidget);

      await type(tester, 'email', 'a@company.engineering');
      await type(tester, 'password', 'wrong');
      await tap(tester, 'تسجيل الدخول');
      expect(find.textContaining('غير صحيحة'), findsOneWidget);

      auth.problem = SignInProblem.network;
      await tap(tester, 'تسجيل الدخول');
      expect(find.textContaining('تعذر الاتصال'), findsOneWidget);

      auth.problem = null;
      await type(tester, 'password', 'secret');
      await tap(tester, 'تسجيل الدخول');
      expect(find.text('مرحبًا أحمد'), findsOneWidget);
    });

    testWidgets('price table: filter, search, export ($name)', (tester) async {
      await open(tester, size);
      await openPrices(tester, 'النحاس');
      await tap(tester, 'عرض جدول الأسعار');
      expect(find.text('سلك نحاس معزول PVC مقاس 1.5 مم² أحمر'), findsOneWidget);
      // 1.3125 kg x 485.5 + 0.9 x 62 + 1.3125 x 18
      expect(find.textContaining('716.64'), findsOneWidget);
      expect(find.textContaining('XLPE'), findsNothing);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'xlpe');
      await tester.pumpAndSettle();
      expect(find.textContaining('XLPE'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('لا توجد نتائج'), findsOneWidget);
      await tap(tester, 'مسح البحث');

      await tester.tap(find.textContaining('تصدير'));
      await tester.pumpAndSettle();
      await tap(tester, 'Word');
      await tap(tester, 'للعميل');
      await tap(tester, 'حفظ ملف Word');
      final (report, format) = reports.saved.single;
      expect(format, ReportFormat.word);
      expect(report.rows, hasLength(7));
      expect(report.prices, isEmpty);
    });

    testWidgets('new product: checks, live price, duplicate ($name)',
        (tester) async {
      await open(tester, size);
      await openPrices(tester, 'الألومنيوم');
      await tap(tester, 'إضافة منتج جديد');
      await tap(tester, 'حفظ المنتج');
      expect(find.text('اكتب كود المنتج'), findsOneWidget);

      await type(tester, 'code', '101');
      await type(tester, 'description', 'كابل اختبار');
      await type(tester, 'diameter', '2.5');
      await type(tester, 'ends', '10.5');
      expect(find.text('اكتب رقمًا صحيحًا بدون كسور'), findsOneWidget);
      await type(tester, 'ends', '10');
      await type(tester, 'metres', '500');
      await type(tester, 'plasticWeight', '40');
      await type(tester, 'twistingCost', '18');
      expect(find.text('66.25 كجم'), findsOneWidget);

      await tap(tester, 'حفظ المنتج');
      expect(find.text('الكود 101 مستخدم بالفعل'), findsOneWidget);
      await tap(tester, 'إلغاء');
      expect(products.documents['101']!['materialType'], 'النحاس');

      await type(tester, 'code', '999');
      await tap(tester, 'حفظ المنتج');
      final saved = products.documents['999']!;
      expect(saved['numberOfMeters'], 500);
      expect(saved['metersUnit'], 'm');
      expect(saved['materialType'], 'الومنيوم');
      expect(saved['coilWeight'], closeTo(106.25, 1e-6));
      expect(tester.widget<TextFormField>(input('code')).controller!.text, '');
      expect(find.text('اكتب كود المنتج'), findsNothing);
    });

    testWidgets('order: totals, undo, quotation, leaving ($name)',
        (tester) async {
      await open(tester, size);
      await openOrder(tester);
      await tester.tap(find.textContaining('تصدير'));
      await tester.pumpAndSettle();
      expect(find.textContaining('بندًا واحدًا على الأقل'), findsOneWidget);

      await fillLine(tester);
      // 250 x (0.612 x 485.5 + 0.18 x 62), on the line and in the total.
      expect(find.textContaining('77,071.50'), findsNWidgets(2));

      // Let the message that covers the bottom of the list go away.
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.byIcon(Icons.delete_outline), -100,
          scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();
      expect(find.textContaining('77,071.50'), findsNothing);
      await tester.tap(find.text('تراجع'));
      await tester.pumpAndSettle();
      expect(find.textContaining('77,071.50'), findsNWidgets(2));

      await tester.scrollUntilVisible(find.text('إضافة بند'), 100,
          scrollable: find.byType(Scrollable).first);
      await tap(tester, 'إضافة بند');
      await tester.tap(find.textContaining('تصدير'));
      await tester.pumpAndSettle();
      await tap(tester, 'للعميل');
      expect(find.textContaining('النسبة 0'), findsOneWidget);
      await type(tester, 'margin', '12');
      expect(find.textContaining('النسبة 0'), findsNothing);
      await tap(tester, 'حفظ ملف PDF');
      expect(reports.saved.single.$1.totals.single.value, '86,320.00 ج.م');

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
      expect(find.text('الخروج من الطلب؟'), findsOneWidget);
      await tap(tester, 'الخروج بدون حفظ');
      // Prices are still there after going back.
      expect(
          tester.widget<TextFormField>(input('copperPrice')).controller!.text,
          '485.5');
    });
  }

  testWidgets('an incomplete order line cannot be exported', (tester) async {
    await open(tester, _sizes['desktop']!);
    await openOrder(tester);
    await tester.enterText(find.byType(EditableText).at(0), 'A1');
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('تصدير'));
    await tester.pumpAndSettle();
    expect(find.text('اكتب كمية أكبر من صفر.'), findsOneWidget);
    expect(find.text('تصدير التقرير'), findsNothing);
  });

  testWidgets('empty prices are refused', (tester) async {
    await open(tester, _sizes['small phone']!);
    await tap(tester, 'النحاس');
    await tap(tester, 'المنتجات والأسعار');
    await tap(tester, 'عرض جدول الأسعار');
    expect(find.text('اكتب رقمًا'), findsNWidgets(2));
  });

  testWidgets('a failed load offers a retry', (tester) async {
    await open(tester, _sizes['small phone']!);
    products.failing = true;
    await openPrices(tester, 'النحاس');
    await tap(tester, 'عرض جدول الأسعار');
    expect(find.text('تعذر تحميل المنتجات'), findsOneWidget);
    products.failing = false;
    await tap(tester, 'إعادة المحاولة');
    expect(find.textContaining('716.64'), findsOneWidget);
  });

  testWidgets('signing out returns to the login page', (tester) async {
    await open(tester, _sizes['small phone']!);
    await tester.tap(find.byIcon(Icons.logout));
    await tester.pumpAndSettle();
    await tap(tester, 'تسجيل الخروج');
    expect(auth.current, isNull);
    expect(input('password'), findsOneWidget);
  });

  testWidgets('large text still fits on a small phone', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.4;
    await open(tester, _sizes['small phone']!);
    await openPrices(tester, 'النحاس');
    await tap(tester, 'عرض جدول الأسعار');
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    await tap(tester, 'إضافة منتج جديد');
  });
}
