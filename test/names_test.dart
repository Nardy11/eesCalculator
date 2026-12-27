import 'package:ees_calculator/Front%20End/widgets/name_text.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a name reads in the direction of its first letter', () {
    expect(directionOf('سلك نحاس PVC مقاس 1.5'), TextDirection.rtl);
    expect(directionOf('2mm copper wire'), TextDirection.ltr);
    expect(directionOf('3 × 2.5'), isNull);
    expect(directionOf(''), isNull);
  });
}
