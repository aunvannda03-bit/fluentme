import 'package:fluentme/app.dart';
import 'package:fluentme/data/app_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Widget> buildApp([Map<String, Object> initial = const {}]) async {
  SharedPreferences.setMockInitialValues(initial);
  final prefs = await SharedPreferences.getInstance();
  return ProviderScope(overrides: [prefsProvider.overrideWithValue(prefs)], child: const FluentMeApp());
}

void main() {
  testWidgets('new learner goes from splash through setup to the home screen', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    await tester.pumpWidget(await buildApp());
    await tester.pumpAndSettle();

    expect(find.text('Get Started'), findsOneWidget);
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    expect(find.text("Let's set up your learning"), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Sokha');
    await tester.scrollUntilVisible(
      find.text('Continue'),
      300,
      scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Choose Your Academy'), findsOneWidget);
    await tester.tap(find.text('Go to my daily plan'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Sokha'), findsWidgets);
    expect(find.text('Daily Learning Goal'), findsOneWidget);
    expect(find.text('60 minutes'), findsOneWidget);
  });

  testWidgets('returning learner opens on home and can switch tabs', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    await tester.pumpWidget(await buildApp({'fm.profile': '{"name":"Dara","onboarded":true}'}));
    await tester.pumpAndSettle();

    expect(find.text('Daily Learning Goal'), findsOneWidget);
    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    expect(find.text('Weekly Activity'), findsOneWidget);

    await tester.tap(find.text('Academies'));
    await tester.pumpAndSettle();
    expect(find.text('IELTS Preparation'), findsOneWidget);
  });
}
