import 'package:ees_calculator/config/app_settings.dart';
import 'package:ees_calculator/Back%20End/Models/order.dart';
import 'package:ees_calculator/Back%20End/Services/number_parser.dart';
import 'package:ees_calculator/Back%20End/Services/pricing.dart';
import 'package:ees_calculator/Front%20End/customerrequests.dart';
import 'package:ees_calculator/Front%20End/pricesenteringpage.dart';
import 'package:ees_calculator/Front%20End/theme/app_theme.dart';
import 'package:ees_calculator/Front%20End/widgets/app_services.dart';
import 'package:ees_calculator/Front%20End/widgets/feedback.dart';
import 'package:ees_calculator/Front%20End/widgets/page_frame.dart';
import 'package:ees_calculator/Front%20End/widgets/name_text.dart';
import 'package:flutter/material.dart';

/// Saved orders: open one, start a new one, or build a new one from old ones.
///
/// With [picking] it only lets the person choose orders, and returns them.
class OrdersPage extends StatefulWidget {
  const OrdersPage({
    super.key,
    required this.metal,
    required this.username,
    this.picking = false,
  });

  final CableMetal metal;
  final String username;
  final bool picking;

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  final _search = TextEditingController();
  final _selected = <String>{};
  List<Order>? _orders;
  String? _problem;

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
    if (_problem != null) setState(() => _problem = null);
    try {
      final orders = await AppServices.of(context)
          .orders
          .getOrders()
          .timeout(const Duration(seconds: 25));
      if (mounted) setState(() => _orders = orders);
    } catch (e) {
      debugPrint('Loading orders failed: $e');
      if (mounted) {
        setState(() => _problem = isPermissionProblem(e)
            ? tr(
                'قواعد قاعدة البيانات لا تسمح بقراءة الطلبات. تواصل مع المسؤول.',
                'The database rules do not allow reading orders. Contact your administrator.')
            : tr('تحقق من اتصال الإنترنت ثم حاول مرة أخرى.',
                'Check your internet connection and try again.'));
      }
    }
  }

  List<Order> get _visible {
    final query = _search.text.trim().toLowerCase();
    return [
      for (final order in _orders ?? const <Order>[])
        if (query.isEmpty ||
            order.customerName.toLowerCase().contains(query) ||
            order.reference.toLowerCase().contains(query) ||
            order.lines.any((l) =>
                l.code.toLowerCase().contains(query) ||
                l.description.toLowerCase().contains(query)))
          order,
    ];
  }

  void _toggle(Order order) => setState(() {
        if (!_selected.remove(order.id)) _selected.add(order.id);
      });

  void _push(Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  void _startNew([List<Order> templates = const []]) =>
      _push(PricesEnteringPage(
        metal: widget.metal,
        username: widget.username,
        templates: templates,
        onSaved: _orderSaved,
      ));

  void _open(Order order) => _push(CustomerRequestPage(
        metal: widget.metal,
        username: widget.username,
        prices: order.prices,
        order: order,
        onSaved: _orderSaved,
      ));

  void _orderSaved() {
    if (!mounted) return;
    setState(_selected.clear);
    _load();
  }

  void _useSelected() {
    final chosen = [
      for (final order in _orders!)
        if (_selected.contains(order.id)) order,
    ];
    widget.picking ? Navigator.pop(context, chosen) : _startNew(chosen);
  }

  @override
  Widget build(BuildContext context) {
    final phone = isPhone(context);
    return PageFrame(
      title: widget.picking
          ? tr('إضافة من طلبات سابقة', 'Add from old orders')
          : tr('طلبات العملاء', 'Customer orders'),
      metal: widget.metal,
      bottomBar: _selected.isEmpty ? null : _selectionBar(phone),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
                phone ? 16 : 24, phone ? 14 : 22, phone ? 16 : 24, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: TextField(
                          controller: _search,
                          onChanged: (_) => setState(() {}),
                          style: const TextStyle(fontSize: 16),
                          decoration: InputDecoration(
                            hintText: tr('ابحث بالعميل أو الصنف',
                                'Search by customer or item'),
                            prefixIcon: const Icon(Icons.search),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (!widget.picking) ...[
                    const SizedBox(width: 12),
                    BusyButton(
                        label: tr('طلب جديد', 'New order'),
                        icon: Icons.add,
                        onPressed: _startNew),
                  ],
                ]),
                const SizedBox(height: 10),
                Text(
                  widget.picking
                      ? tr('حدد طلبًا أو أكثر لإضافة أصنافها.',
                          'Select one or more orders to add their items.')
                      : tr(
                          'افتح طلبًا لتعديله، أو حدد طلبًا أو أكثر لتبدأ منها طلبًا جديدًا.',
                          'Open an order to edit it, or select one or more to start a new order from them.'),
                  style: TextStyle(fontSize: 15, color: EesColors.muted),
                ),
                const SizedBox(height: 12),
                Expanded(child: _content(phone)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(bool phone) {
    if (_problem != null) {
      return EmptyState(
        icon: Icons.cloud_off_outlined,
        title: tr('تعذر تحميل الطلبات', 'Could not load the orders'),
        body: _problem!,
        actionLabel: tr('إعادة المحاولة', 'Try again'),
        onAction: _load,
      );
    }
    if (_orders == null) return const SkeletonRows(rowHeight: 84);
    if (_orders!.isEmpty) {
      return EmptyState(
        icon: Icons.receipt_long_outlined,
        title: tr('لا توجد طلبات محفوظة بعد', 'No saved orders yet'),
        body: tr('احفظ أول طلب لتجده هنا وتستخدمه لاحقًا كقالب.',
            'Save your first order to find it here and reuse it later.'),
        actionLabel: widget.picking ? null : tr('طلب جديد', 'New order'),
        onAction: _startNew,
      );
    }
    final visible = _visible;
    if (visible.isEmpty) {
      return EmptyState(
        icon: Icons.search_off,
        title: tr('لا توجد نتائج', 'No results'),
        body: tr('جرّب اسم عميل أو صنفًا آخر.',
            'Try another customer name or item.'),
        actionLabel: tr('مسح البحث', 'Clear search'),
        onAction: () => setState(_search.clear),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: visible.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final order = visible[i];
        return _OrderCard(
          key: ValueKey(order.id),
          order: order,
          phone: phone,
          selected: _selected.contains(order.id),
          onToggle: () => _toggle(order),
          onOpen: widget.picking ? null : () => _open(order),
        );
      },
    );
  }

  Widget _selectionBar(bool phone) {
    final count = _selected.length;
    return Material(
      color: EesColors.navy,
      child: SafeArea(
        top: false,
        child: Padding(
          padding:
              EdgeInsets.symmetric(horizontal: phone ? 16 : 24, vertical: 12),
          child: Row(children: [
            Expanded(
              child: Text(
                tr('محدد: $count', 'Selected: $count'),
                style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Colors.white),
              ),
            ),
            if (phone)
              IconButton(
                onPressed: () => setState(_selected.clear),
                tooltip: tr('إلغاء التحديد', 'Clear selection'),
                color: Colors.white,
                icon: const Icon(Icons.close),
              )
            else
              TextButton(
                onPressed: () => setState(_selected.clear),
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                child: Text(tr('إلغاء التحديد', 'Clear selection')),
              ),
            const SizedBox(width: 8),
            BusyButton(
              label: widget.picking
                  ? tr('إضافة الأصناف', 'Add items')
                  : tr('طلب جديد من المحدد', 'New order from selected'),
              onPressed: _useSelected,
            ),
          ]),
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({
    super.key,
    required this.order,
    required this.phone,
    required this.selected,
    required this.onToggle,
    required this.onOpen,
  });

  final Order order;
  final bool phone;
  final bool selected;
  final VoidCallback onToggle;

  /// Null while choosing orders, when a tap selects the card instead.
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final date = order.createdAt;
    final items = order.lines
        .map((l) => l.description.isEmpty ? l.code : l.description)
        .join(tr('، ', ', '));
    final total = Text(
      tr('${formatNumber(order.cost)} ج.م', 'EGP ${formatNumber(order.cost)}'),
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
    );
    return Material(
      color: selected ? EesColors.selected : EesColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
            color: selected ? EesColors.accent : EesColors.line,
            width: selected ? 1.6 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen ?? onToggle,
        hoverColor: const Color(0x0C2B4FA3),
        focusColor: const Color(0x142B4FA3),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(6, 10, 16, 12),
          child: Row(children: [
            Checkbox(
              value: selected,
              onChanged: (_) => onToggle(),
              semanticLabel: tr('تحديد طلب ${order.customerName}',
                  'Select the order for ${order.customerName}'),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  NameText(order.customerName,
                      maxLines: 1,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w700)),
                  Text(
                    tr(
                        '${date.day}/${date.month}/${date.year}، '
                            '${_itemCount(order.lines.length)}',
                        '${date.day}/${date.month}/${date.year}, '
                            '${_itemCount(order.lines.length)}'),
                    style: TextStyle(fontSize: 14, color: EesColors.muted),
                  ),
                  NameText(items,
                      maxLines: 1,
                      style: TextStyle(fontSize: 14, color: EesColors.muted)),
                  if (phone) total,
                ],
              ),
            ),
            if (!phone) ...[const SizedBox(width: 16), total],
          ]),
        ),
      ),
    );
  }

  static String _itemCount(int n) => switch (n) {
        1 => tr('صنف واحد', '1 item'),
        2 => tr('صنفان', '2 items'),
        >= 3 && <= 10 => tr('$n أصناف', '$n items'),
        _ => tr('$n صنفًا', '$n items'),
      };
}
