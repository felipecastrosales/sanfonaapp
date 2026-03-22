import 'package:flutter_test/flutter_test.dart';
import 'package:sanfonaapp/main.dart';

void main() {
  testWidgets('App mostra título da sanfona', (WidgetTester tester) async {
    await tester.pumpWidget(const SanfonaApp());
    expect(find.text('Sanfona POC'), findsOneWidget);
  });
}
