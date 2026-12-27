import 'package:ees_calculator/config/app_settings.dart';
import 'package:ees_calculator/Back%20End/Services/number_parser.dart';
import 'package:ees_calculator/Front%20End/theme/app_theme.dart';
import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:flutter/material.dart';

/// Whether the database rules refused the request.
bool isPermissionProblem(Object error) =>
    error is FirebaseException && error.code == 'permission-denied';

enum MessageKind { success, error, info }

void showMessage(
  BuildContext context,
  String text, {
  MessageKind kind = MessageKind.info,
  SnackBarAction? action,
}) {
  final (icon, color) = switch (kind) {
    MessageKind.success => (Icons.check_circle_outline, EesColors.successFill),
    MessageKind.error => (Icons.error_outline, EesColors.errorFill),
    MessageKind.info => (Icons.info_outline, EesColors.blue),
  };
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      backgroundColor: color,
      width: isPhone(context) ? null : 460,
      duration: const Duration(seconds: 5),
      action: action,
      content: Row(children: [
        Icon(icon, color: Colors.white),
        const SizedBox(width: 12),
        Expanded(child: Text(text)),
      ]),
    ));
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
  String? cancelLabel,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
        content: Text(body, style: const TextStyle(fontSize: 16)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(cancelLabel ?? tr('إلغاء', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    ) ??
    false;

/// A button that shows progress and cannot be pressed twice.
class BusyButton extends StatelessWidget {
  const BusyButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.icon,
    this.style,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final IconData? icon;
  final ButtonStyle? style;

  @override
  Widget build(BuildContext context) => FilledButton(
        onPressed: busy ? null : onPressed,
        style: style ?? boltButton,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (busy) ...[
              const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2.4, color: EesColors.navy),
              ),
              const SizedBox(width: 10),
            ] else if (icon != null) ...[
              Icon(icon, size: 21),
              const SizedBox(width: 10),
            ],
            Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
          ],
        ),
      );
}

/// Shown in place of content that is empty or failed to load.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 44, color: EesColors.sky),
                const SizedBox(height: 14),
                Text(title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(body,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, color: EesColors.muted)),
                if (actionLabel != null) ...[
                  const SizedBox(height: 20),
                  FilledButton(onPressed: onAction, child: Text(actionLabel!)),
                ],
              ],
            ),
          ),
        ),
      );
}

/// Grey rows that pulse while the products load.
class SkeletonRows extends StatefulWidget {
  const SkeletonRows({super.key, required this.rowHeight});
  final double rowHeight;

  @override
  State<SkeletonRows> createState() => _SkeletonRowsState();
}

class _SkeletonRowsState extends State<SkeletonRows>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.disableAnimationsOf(context)
        ? _controller.stop()
        : _controller.repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        label: tr('جارٍ تحميل المنتجات', 'Loading'),
        child: FadeTransition(
          opacity: Tween(begin: .45, end: 1.0).animate(_controller),
          child: ListView.separated(
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 12,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, __) => Container(
              height: widget.rowHeight,
              decoration: BoxDecoration(
                color: EesColors.tint,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ),
      );
}

/// A number that counts to its new value when it changes.
class AnimatedNumber extends StatelessWidget {
  const AnimatedNumber(this.value, {super.key, this.unit, required this.style});

  final double value;

  /// A currency: after the number in Arabic, before it in English.
  final String? unit;
  final TextStyle style;

  String _withUnit(double number) =>
      tr('${formatNumber(number)} $unit', '$unit ${formatNumber(number)}');

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(end: value),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        builder: (context, shown, _) => FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            unit == null ? formatNumber(shown) : _withUnit(shown),
            semanticsLabel:
                unit == null ? formatNumber(value) : _withUnit(value),
            maxLines: 1,
            style: style,
          ),
        ),
      );
}

/// A label with its value at the other end of the line.
class ValueLine extends StatelessWidget {
  const ValueLine(this.label, this.value, {super.key, this.strong = false});

  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Expanded(
              child: Text(label,
                  style: TextStyle(
                      fontSize: 15,
                      color: strong ? EesColors.ink : EesColors.muted,
                      fontWeight: strong ? FontWeight.w600 : null)),
            ),
            const SizedBox(width: 12),
            Text(value,
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: strong ? FontWeight.w700 : FontWeight.w500)),
          ],
        ),
      );
}
