import 'package:flutter_test/flutter_test.dart';
import 'package:cinema_app/main.dart';

void main() {
  testWidgets('app boots', (tester) async {
    await tester.pumpWidget(const LayarApp());
  });
}
