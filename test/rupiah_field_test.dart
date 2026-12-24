import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lumoney/shared/widgets/rupiah_field.dart';

void main() {
  testWidgets('nominal field uses in-app keypad without system IME', (
    tester,
  ) async {
    final amountCtrl = TextEditingController();
    final nameCtrl = TextEditingController();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                RupiahField(
                  controller: amountCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nominal (Rp)',
                    prefixText: 'Rp ',
                  ),
                ),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Nama'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(RupiahField));
    await tester.pumpAndSettle();

    expect(find.text('Selesai'), findsOneWidget);
    expect(tester.testTextInput.isVisible, isFalse);

    await tester.tap(find.text('1'));
    await tester.pump();
    await tester.tap(find.text('2'));
    await tester.pump();
    await tester.tap(find.text('000'));
    await tester.pump();
    expect(amountCtrl.text, '12.000');

    await tester.tap(find.byIcon(Icons.backspace_outlined));
    await tester.pump();
    expect(amountCtrl.text, '1.200');

    await tester.tap(find.text('Selesai'));
    await tester.pumpAndSettle();
    expect(find.text('Selesai'), findsNothing);
    expect(amountCtrl.text, '1.200');

    await tester.tap(find.byType(TextField).last);
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);
  });

  testWidgets('keypad handles leading zero and long-press clear', (
    tester,
  ) async {
    final ctrl = TextEditingController(text: '0');

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RupiahField(
            controller: ctrl,
            decoration: const InputDecoration(labelText: 'Nominal (Rp)'),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(TextFormField));
    await tester.pumpAndSettle();

    await tester.tap(find.text('5'));
    await tester.pump();
    expect(ctrl.text, '5');

    await tester.tap(find.text('000'));
    await tester.pump();
    expect(ctrl.text, '5.000');

    await tester.longPress(find.byIcon(Icons.backspace_outlined));
    await tester.pump();
    expect(ctrl.text, '');

    await tester.tap(find.text('0').last);
    await tester.pump();
    expect(ctrl.text, '0');
  });
}
