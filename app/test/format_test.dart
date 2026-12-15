import 'package:estufa/ui/core/format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('inteiro sai sem casa decimal', () {
    expect(formatDecimal(28), '28');
    expect(formatDecimal(28.0), '28');
  });

  test('decimal sai com vírgula e uma casa', () {
    expect(formatDecimal(27.5), '27,5');
    expect(formatDecimal(25.34), '25,3');
  });
}
