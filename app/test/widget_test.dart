import 'package:flutter_test/flutter_test.dart';

import 'package:estufa/app.dart';

void main() {
  testWidgets('App opens on the home screen', (tester) async {
    await tester.pumpWidget(const App());

    expect(find.text('Miniestufa Inteligente'), findsOneWidget);
  });
}
