import 'package:flutter/widgets.dart';

/// The direction of a name someone typed, from its first letter. Names are not
/// translated, so an Arabic one also appears on English pages, and mixed with
/// numbers it is only readable in its own direction.
TextDirection? directionOf(String name) {
  final letter = RegExp(r'[A-Za-z\u0600-\u06FF]').firstMatch(name)?[0];
  if (letter == null) return null;
  return letter.codeUnitAt(0) >= 0x0600 ? TextDirection.rtl : TextDirection.ltr;
}

/// A product or customer name. Reads in its own direction, but sits on the side
/// where the page starts.
class NameText extends StatelessWidget {
  const NameText(this.name, {super.key, this.style, this.maxLines});
  final String name;
  final TextStyle? style;
  final int? maxLines;

  @override
  Widget build(BuildContext context) => Text(
        name,
        style: style,
        maxLines: maxLines,
        overflow: maxLines == null ? null : TextOverflow.ellipsis,
        textDirection: directionOf(name),
        textAlign: Directionality.of(context) == TextDirection.rtl
            ? TextAlign.right
            : TextAlign.left,
      );
}
