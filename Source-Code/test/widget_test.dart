import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:homebase/app.dart';
import 'package:homebase/models/fall_hazard_check.dart';
import 'package:homebase/models/home_room.dart';
import 'package:homebase/screens/reports_screen.dart';
import 'package:homebase/theme/app_theme.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('fall hazard checks cover default and custom rooms', () {
    const roomSpecificChecks = {
      HomeRoom.bedroom: 'bedside_light',
      HomeRoom.bathroom: 'bath_mat',
      HomeRoom.kitchen: 'kitchen_spills',
      HomeRoom.stairs: 'stair_handrail',
      HomeRoom.livingRooms: 'living_paths',
    };
    const commonChecks = [
      'clear_path',
      'secure_rugs',
      'clear_cords',
      'good_lighting',
      'dry_floor',
    ];

    for (final room in HomeRoom.defaultNames) {
      final checkIds = FallHazardChecks.forRoom(room)
          .map((check) => check.id)
          .toList();
      expect(checkIds, containsAll(commonChecks));
      expect(checkIds, contains(roomSpecificChecks[room]));
      expect(
        FallHazardChecks.forRoom(room)
            .every((check) => check.solution.trim().isNotEmpty),
        isTrue,
      );
    }

    final customCheckIds = FallHazardChecks.forRoom('Garage')
        .map((check) => check.id)
        .toList();
    expect(customCheckIds, containsAll(commonChecks));
    expect(
      FallHazardChecks.forRoom('Garage')
          .every((check) => check.solution.trim().isNotEmpty),
      isTrue,
    );
  });

  testWidgets('Reports distinguish completed and pending room audits', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'homebase.fall_checks.Bedroom': FallHazardChecks.forRoom(HomeRoom.bedroom)
          .map((check) => check.id)
          .toList(),
      'homebase.fall_checks.Bathroom': ['clear_path'],
    });

    await tester.pumpWidget(
      MaterialApp(
        home: ReportsScreen(
          tasks: const [],
          rooms: HomeRoom.defaultNames,
          refreshToken: 0,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Completed audits'), 200);

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('completed-audit-count')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('pending-audit-count')),
        matching: find.text('4'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('audit-status-Bedroom')),
        matching: find.text('Completed'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('audit-status-Bathroom')),
        matching: find.text('Pending'),
      ),
      findsOneWidget,
    );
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
    await tester.scrollUntilVisible(find.text('Get started'), 200);
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    expect(
      (await SharedPreferences.getInstance()).getString('homebase.user_option'),
      'agingParent',
    );
    expect(
      (await SharedPreferences.getInstance()).getBool(
        'homebase.onboarding_seen',
      ),
      isTrue,
    );
    expect(find.text('HOMEBASE'), findsOneWidget);
    expect(find.text('A little more at home.'), findsNothing);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Audit'), findsOneWidget);
    expect(find.text('Fix List'), findsOneWidget);
    expect(find.text('Reports'), findsOneWidget);
    expect(find.text('Welcome home.'), findsOneWidget);
    expect(find.text('Audit summary'), findsOneWidget);
    expect(find.text('1 of 3 tasks complete'), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).labelBehavior,
      NavigationDestinationLabelBehavior.alwaysShow,
    );

    await tester.tap(find.text('Audit').last);
    await tester.pumpAndSettle();
    expect(find.text('Home audit'), findsOneWidget);
    await tester.tap(find.text('Add room'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Garage');
    await tester.tap(find.text('Create room'));
    await tester.pumpAndSettle();
    expect(
      (await SharedPreferences.getInstance()).getStringList(
        'homebase.custom_rooms',
      ),
      contains('Garage'),
    );

    await tester.scrollUntilVisible(find.text('Bedroom'), 200);
    await tester.tap(find.text('Bedroom'));
    await tester.pumpAndSettle();
    expect(find.text('Room audit'), findsOneWidget);
    expect(find.text('Add details'), findsOneWidget);
    const roomDetails = 'Bedroom next to the hallway bathroom.';
    await tester.tap(find.text('Add details'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), roomDetails);
    await tester.tap(find.text('Save details'));
    await tester.pumpAndSettle();
    expect(
      (await SharedPreferences.getInstance()).getString(
        'homebase.room_details.Bedroom',
      ),
      roomDetails,
    );
    expect(find.text(roomDetails), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Fall hazard checklist'), 200);
    expect(find.text('Fall hazard checklist'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Add photo').first, 200);
    expect(find.text('Add photo'), findsWidgets);
    const walkwaysCheck = 'Walkways are clear of clutter and obstacles.';
    await tester.scrollUntilVisible(find.text(walkwaysCheck), 200);
    final clearPathSolutions = find.descendant(
      of: find.byKey(const ValueKey('fall-hazard-clear_path')),
      matching: find.text('Practical solutions'),
    );
    await tester.tap(clearPathSolutions);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Remove loose items and rearrange furniture'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(find.text(walkwaysCheck), 200);
    await tester.tap(find.text(walkwaysCheck));
    await tester.pumpAndSettle();
    expect(
      (await SharedPreferences.getInstance()).getStringList(
        'homebase.fall_checks.Bedroom',
      ),
      contains('clear_path'),
    );
    final clearPathHighRisk = find.byKey(
      const ValueKey('risk-clear_path-high'),
    );
    await tester.scrollUntilVisible(clearPathHighRisk, 200);
    await tester.tap(clearPathHighRisk);
    await tester.pumpAndSettle();
    expect(
      (await SharedPreferences.getInstance()).getString(
        'homebase.fall_risk.Bedroom.clear_path',
      ),
      'high',
    );
    const rugNote = 'The rug edge curls near the bed.';
    await tester.scrollUntilVisible(
      find.text('Rugs and mats are secure and lie flat.'),
      200,
    );
    final addRugNoteButton = find.descendant(
      of: find.byKey(const ValueKey('fall-hazard-secure_rugs')),
      matching: find.text('Add note'),
    );
    await tester.scrollUntilVisible(addRugNoteButton, 200);
    await tester.tap(addRugNoteButton);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), rugNote);
    await tester.tap(find.text('Save note'));
    await tester.pumpAndSettle();
    expect(
      (await SharedPreferences.getInstance()).getString(
        'homebase.fall_notes.Bedroom.secure_rugs',
      ),
      rugNote,
    );
    await tester.scrollUntilVisible(
      find.text('A bedside light is within easy reach.'),
      200,
    );
    expect(find.text('A bedside light is within easy reach.'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Change the bed sheets'), 200);
    expect(find.text('Change the bed sheets'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Bedroom'), 200);
    await tester.tap(find.text('Bedroom'));
    await tester.pumpAndSettle();
    expect(find.text(roomDetails), findsOneWidget);
    expect(find.text('Edit details'), findsOneWidget);
    await tester.scrollUntilVisible(find.text(walkwaysCheck), 200);
    expect(
      tester
          .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
          .any((tile) => tile.value == true),
      isTrue,
    );
    await tester.scrollUntilVisible(clearPathHighRisk, 200);
    expect(tester.widget<ChoiceChip>(clearPathHighRisk).selected, isTrue);
    await tester.scrollUntilVisible(find.text('Note: $rugNote'), 200);
    expect(find.text('Note: $rugNote'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Fix List').last);
    await tester.pumpAndSettle();
    expect(find.text('Fix list'), findsOneWidget);
    await tester.tap(find.text('Hazards'));
    await tester.pumpAndSettle();
    expect(find.text('Hazards to fix'), findsOneWidget);
    expect(find.text('Daily safety reminder'), findsOneWidget);
    final hazardListScrollable = find
        .descendant(
          of: find.byKey(const ValueKey('hazard-fix-list-scroll-view')),
          matching: find.byType(Scrollable),
        )
        .first;
    expect(find.text('9:00 AM'), findsOneWidget);
    expect(
      tester
          .widget<SwitchListTile>(
            find.byKey(const ValueKey('safety-reminder-toggle')),
          )
          .value,
      isFalse,
    );
    await tester.scrollUntilVisible(
      find.text('Rugs and mats are secure and lie flat.'),
      200,
      scrollable: hazardListScrollable,
    );
    expect(find.text('Rugs and mats are secure and lie flat.'), findsWidgets);
    expect(find.text('Schedule re-check'), findsWidgets);
    expect(
      find.textContaining('The rug edge curls near the bed.'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('hazard-room-filter')), findsOneWidget);
    expect(find.byKey(const ValueKey('hazard-risk-filter')), findsOneWidget);
    final roomFilter = find.byKey(const ValueKey('hazard-room-filter'));
    await tester.ensureVisible(roomFilter);
    await tester.tap(roomFilter);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bedroom').last);
    await tester.pumpAndSettle();
    expect(find.text('Showing 6 of 43 unresolved hazards'), findsOneWidget);

    final riskFilter = find.byKey(const ValueKey('hazard-risk-filter'));
    await tester.ensureVisible(riskFilter);
    await tester.tap(riskFilter);
    await tester.pumpAndSettle();
    await tester.tap(find.text('High').last);
    await tester.pumpAndSettle();
    expect(find.text('No hazards match these filters'), findsOneWidget);
    final clearFilters = find.byKey(const ValueKey('hazard-clear-filters'));
    await tester.ensureVisible(clearFilters);
    await tester.tap(clearFilters);
    await tester.pumpAndSettle();

    final hazardSearch = find.byKey(const ValueKey('hazard-search'));
    await tester.ensureVisible(hazardSearch);
    await tester.enterText(hazardSearch, 'rug edge curls');
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('fix-hazard-Bedroom-secure_rugs')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('fix-hazard-Bedroom-clear_cords')),
      findsNothing,
    );
    await tester.tap(find.byKey(const ValueKey('hazard-search-clear')));
    await tester.pumpAndSettle();

    final bedroomRugFix = find.byKey(
      const ValueKey('fix-hazard-Bedroom-secure_rugs'),
    );
    final bedroomRugFixScrollable = find
        .ancestor(of: bedroomRugFix, matching: find.byType(Scrollable))
        .first;
    await tester.scrollUntilVisible(
      bedroomRugFix,
      200,
      scrollable: bedroomRugFixScrollable,
    );
    final markRugComplete = find.descendant(
      of: bedroomRugFix,
      matching: find.text('Mark repair complete'),
    );
    await tester.scrollUntilVisible(
      markRugComplete,
      200,
      scrollable: bedroomRugFixScrollable,
    );
    await tester.ensureVisible(markRugComplete);
    await tester.pumpAndSettle();
    await tester.tap(markRugComplete);
    await tester.pumpAndSettle();
    expect(
      (await SharedPreferences.getInstance()).getStringList(
        'homebase.fall_checks.Bedroom',
      ),
      contains('secure_rugs'),
    );
    expect(bedroomRugFix, findsNothing);
    await tester.tap(find.text('Tasks'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    expect(find.text('Garage'), findsOneWidget);
    await tester.tap(find.text('Garage'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Reports').last);
    await tester.pumpAndSettle();
    expect(find.text('TASK COMPLETION'), findsOneWidget);
    expect(find.text('Home safety audit'), findsOneWidget);
    expect(find.text('2 of 44 items checked'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('2/7 checked'), 200);
    expect(find.text('2/7 checked'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const HomebaseApp());
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pumpAndSettle();
    expect(find.text('Welcome home.'), findsOneWidget);
    await tester.tap(find.text('Audit').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Garage'), 200);
    expect(find.text('Garage'), findsOneWidget);
  });

  testWidgets('Tasks screen supports filtering and adding a task', (
    tester,
  ) async {
    await tester.pumpWidget(const HomebaseApp());
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('My Home'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Get started'), 200);
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Fix List').last);
    await tester.pumpAndSettle();
    expect(find.text('Fix list'), findsOneWidget);

    await tester.tap(find.text('Add').last);
    await tester.pumpAndSettle();
    final addTaskButton = find.widgetWithText(FilledButton, 'Add task');
    expect(tester.widget<FilledButton>(addTaskButton).onPressed, isNull);
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    expect(find.text('Stairs'), findsOneWidget);
    expect(find.text('Living Rooms'), findsWidgets);
    await tester.tap(find.text('Stairs'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Take out the recycling',
    );
    await tester.pump();
    expect(tester.widget<FilledButton>(addTaskButton).onPressed, isNotNull);
    await tester.tap(find.text('Add task'));
    await tester.pumpAndSettle();
    expect(find.text('Add task'), findsNothing);

    expect(find.text('Take out the recycling'), findsOneWidget);
    expect(find.text('Stairs'), findsOneWidget);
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
