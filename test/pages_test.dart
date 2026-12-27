import 'package:ees_calculator/Back%20End/Controllers/user_controller.dart';
import 'package:ees_calculator/Back%20End/Reports/report_data.dart';
import 'package:ees_calculator/config/app_settings.dart';
import 'package:ees_calculator/main.dart';
import 'package:firebase_core/firebase_core.dart';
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
late FakeOrders orders;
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
  orders = FakeOrders(sampleOrders);
  reports = FakeReports();
  await tester.pumpWidget(EesApp(
      start: () async {},
      auth: auth,
      products: products,
      orders: orders,
      reports: reports));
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

Future<void> openOrders(WidgetTester tester) async {
  await tap(tester, 'النحاس');
  await tap(tester, 'طلبات العملاء');
}

Future<void> typeOrderPrices(WidgetTester tester) async {
  await type(tester, 'copperPrice', '485.5');
  await type(tester, 'aluminiumPrice', '142');
  await type(tester, 'plasticPrice', '62');
  await tap(tester, 'كتابة بنود الطلب');
}

Future<void> save(WidgetTester tester) async {
  await tester.tap(find.text(tr('حفظ الطلب', 'Save order')));
  await tester.pumpAndSettle();
}

/// Lets a message that covers the bottom of the page go away.
Future<void> waitForMessage(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 6));
  await tester.pumpAndSettle();
}

/// Lines are built as they scroll into view.
Future<void> reveal(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(target, 120,
      scrollable: find.byType(Scrollable).first);
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}

/// Fails when a text on the page is still in Arabic. Names of the sample
/// people, customers and products are never translated.
void expectEnglish(String page) {
  final arabic = RegExp('[\u0600-\u06FF]');
  final data = [
    FakeAuth.user.name,
    'كابل خاص 2 × 10 مم²',
    'العربية',
    for (final d in sampleDocuments) d['productDescription'] as String,
    for (final o in sampleOrders.values) o['customerName'] as String,
    // The initial in the account button.
    FakeAuth.user.name.characters.first,
  ];
  String strip(String text) =>
      data.fold(text, (left, name) => left.replaceAll(name, ''));
  final left = <String>{};
  for (final element in find.byType(RichText).evaluate()) {
    left.add(strip((element.widget as RichText).text.toPlainText()));
  }
  for (final element in find.byType(Tooltip).evaluate()) {
    left.add(strip((element.widget as Tooltip).message ?? ''));
  }
  for (final element in find.byType(Semantics).evaluate()) {
    left.add(strip((element.widget as Semantics).properties.label ?? ''));
  }
  left.remove('ع'); // The language button on phones.
  expect(left.where(arabic.hasMatch), isEmpty, reason: page);
}

