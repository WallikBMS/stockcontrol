import 'package:flutter_test/flutter_test.dart';
import 'package:stockcontrol/main.dart';
void main() {
 testWidgets('shows Supabase setup instructions when keys are absent', (tester) async {
  await tester.pumpWidget(const StockControlApp());
  expect(find.text('StockControl'), findsOneWidget);
  expect(find.textContaining('Подключение Supabase'), findsOneWidget);
 });
}
