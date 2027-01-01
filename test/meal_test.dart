import "package:shared_preferences/shared_preferences.dart";
import 'package:flutter_test/flutter_test.dart';
import 'package:foodlens/meal.dart';
import 'package:foodlens/main.dart';

void main() {
  test('edits scale every nutrient and totals', () {
    final items = <Json>[
      {'grams': 50, 'calories': 100, 'protein': 2, 'carbs': 12, 'fat': 4},
    ];
    expect(total(items, 'protein'), 1);
    items.first['grams'] = 200;
    expect([for (final k in fields) total(items, k)], [200, 4, 24, 8]);
  });
  testWidgets('offline entry opens without a provider', (tester) async {
    SharedPreferences.setMockInitialValues({'welcomed': true});
    await tester.pumpWidget(const FoodLens());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enter manually'));
    await tester.pumpAndSettle();
    expect(find.text('Food name'), findsOneWidget);
  });
}
