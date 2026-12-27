import 'package:ees_calculator/Front%20End/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// A large choice: picture on top or beside, name, and what it leads to.
class ChoiceTile extends StatelessWidget {
  const ChoiceTile({
    super.key,
    required this.art,
    required this.title,
    required this.body,
    required this.onTap,
  });

  final Widget art;
  final String title;
  final String body;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final phone = isPhone(context);
    final text = Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style:
                  const TextStyle(fontSize: 21, fontWeight: FontWeight.w700)),
          Text(body,
              style: const TextStyle(fontSize: 15, color: EesColors.muted)),
        ],
      ),
    );
    return Material(
      color: EesColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: EesColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: phone
            ? ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 112),
                child: IntrinsicHeight(
                  child: Row(children: [
                    SizedBox(width: 104, height: double.infinity, child: art),
                    Expanded(child: text),
                  ]),
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [SizedBox(height: 150, child: art), text],
              ),
      ),
    );
  }
}

/// Side by side on wide screens, stacked on phones.
class ChoicePair extends StatelessWidget {
  const ChoicePair({super.key, required this.first, required this.second});
  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) => isPhone(context)
      ? Column(children: [first, const SizedBox(height: 14), second])
      : IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: first),
              const SizedBox(width: 20),
              Expanded(child: second),
            ],
          ),
        );
}
