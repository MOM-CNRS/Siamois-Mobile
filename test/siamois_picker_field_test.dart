import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siamois_mobile/core/widgets/ui/siamois_picker_field.dart';

const _all = [
  SiamoisPickerItem(key: '1', label: 'Fosse'),
  SiamoisPickerItem(key: '2', label: 'Mur'),
  SiamoisPickerItem(key: '3', label: 'Foyer'),
];

Widget _host({
  required bool multiple,
  required List<SiamoisPickerItem> selected,
  required ValueChanged<List<SiamoisPickerItem>> onChanged,
}) {
  return MaterialApp(
    home: Scaffold(
      body: SiamoisPickerField(
        label: 'Nature',
        multiple: multiple,
        selected: selected,
        loadOptions: (q) async => filterPickerItems(_all, q),
        onChanged: onChanged,
      ),
    ),
  );
}

void main() {
  testWidgets('unique : la recherche filtre et le choix ferme la modale',
      (tester) async {
    List<SiamoisPickerItem>? result;
    await tester.pumpWidget(
      _host(multiple: false, selected: const [], onChanged: (l) => result = l),
    );
    await tester.tap(find.text('Choisir…'));
    await tester.pumpAndSettle();
    expect(find.text('Mur'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'fo');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Mur'), findsNothing);

    await tester.tap(find.text('Foyer'));
    await tester.pumpAndSettle();
    expect(result?.map((e) => e.key), ['3']);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('multiple : chaque (dé)sélection est appliquée immédiatement',
      (tester) async {
    List<SiamoisPickerItem>? result;
    await tester.pumpWidget(
      _host(
        multiple: true,
        selected: [_all[0]],
        onChanged: (l) => result = l,
      ),
    );
    await tester.tap(find.text('Fosse'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mur'));
    await tester.pumpAndSettle();
    expect(result?.map((e) => e.key), ['1', '2']);

    await tester.tap(find.text('Fosse').last);
    await tester.pumpAndSettle();
    expect(result?.map((e) => e.key), ['2']);
  });
}