void main() {
  setUp(() {
    AppSettings.instance
      ..setLanguage(AppLanguage.arabic)
      ..setDark(false);
  });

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

    testWidgets('order: pick a product, save, reopen, export ($name)',
        (tester) async {
      await open(tester, size);
      await openOrders(tester);
      expect(find.text('مصنع الأمل'), findsOneWidget);
      await tap(tester, 'طلب جديد');
      await typeOrderPrices(tester);
      await save(tester);
      expect(find.text('اكتب اسم العميل قبل الحفظ.'), findsOneWidget);
      await type(tester, 'customer', 'عميل جديد');
      await save(tester);
      expect(find.text('أضف صنفًا واحدًا على الأقل.'), findsOneWidget);
      await waitForMessage(tester);

      await tap(tester, 'اختيار منتجات');
      await tap(tester, 'سلك نحاس معزول PVC مقاس 1.5 مم² أحمر');
      await tap(tester, 'إضافة إلى الطلب (1)');
      await waitForMessage(tester);
      expect(find.textContaining('أصناف بدون كمية: 1'), findsOneWidget);
      await save(tester);
      expect(orders.documents, hasLength(3), reason: 'no quantity yet');
      await waitForMessage(tester);

      // The quantity is the third field of a table row and of a card.
      final quantity = find.byWidgetPredicate((w) =>
          w is Semantics &&
          (w.properties.label == 'الكمية، البند 1' ||
              w.properties.label == 'الكمية'));
      await reveal(tester, quantity.first);
      await tester.enterText(
          find.descendant(
              of: quantity.first, matching: find.byType(EditableText)),
          '٢');
      await tester.pumpAndSettle();
      // Two coils at 716.64 each, as in the price table.
      expect(find.textContaining('1,433.29'), findsWidgets);
      await save(tester);
      expect(find.text('تم حفظ طلب عميل جديد.'), findsOneWidget);
      final saved = orders.documents['new-0']!;
      expect(saved['customerName'], 'عميل جديد');
      expect((saved['lines'] as List).single['quantity'], 2);

      await tester.tap(size.width < 760
          ? find.byIcon(Icons.download)
          : find.text('تصدير PDF أو Word'));
      await tester.pumpAndSettle();
      await tap(tester, 'للعميل');
      expect(find.textContaining('النسبة 0'), findsOneWidget);
      await tap(tester, 'حفظ ملف PDF');
      expect(reports.saved.single.$1.totals.single.value, '1,433.28 ج.م');
      expect(reports.saved.single.$1.details.map((d) => d.value),
          contains('عميل جديد'));
      await waitForMessage(tester);

      // Saved, so leaving asks nothing, and the list already shows it.
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
      expect(find.text('عميل جديد'), findsOneWidget);
      await tap(tester, 'عميل جديد');
      expect(find.text('تعديل طلب'), findsOneWidget);
      expect(find.textContaining('1,433.29'), findsWidgets);
      await type(tester, 'customer', 'اسم آخر');
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
      expect(find.text('الخروج من الطلب؟'), findsOneWidget);
    });

    testWidgets('order: built from several old orders ($name)', (tester) async {
      await open(tester, size);
      await openOrders(tester);
      for (var i = 0; i < 3; i++) {
        await tester.ensureVisible(find.byType(Checkbox).at(i));
        await tester.tap(find.byType(Checkbox).at(i));
        await tester.pumpAndSettle();
      }
      await tap(tester, 'طلب جديد من المحدد');
      // Prices start from the newest order.
      expect(
          tester.widget<TextFormField>(input('copperPrice')).controller!.text,
          '485.5');
      await tap(tester, 'كتابة بنود الطلب');
      expect(find.textContaining('أصناف بدون كمية: 2'), findsOneWidget);
      await type(tester, 'customer', 'عميل القالب');
      await save(tester);
      expect(orders.documents, hasLength(3));
      await waitForMessage(tester);

      for (final quantity in ['250', '20']) {
        await reveal(tester, find.widgetWithText(ActionChip, quantity));
        await tester.tap(find.widgetWithText(ActionChip, quantity).first);
        await tester.pumpAndSettle();
      }
      expect(find.textContaining('أصناف بدون كمية'), findsNothing);
      await save(tester);
      final lines = orders.documents['new-0']!['lines'] as List;
      expect({for (final l in lines) l['code']: l['quantity']},
          {'101': 250, '110': 20, 'X9': 15, '201': 8});
    });
  }

  testWidgets('a new product goes to the catalogue and the order',
      (tester) async {
    await open(tester, _sizes['desktop']!);
    await openOrders(tester);
    await tap(tester, 'طلب جديد');
    await typeOrderPrices(tester);
    await tap(tester, 'منتج جديد');
    await tap(tester, 'الألومنيوم');
    await type(tester, 'code', 'N1');
    await type(tester, 'description', 'كابل جديد');
    await type(tester, 'diameter', '2.5');
    await type(tester, 'ends', '10');
    await type(tester, 'metres', '500');
    await type(tester, 'plasticWeight', '40');
    await type(tester, 'twistingCost', '18');
    await tap(tester, 'حفظ المنتج');
    expect(products.documents['N1']!['materialType'], 'الومنيوم');
    expect(find.text('طلب جديد'), findsOneWidget);
    expect(find.text('N1'), findsOneWidget);
    expect(find.text('66.25'), findsOneWidget);
  });

  testWidgets('items of old orders are added once, and can be undone',
      (tester) async {
    await open(tester, _sizes['desktop']!);
    await openOrders(tester);
    await tap(tester, 'شركة النور للمقاولات');
    await tap(tester, 'من طلبات سابقة');
    await tap(tester, 'مؤسسة الفجر للكهرباء');
    await tap(tester, 'إضافة الأصناف');
    expect(find.text('تمت إضافة 1، و1 موجود بالفعل في الطلب.'), findsOneWidget);
    await waitForMessage(tester);
    expect(find.byIcon(Icons.delete_outline), findsNWidgets(3));
    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.delete_outline), findsNWidgets(2));
    await tester.tap(find.text('تراجع'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.delete_outline), findsNWidgets(3));
  });

  testWidgets('prices of a saved order can be changed', (tester) async {
    await open(tester, _sizes['small phone']!);
    await openOrders(tester);
    await tap(tester, 'مؤسسة الفجر للكهرباء');
    await tap(tester, 'تعديل الأسعار');
    await type(tester, 'editCopper', '500');
    await tap(tester, 'تطبيق');
    await save(tester);
    expect(orders.documents['o2']!['copperPrice'], 500);
    expect(orders.documents, hasLength(3));
  });

  testWidgets('refused by the database rules: says so and keeps the order',
      (tester) async {
    await open(tester, _sizes['small phone']!);
    await openOrders(tester);
    await tap(tester, 'مصنع الأمل');
    await type(tester, 'customer', 'اسم آخر');
    orders.problem =
        FirebaseException(plugin: 'firestore', code: 'permission-denied');
    await save(tester);
    expect(find.textContaining('لا تسمح بحفظ الطلبات'), findsOneWidget);
    orders.problem = null;
    await save(tester);
    expect(orders.documents['o3']!['customerName'], 'اسم آخر');
  });

  for (final MapEntry(key: name, value: size) in _sizes.entries) {
    testWidgets('every page in English and dark mode ($name)', (tester) async {
      AppSettings.instance
        ..setLanguage(AppLanguage.english)
        ..setDark(true);
      await open(tester, size, signedIn: false);
      await tap(tester, 'Sign in');
      expectEnglish('login');
      await type(tester, 'email', 'a@b.com');
      await type(tester, 'password', 'secret');
      await tap(tester, 'Sign in');
      expectEnglish('home');
      await tester.tap(find.byTooltip('Account'));
      await tester.pumpAndSettle();
      expectEnglish('account menu');
      await tester.tapAt(const Offset(5, 400));
      await tester.pumpAndSettle();

      await tap(tester, 'Copper');
      expectEnglish('tasks');
      await tap(tester, 'Products and prices');
      await tap(tester, 'Show the price table');
      expectEnglish('prices');
      await type(tester, 'metalPrice', '485.5');
      await type(tester, 'plasticPrice', '62');
      await tap(tester, 'Show the price table');
      expect(find.textContaining('716.64'), findsOneWidget);
      if (size.width < 760) {
        await tester.tap(find.byType(ExpansionTile).first);
        await tester.pumpAndSettle();
      }
      expectEnglish('price table');
      await tester.tap(find.byIcon(Icons.download));
      await tester.pumpAndSettle();
      expectEnglish('export');
      await tap(tester, 'العربية');
      await tap(tester, 'Save PDF file');
      expect(reports.saved.single.$1.title, 'تقرير تكلفة منتجات النحاس');
      expectEnglish('after an Arabic report');
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
      await tap(tester, 'Add a new product');
      await tap(tester, 'Save product');
      expectEnglish('new product');
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.byIcon(Icons.arrow_back));
        await tester.pumpAndSettle();
      }

      await tap(tester, 'Customer orders');
      expectEnglish('orders');
      for (var i = 0; i < 2; i++) {
        await tester.ensureVisible(find.byType(Checkbox).at(i));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(Checkbox).at(i));
        await tester.pumpAndSettle();
      }
      expectEnglish('selected orders');
      await tap(tester, 'New order from selected');
      expectEnglish('order prices');
      await tap(tester, 'Continue to items');
      await save(tester);
      expectEnglish('order without a customer');
      await type(tester, 'customer', 'Delta');
      await save(tester);
      expectEnglish('incomplete order');
      await waitForMessage(tester);
      await tap(tester, 'Edit prices');
      expectEnglish('edit prices');
      await tap(tester, 'Cancel');
      await tap(tester, 'Choose products');
      expectEnglish('product picker');
      await tap(tester, 'Cancel');
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
      expectEnglish('leave the order');
    });
  }

  for (final MapEntry(key: name, value: size) in _sizes.entries) {
    testWidgets('the switches are in sight on every page ($name)',
        (tester) async {
      void expectSwitches() {
        expect(find.byTooltip('English').hitTestable(), findsOneWidget);
        expect(find.byTooltip('الوضع الداكن').hitTestable(), findsOneWidget);
      }

      await open(tester, size, signedIn: false);
      expectSwitches();
      await tester.pumpWidget(const SizedBox());
      await open(tester, size);
      expectSwitches();
      await tap(tester, 'النحاس');
      expectSwitches();
      await tap(tester, 'طلبات العملاء');
      expectSwitches();
      await tap(tester, 'مصنع الأمل');
      expectSwitches();
    });
  }

  testWidgets('switching language and colours keeps what was typed',
      (tester) async {
    await open(tester, _sizes['desktop']!);
    await openOrders(tester);
    await tap(tester, 'مصنع الأمل');
    await type(tester, 'customer', 'Typed name');
    for (final choice in ['English', 'Dark mode']) {
      await tester.tap(find.byTooltip(choice));
      await tester.pumpAndSettle();
    }
    expect(find.text('Edit order'), findsOneWidget);
    expect(find.text('Typed name'), findsOneWidget);
    expect(find.text('مصنع الأمل'), findsNothing);
    expectEnglish('order, switched while open');
    final page = tester.element(find.text('Edit order'));
    expect(Directionality.of(page), TextDirection.ltr);
    expect(Theme.of(page).brightness, Brightness.dark);

    AppSettings.instance.load();
    expect(AppSettings.instance.language, AppLanguage.english);
    expect(AppSettings.instance.dark, true);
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
    await tester.tap(find.byTooltip('الحساب'));
    await tester.pumpAndSettle();
    await tap(tester, 'تسجيل الخروج');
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
