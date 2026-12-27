import 'package:ees_calculator/config/app_settings.dart';
import 'package:ees_calculator/Back%20End/Services/number_parser.dart';
import 'package:ees_calculator/Front%20End/theme/app_theme.dart';
import 'package:ees_calculator/Front%20End/widgets/name_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A field with its label above it.
class LabelledField extends StatelessWidget {
  const LabelledField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.helper,
    this.unit,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.focusNode,
    this.textInputAction = TextInputAction.next,
    this.keyboardType,
    this.inputFormatters,
    this.textDirection,
    this.autofillHints,
    this.obscureText = false,
    this.suffixIcon,
    this.maxLines = 1,
    this.enabled = true,
  });

  /// A number typed in Western or Arabic digits.
  factory LabelledField.number({
    Key? key,
    required String label,
    required TextEditingController controller,
    String? unit,
    String? hint,
    String? helper,
    FormFieldValidator<String>? validator,
    ValueChanged<String>? onChanged,
    ValueChanged<String>? onSubmitted,
    TextInputAction textInputAction = TextInputAction.next,
  }) =>
      LabelledField(
        key: key,
        label: label,
        controller: controller,
        unit: unit,
        hint: hint,
        helper: helper,
        validator: validator,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        textInputAction: textInputAction,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [numberInput],
        textDirection: TextDirection.ltr,
      );

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? helper;
  final String? unit;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final FocusNode? focusNode;
  final TextInputAction textInputAction;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final TextDirection? textDirection;
  final Iterable<String>? autofillHints;
  final bool obscureText;
  final Widget? suffixIcon;
  final int maxLines;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    // Digits start on the left in both languages, so the unit goes on the
    // right: that is the start of the field in Arabic and the end in English.
    final unitAtEnd =
        unit != null && Directionality.of(context) == TextDirection.ltr;
    final unitText = unit == null
        ? null
        : Padding(
            padding: const EdgeInsetsDirectional.symmetric(horizontal: 14),
            child: ExcludeSemantics(
              child: Text(unit!,
                  style: TextStyle(fontSize: 14, color: EesColors.muted)),
            ),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: Text(label,
              style: const TextStyle(
                  fontSize: 15, height: 1.5, fontWeight: FontWeight.w600)),
        ),
        const SizedBox(height: 6),
        Semantics(
          label: unit == null ? label : tr('$label، $unit', '$label, $unit'),
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) => TextFormField(
              controller: controller,
              focusNode: focusNode,
              enabled: enabled,
              validator: validator,
              onChanged: onChanged,
              onFieldSubmitted: onSubmitted,
              textInputAction: textInputAction,
              keyboardType: keyboardType,
              inputFormatters: inputFormatters,
              // A name follows its own direction, on the side where the page
              // starts.
              textDirection: textDirection ?? directionOf(controller.text),
              textAlign: textDirection == TextDirection.ltr ||
                      Directionality.of(context) == TextDirection.ltr
                  ? TextAlign.left
                  : TextAlign.right,
              autofillHints: autofillHints,
              obscureText: obscureText,
              maxLines: maxLines,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              style: const TextStyle(fontSize: 17),
              decoration: InputDecoration(
                hintText: hint,
                helperText: helper,
                helperMaxLines: 3,
                helperStyle: TextStyle(fontSize: 13, color: EesColors.muted),
                suffixIcon: suffixIcon ?? (unitAtEnd ? unitText : null),
                suffixIconConstraints:
                    unitAtEnd ? const BoxConstraints() : null,
                prefixIcon: unitAtEnd ? null : unitText,
                prefixIconConstraints: const BoxConstraints(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Digits in any of the supported scripts, plus decimal marks.
final TextInputFormatter numberInput =
    FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩۰-۹.,٫٬]'));

/// Checks a number and explains what is wrong with it.
FormFieldValidator<String> numberRule({
  bool allowZero = false,
  bool whole = false,
  bool optional = false,
}) =>
    (text) {
      final input = text?.trim() ?? '';
      if (input.isEmpty) {
        return optional ? null : tr('اكتب رقمًا', 'Enter a number');
      }
      final value = parseNumber(input);
      if (value == null) {
        return tr('الرقم غير صحيح', 'This number is not valid');
      }
      if (whole && parseWholeNumber(input) == null) {
        return tr('اكتب رقمًا صحيحًا بدون كسور', 'Enter a whole number');
      }
      if (!allowZero && value <= 0) {
        return tr('اكتب رقمًا أكبر من صفر', 'Enter a number above zero');
      }
      return null;
    };
