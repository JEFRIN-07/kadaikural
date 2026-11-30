
import 'package:flutter_test/flutter_test.dart';
import 'package:kadaikural/main.dart';

void main() {
  testWidgets('KadaiKural dashboard loads', (tester) async {
    await tester.pumpWidget(const KadaiKuralApp());

    expect(find.text('KadaiKural'), findsOneWidget);
    expect(find.text('Vanakkam! 👋'), findsOneWidget);
    expect(find.text('YOUR VOICE ASSISTANT'), findsOneWidget);
  });
}
