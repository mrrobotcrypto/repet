import 'package:flutter_test/flutter_test.dart';
import 'package:repet/main.dart';

void main() {
  testWidgets('App should load', (WidgetTester tester) async {
    await tester.pumpWidget(const RepetApp());
    expect(find.byType(RepetApp), findsOneWidget);
  });
}
