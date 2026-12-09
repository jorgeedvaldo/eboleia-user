import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/common_widgets/material_bridge_widget.dart';
import 'package:ride_sharing_user_app/helper/get_material_route_helper.dart';
import 'package:ride_sharing_user_app/theme/dark_theme.dart';
import 'package:ride_sharing_user_app/theme/light_theme.dart';

/// Mirrors the GetMaterialApp setup in main.dart (material_ui Theme + MaterialBridgeWidget in
/// the builder) and checks that material_ui widgets work inside GetX routes.
Widget _app({bool dark = false}) => GetMaterialApp(
      navigatorKey: Get.key,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => Theme(
        data: dark ? darkTheme : lightTheme,
        child: MaterialBridgeWidget(child: child!),
      ),
      home: const Scaffold(body: SizedBox.expand()),
    );

Widget _content(String label) => Container(
      color: Colors.white,
      padding: const EdgeInsets.all(16),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        InkWell(onTap: () {}, child: Text('$label ink')),
        const TextField(),
        TextButton(onPressed: () {}, child: Text('$label button')),
      ]),
    );

void main() {
  tearDown(Get.reset);

  testWidgets('snackbar through Get.context finds a ScaffoldMessenger', (tester) async {
    await tester.pumpWidget(_app());
    ScaffoldMessenger.of(Get.context!).showSnackBar(const SnackBar(content: Text('hello')));
    await tester.pumpAndSettle();
    expect(find.text('hello'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('material_ui widgets inside Get.materialBottomSheet', (tester) async {
    await tester.pumpWidget(_app());
    Get.materialBottomSheet(_content('sheet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('sheet ink'));
    await tester.enterText(find.byType(TextField), 'abc');
    await tester.tap(find.text('sheet button'));
    await tester.pump();
    expect(find.text('abc'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('material_ui widgets inside Get.materialDialog, barrier still dismisses', (tester) async {
    await tester.pumpWidget(_app());
    Get.materialDialog(Center(child: SizedBox(width: 300, child: _content('dialog'))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('dialog ink'));
    await tester.enterText(find.byType(TextField), 'xyz');
    await tester.pump();
    expect(find.text('xyz'), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('dialog ink'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Get.isDarkMode follows the material_ui theme', (tester) async {
    await tester.pumpWidget(_app(dark: true));
    expect(Get.isDarkMode, isTrue);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    expect(Get.isDarkMode, isFalse);
  });
}
