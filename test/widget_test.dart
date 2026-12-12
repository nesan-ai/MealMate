import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mealmate/main.dart';

void main() {
  testWidgets('MealMate displays main navigation', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('MealMate'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Search'), findsOneWidget);
    expect(find.text('Favorites'), findsOneWidget);
    expect(find.byIcon(Icons.info_outline), findsOneWidget);
  });
}
