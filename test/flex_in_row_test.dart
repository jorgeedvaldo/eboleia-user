import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_sharing_user_app/features/parcel/widgets/tolltip_widget.dart';

/// U-R10's blank parcel sheet: TollTipWidget (a Row with a Flexible label) sat directly in
/// another Row, i.e. with unbounded width, which throws while building; in release that is
/// a grey/blank area. It must be given a bounded width (Expanded) where it sits in a Row.
void main() {
  Widget host(Widget child) => MaterialApp(home: Scaffold(body: Row(children: [child, const Text('x')])));

  testWidgets('TollTipWidget directly in a Row fails to lay out', (tester) async {
    await tester.pumpWidget(host(const TollTipWidget(title: 'delivery_details', showInsight: false)));
    expect(tester.takeException(), isNotNull);
  });

  testWidgets('TollTipWidget in Expanded inside a Row lays out', (tester) async {
    await tester.pumpWidget(host(const Expanded(child: TollTipWidget(title: 'delivery_details', showInsight: false))));
    expect(tester.takeException(), isNull);
  });
}
