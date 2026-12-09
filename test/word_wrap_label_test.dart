import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_sharing_user_app/common_widgets/word_wrap_label.dart';

void main() {
  Future<Text> pump(WidgetTester tester, String label, double textScale) async {
    await tester.pumpWidget(MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
      child: Directionality(textDirection: TextDirection.ltr, child: Center(child: SizedBox(
        width: 70, child: WordWrapLabel(label, style: const TextStyle(fontSize: 12)),
      ))),
    ));
    return tester.widget<Text>(find.byType(Text));
  }

  testWidgets('a word wider than the tile shrinks instead of breaking', (tester) async {
    final Text text = await pump(tester, 'Scheduledddddd Trip', 1.3);
    expect(text.style!.fontSize, lessThan(12));
    expect(tester.takeException(), isNull);
  });

  testWidgets('short words keep their size and wrap between words', (tester) async {
    final Text text = await pump(tester, 'Car Trip', 1.0);
    expect(text.style!.fontSize, 12);
  });
}
