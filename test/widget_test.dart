import 'package:flutter_test/flutter_test.dart';
import 'package:get_the_discipline/core/state/gtd_controller.dart';
import 'package:get_the_discipline/main.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Ilk acilista 3 adimli kurulum ekrani acilir ve atlanabilir', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final controller = GtdController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(GtdApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Başlangıç tarihin ne?'), findsOneWidget);

    await tester.tap(find.text('Atla'));
    await tester.pumpAndSettle();

    expect(find.text('GET THE DISCIPLINE'), findsOneWidget);
    expect(find.text('TEMİZ SÜRE'), findsOneWidget);
    expect(find.text('KRİZ'), findsOneWidget);
  });
}
