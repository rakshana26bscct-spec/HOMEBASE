import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:homebase/app.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Homebase shell and household navigation render', (tester) async {
    await tester.pumpWidget(const HomebaseApp());
    expect(find.text('A little more at home.'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pumpAndSettle();

    expect(find.text('HOMEBASE'), findsOneWidget);
    expect(find.text('A little more at home.'), findsNothing);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Tasks'), findsOneWidget);
    expect(find.text('Spaces'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('Make yourself at home.'), findsOneWidget);
  });

  testWidgets('Tasks screen supports filtering and adding a task',
      (tester) async {
    await tester.pumpWidget(const HomebaseApp());
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tasks').last);
    await tester.pumpAndSettle();
    expect(find.text('Your to-dos'), findsOneWidget);

    await tester.tap(find.text('Add').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField),
      'Take out the recycling',
    );
    await tester.tap(find.text('Add task'));
    await tester.pumpAndSettle();

    expect(find.text('Take out the recycling'), findsOneWidget);
    expect(find.text('General'), findsOneWidget);
    expect(
      (await SharedPreferences.getInstance()).getString('homebase.tasks'),
      contains('Take out the recycling'),
    );

    await tester.tap(find.text('To do'));
    await tester.pumpAndSettle();
    expect(find.text('Take out the recycling'), findsOneWidget);
    expect(find.text('Clean the kitchen counters'), findsNothing);
  });
}
