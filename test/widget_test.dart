import 'package:flutter_test/flutter_test.dart';
import 'package:weinak/main.dart';

void main() {
  testWidgets('App launches smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const WeinakApp());
    expect(find.text('وين موقعك؟'), findsOneWidget);
  });
}
