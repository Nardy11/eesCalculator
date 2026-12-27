import 'package:ees_calculator/config/app_settings.dart';
import 'package:ees_calculator/Back%20End/Models/products.dart';
import 'package:ees_calculator/Back%20End/Services/number_parser.dart';
import 'package:ees_calculator/Back%20End/Services/order_templates.dart';
import 'package:ees_calculator/Front%20End/theme/app_theme.dart';
import 'package:ees_calculator/Front%20End/widgets/app_services.dart';
import 'package:ees_calculator/Front%20End/widgets/feedback.dart';
import 'package:ees_calculator/Front%20End/widgets/name_text.dart';
import 'package:flutter/material.dart';

/// Lets the person choose saved products. Products whose [productKey] is in
/// [alreadyAdded] cannot be chosen again.
Future<List<Products>?> pickProducts(
  BuildContext context, {
  required Set<String> alreadyAdded,
}) {
  final picker = _ProductPicker(alreadyAdded: alreadyAdded);
  return isPhone(context)
      ? showModalBottomSheet<List<Products>>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          backgroundColor: EesColors.card,
          builder: (context) => Padding(
            padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(context).bottom),
            child: FractionallySizedBox(heightFactor: .94, child: picker),
          ),
        )
      : showDialog<List<Products>>(
          context: context,
          builder: (_) => Dialog(
            backgroundColor: EesColors.card,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: SizedBox(width: 640, height: 620, child: picker),
          ),
        );
}

class _ProductPicker extends StatefulWidget {
  const _ProductPicker({required this.alreadyAdded});
  final Set<String> alreadyAdded;

  @override
  State<_ProductPicker> createState() => _ProductPickerState();
}

class _ProductPickerState extends State<_ProductPicker> {
  final _search = TextEditingController();

  /// In the order they were chosen.
  final _chosen = <Products>[];
  List<Products>? _products;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_failed) setState(() => _failed = false);
    try {
      final products = await AppServices.of(context)
          .products
          .getAllProducts()
          .timeout(const Duration(seconds: 25));
      if (mounted) setState(() => _products = products);
    } catch (e) {
      debugPrint('Loading products failed: $e');
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(tr('اختيار منتجات', 'Choose products'),
                style:
                    const TextStyle(fontSize: 21, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontSize: 16),
              decoration: InputDecoration(
                hintText:
                    tr('ابحث بالكود أو الوصف', 'Search by code or description'),
                prefixIcon: const Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(child: _content()),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: BusyButton(
                  label: _chosen.isEmpty
                      ? tr('إضافة إلى الطلب', 'Add to order')
                      : tr('إضافة إلى الطلب (${_chosen.length})',
                          'Add to order (${_chosen.length})'),
                  onPressed: _chosen.isEmpty
                      ? null
                      : () => Navigator.pop(context, _chosen),
                ),
              ),
              const SizedBox(width: 10),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(tr('إلغاء', 'Cancel')),
              ),
            ]),
          ],
        ),
      );

  Widget _content() {
    if (_failed) {
      return EmptyState(
        icon: Icons.cloud_off_outlined,
        title: tr('تعذر تحميل المنتجات', 'Could not load the products'),
        body: tr('تحقق من اتصال الإنترنت ثم حاول مرة أخرى.',
            'Check your internet connection and try again.'),
        actionLabel: tr('إعادة المحاولة', 'Try again'),
        onAction: _load,
      );
    }
    if (_products == null) return const SkeletonRows(rowHeight: 56);
    final query = _search.text.trim().toLowerCase();
    final visible = [
      for (final p in _products!)
        if (query.isEmpty ||
            p.code.toLowerCase().contains(query) ||
            p.productDescription.toLowerCase().contains(query))
          p,
    ];
    if (visible.isEmpty) {
      return EmptyState(
        icon: Icons.search_off,
        title: tr('لا توجد منتجات', 'No products'),
        body: tr('جرّب بحثًا آخر، أو أضف منتجًا جديدًا من صفحة الطلب.',
            'Try another search, or add a new product from the order page.'),
      );
    }
    return Material(
      color: Colors.transparent,
      child: ListView.separated(
        itemCount: visible.length,
        separatorBuilder: (_, __) => Divider(height: 1, color: EesColors.line),
        itemBuilder: (_, i) {
          final product = visible[i];
          final added = widget.alreadyAdded
              .contains(productKey(lineFromProduct(product)));
          return CheckboxListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            controlAffinity: ListTileControlAffinity.leading,
            value: added || _chosen.contains(product),
            onChanged: added
                ? null
                : (_) => setState(() {
                      if (!_chosen.remove(product)) _chosen.add(product);
                    }),
            title: NameText(product.productDescription,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            subtitle: Text(
              added
                  ? tr('موجود في الطلب', 'Already in the order')
                  : tr(
                      'كود ${product.code}، ${product.metal.label}، '
                          '${formatCompact(product.numberOfMeters)} متر',
                      'Code ${product.code}, ${product.metal.label.toLowerCase()}, '
                          '${formatCompact(product.numberOfMeters)} m'),
              style: TextStyle(fontSize: 14, color: EesColors.muted),
            ),
          );
        },
      ),
    );
  }
}
