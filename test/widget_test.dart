
import 'package:flutter_test/flutter_test.dart';
import '../lib/main.dart';

void main() {
  testWidgets('SafeHer app loads', (tester) async {
    await tester.pumpWidget(const SafeHerApp());

    expect(find.text('SafeHer Women Safety App'), findsOneWidget);
  });
}
