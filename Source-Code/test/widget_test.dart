import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:homebase/app.dart';
import 'package:homebase/theme/app_theme.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Homebase shell and household navigation render', (tester) async {
    await tester.pumpWidget(const HomebaseApp());
    expect(find.text('A little more at home.'), findsOneWidget);
    expect(
      Theme.of(tester.element(find.text('HOMEBASE'))).colorScheme.primary,
      AppTheme.orange,
    );

    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pumpAndSettle();

    expect(find.text('A little easier to care for home.'), findsOneWidget);
    expect(find.text('My Home'), findsOneWidget);
    expect(find.text('Aging Parent'), findsOneWidget);
    expect(find.text('Client'), findsOneWidget);
    await tester.tap(find.text('Aging Parent'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Get started'));
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    expect(
      (await SharedPreferences.getInstance()).getString('homebase.user_option'),
      'agingParent',
    );
    expect(
      (await SharedPreferences.getInstance())
          .getBool('homebase.onboarding_seen'),
      isTrue,
    );
    expect(find.text('HOMEBASE'), findsOneWidget);
    expect(find.text('A little more at home.'), findsNothing);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Tasks'), findsOneWidget);
    expect(find.text('Spaces'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('Welcome home.'), findsOneWidget);
    expect(find.text('Audit summary'), findsOneWidget);
    expect(find.text('1 of 3 tasks complete'), findsOneWidget);

    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    expect(find.text('Aging Parent'), findsOneWidget);
  });

  testWidgets('Tasks screen supports filtering and adding a task',
      (tester) async {
    await tester.pumpWidget(const HomebaseApp());
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('My Home'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Get started'));
    await tester.tap(find.text('Get started'));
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
