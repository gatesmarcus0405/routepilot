import 'package:flutter_test/flutter_test.dart';
import 'package:routepilot/main.dart';

void main() {
  testWidgets('RoutePilot opens successfully', (WidgetTester tester) async {
    await tester.pumpWidget(const RoutePilotApp());

    expect(find.text('RoutePilot'), findsOneWidget);
    expect(find.text('Scan Route Sheet'), findsOneWidget);
  });
}
