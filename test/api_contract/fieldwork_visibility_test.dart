import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:siamois_mobile/core/config/fieldwork_mode.dart';
import 'package:siamois_mobile/features/projects/form/project_form_models.dart';

Map<String, dynamic> _field(int id, String label, {bool required = false}) => {
      'fieldId': id,
      'label': label,
      'answerType': 'TEXT',
      if (required) 'isRequired': true,
    };

ProjectFormDefinition _definition() {
  final layout = [
    {
      'name': 'common.header.general',
      'rows': [
        {
          'columns': [
            {'fieldId': 1}, // flag absent : affiché
            {'fieldId': 2, 'fieldwork': false}, // masqué
            {'fieldId': 3, 'fieldwork': false, 'isRequired': true}, // requis
          ],
        },
      ],
    },
    {
      'name': 'autres.section',
      'rows': [
        {
          'columns': [
            {'fieldId': 4, 'fieldwork': false},
          ],
        },
      ],
    },
  ];
  return ProjectFormDefinition.fromApiData({
    'data': {
      'form': {'layoutJson': jsonEncode(layout)},
      'fields': {
        '1': _field(1, 'Visible par défaut'),
        '2': _field(2, 'Bureau'),
        '3': _field(3, 'Requis bureau'),
        '4': _field(4, 'Autre bureau'),
      },
    },
  });
}

List<int> _ids(List<dynamic> panels) => [
      for (final p in panels)
        for (final s in p.slots) s.field.fieldId as int,
    ];

void main() {
  tearDown(() => FieldworkMode.onlyFieldwork = true);

  test('par défaut, seuls les champs terrain ou obligatoires sont affichés', () {
    final def = _definition();
    expect(_ids(def.visiblePanels()), [1, 3]);
    expect(_ids(def.panelsForCreate()), [1, 3]);
    // Un panneau dont tous les champs sont masqués disparaît.
    expect(def.visiblePanels().length, 1);
  });

  test('tous les champs restent dans la définition (stockage complet)', () {
    final def = _definition();
    expect(def.fields.map((f) => f.fieldId).toList(), [1, 2, 3, 4]);
    expect(def.fieldsById.length, 4);
  });

  test('le mode complet affiche tout', () {
    FieldworkMode.onlyFieldwork = false;
    expect(_ids(_definition().visiblePanels()), [1, 2, 3, 4]);
  });
}
