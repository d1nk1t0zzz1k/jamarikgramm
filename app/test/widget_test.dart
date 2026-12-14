import 'package:flutter_test/flutter_test.dart';
import 'package:jamarikgramm/main.dart';

void main() {
  testWidgets('shows Jamarikgramm branding', (tester) async {
    await tester.pumpWidget(const JamarikgrammApp());
    expect(find.text('Jamarikgramm'), findsOneWidget);
  });
}
