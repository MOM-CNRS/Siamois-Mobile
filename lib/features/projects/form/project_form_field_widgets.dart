import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/siamois_colors.dart';
import '../../../core/widgets/ui/siamois_picker_field.dart';
import '../../../core/widgets/ui/siamois_select_field.dart';
import '../vocabulary_models.dart';
import 'project_form_models.dart';

export 'project_form_date_input.dart';

class ProjectFormTextInput extends StatelessWidget {
  const ProjectFormTextInput({
    super.key,
    required this.field,
    required this.controller,
    this.validator,
    this.isRequired,
    this.maxLines = 1,
  });

  final ProjectFormField field;
  final TextEditingController controller;
  final String? Function(String?)? validator;
  final bool? isRequired;
  final int maxLines;

  bool get _required => isRequired ?? field.isRequired;

  @override
  Widget build(BuildContext context) {
    final isInteger = field.isIntegerInput;
    final isDecimal = field.isDecimalInput;
    final isNumber = isInteger || isDecimal;
    final isGeometry = field.isGeometryInput;

    return TextFormField(
      controller: controller,
      decoration: SiamoisFieldDecoration.forField(
        label: field.label,
        hint: isGeometry ? 'WKT ou EWKT, ex. POINT (652000 6862000)' : null,
        isRequired: _required,
      ),
      maxLines: isGeometry ? (maxLines < 2 ? 3 : maxLines) : maxLines,
      keyboardType: isDecimal
          ? const TextInputType.numberWithOptions(decimal: true, signed: true)
          : isInteger
              ? TextInputType.number
              : (isGeometry ? TextInputType.multiline : TextInputType.text),
      inputFormatters: isInteger
          ? [FilteringTextInputFormatter.digitsOnly]
          : isDecimal
              ? [FilteringTextInputFormatter.allow(RegExp(r'[-0-9.,]'))]
              : null,
      textCapitalization: isNumber
          ? TextCapitalization.none
          : field.valueBinding == 'name'
              ? TextCapitalization.sentences
              : TextCapitalization.none,
      autocorrect: !isNumber && field.valueBinding != 'identifier',
      validator: validator ??
          _defaultValidator(
            field,
            isInteger: isInteger,
            isDecimal: isDecimal,
            required: _required,
          ),
    );
  }

  String? Function(String?)? _defaultValidator(
    ProjectFormField field, {
    required bool isInteger,
    required bool isDecimal,
    required bool required,
  }) {
    if (isDecimal) {
      return (v) {
        final trimmed = v?.trim() ?? '';
        if (required && trimmed.isEmpty) {
          return '« ${field.label} » est obligatoire';
        }
        if (trimmed.isNotEmpty &&
            double.tryParse(trimmed.replaceAll(',', '.')) == null) {
          return '« ${field.label} » doit être un nombre';
        }
        return null;
      };
    }
    if (isInteger) {
      return (v) {
        final trimmed = v?.trim() ?? '';
        if (required && trimmed.isEmpty) {
          return '« ${field.label} » est obligatoire';
        }
        if (trimmed.isNotEmpty && int.tryParse(trimmed) == null) {
          return '« ${field.label} » doit être un nombre entier';
        }
        return null;
      };
    }
    if (required) {
      return (v) {
        if (v == null || v.trim().isEmpty) {
          return '« ${field.label} » est obligatoire';
        }
        return null;
      };
    }
    return null;
  }
}

/// Champ `BOOLEAN` : Oui / Non, et « Sans réponse » quand il n'est pas obligatoire.
class ProjectFormBooleanInput extends StatelessWidget {
  const ProjectFormBooleanInput({
    super.key,
    required this.field,
    required this.value,
    required this.onChanged,
    this.isRequired,
  });

  final ProjectFormField field;
  final bool? value;
  final ValueChanged<bool?> onChanged;
  final bool? isRequired;

  bool get _required => isRequired ?? field.isRequired;

  @override
  Widget build(BuildContext context) {
    return FormField<bool?>(
      initialValue: value,
      validator: _required
          ? (_) => value == null ? '« ${field.label} » est obligatoire' : null
          : null,
      builder: (state) => InputDecorator(
        decoration: SiamoisFieldDecoration.forField(
          label: field.label,
          isRequired: _required,
        ).copyWith(errorText: state.errorText),
        child: SegmentedButton<String>(
          segments: [
            const ButtonSegment(value: 'true', label: Text('Oui')),
            const ButtonSegment(value: 'false', label: Text('Non')),
            if (!_required)
              const ButtonSegment(value: 'null', label: Text('—')),
          ],
          selected: value != null
              ? {value.toString()}
              : _required
                  ? const <String>{}
                  : const {'null'},
          emptySelectionAllowed: _required,
          showSelectedIcon: false,
          onSelectionChanged: (selection) {
            final picked = selection.isEmpty ? null : selection.first;
            final next = switch (picked) {
              'true' => true,
              'false' => false,
              _ => null,
            };
            state.didChange(next);
            onChanged(next);
          },
        ),
      ),
    );
  }
}

class ProjectFormConceptDropdown extends StatelessWidget {
  const ProjectFormConceptDropdown({
    super.key,
    required this.field,
    required this.options,
    required this.value,
    required this.onChanged,
    this.isRequired,
  });

  final ProjectFormField field;
  final List<ConceptOption> options;
  final int? value;
  final ValueChanged<int?> onChanged;
  final bool? isRequired;

  bool get _required => isRequired ?? field.isRequired;

  @override
  Widget build(BuildContext context) {
    final items = _conceptItems(options, [if (value != null) value!]);
    final selected = items.where((i) => i.key == '$value').toList();
    return SiamoisPickerField(
      key: ValueKey('concept_${field.fieldId}_$value'),
      label: field.label,
      isRequired: _required,
      selected: selected,
      loadOptions: (q) async => filterPickerItems(items, q),
      onChanged: (list) =>
          onChanged(list.isEmpty ? null : int.tryParse(list.first.key)),
    );
  }
}

class ProjectFormConceptMultiSelector extends StatelessWidget {
  const ProjectFormConceptMultiSelector({
    super.key,
    required this.field,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.isRequired,
  });

  final ProjectFormField field;
  final List<ConceptOption> options;
  final List<int> selected;
  final ValueChanged<List<int>> onChanged;
  final bool? isRequired;

  bool get _required => isRequired ?? field.isRequired;

  @override
  Widget build(BuildContext context) {
    final items = _conceptItems(options, selected);
    final chosen = [
      for (final id in selected) ...items.where((i) => i.key == '$id'),
    ];
    return SiamoisPickerField(
      label: field.label,
      multiple: true,
      isRequired: _required,
      selected: chosen,
      emptyMessage: 'Aucune option disponible pour ce champ.',
      loadOptions: (q) async => filterPickerItems(items, q),
      onChanged: (list) => onChanged([
        for (final i in list)
          if (int.tryParse(i.key) != null) int.parse(i.key),
      ]),
    );
  }
}

/// Options de vocabulaire ; une valeur enregistrée absente de la liste reste
/// affichable.
List<SiamoisPickerItem> _conceptItems(
  List<ConceptOption> options,
  List<int> selectedIds,
) {
  final items = [
    for (final o in options) SiamoisPickerItem(key: '${o.id}', label: o.label),
  ];
  for (final id in selectedIds) {
    if (!items.any((i) => i.key == '$id')) {
      items.insert(
        0,
        SiamoisPickerItem(key: '$id', label: 'Valeur enregistrée'),
      );
    }
  }
  return items;
}

SiamoisPickerItem _spatialItem(SpatialUnitOption o) => SiamoisPickerItem(
      key: '${o.id}',
      label: o.label,
      subtitle: o.code,
      leading: const Icon(
        Icons.place_outlined,
        size: 20,
        color: SiamoisColors.primary,
      ),
    );

class ProjectFormSpatialAutocomplete extends StatelessWidget {
  const ProjectFormSpatialAutocomplete({
    super.key,
    required this.field,
    required this.organizationId,
    required this.search,
    this.value,
    required this.onChanged,
    this.onCreateNew,
    this.isRequired,
  });

  final ProjectFormField field;
  final int organizationId;
  final Future<List<SpatialUnitOption>> Function(String query) search;
  final SpatialUnitOption? value;
  final ValueChanged<SpatialUnitOption?> onChanged;
  final Future<SpatialUnitOption?> Function()? onCreateNew;
  final bool? isRequired;

  @override
  Widget build(BuildContext context) {
    final byKey = <String, SpatialUnitOption>{
      if (value != null) '${value!.id}': value!,
    };
    return SiamoisPickerField(
      label: field.label,
      isRequired: isRequired ?? field.isRequired,
      selected: [if (value != null) _spatialItem(value!)],
      minQueryLength: 2,
      searchLabel: 'Rechercher un lieu',
      loadOptions: (q) async {
        final results = await search(q);
        for (final r in results) {
          byKey['${r.id}'] = r;
        }
        return SiamoisPickerResult(results.map(_spatialItem).toList());
      },
      onChanged: (list) =>
          onChanged(list.isEmpty ? null : byKey[list.first.key]),
      onCreateNew: onCreateNew == null
          ? null
          : () async {
              final created = await onCreateNew!.call();
              if (created == null) return null;
              byKey['${created.id}'] = created;
              return _spatialItem(created);
            },
      createLabel: 'Nouveau lieu',
    );
  }
}

class ProjectFormSpatialMultiSelector extends StatelessWidget {
  const ProjectFormSpatialMultiSelector({
    super.key,
    required this.field,
    required this.search,
    required this.selected,
    required this.onChanged,
    this.onCreateNew,
    this.isRequired,
  });

  final ProjectFormField field;
  final Future<List<SpatialUnitOption>> Function(String query) search;
  final List<SpatialUnitOption> selected;
  final ValueChanged<List<SpatialUnitOption>> onChanged;
  final Future<SpatialUnitOption?> Function()? onCreateNew;
  final bool? isRequired;

  @override
  Widget build(BuildContext context) {
    final byKey = <String, SpatialUnitOption>{
      for (final s in selected) '${s.id}': s,
    };
    return SiamoisPickerField(
      label: field.label,
      multiple: true,
      isRequired: isRequired ?? field.isRequired,
      selected: selected.map(_spatialItem).toList(),
      minQueryLength: 2,
      searchLabel: 'Rechercher un lieu',
      loadOptions: (q) async {
        final results = await search(q);
        for (final r in results) {
          byKey['${r.id}'] = r;
        }
        return SiamoisPickerResult(results.map(_spatialItem).toList());
      },
      onChanged: (list) => onChanged([
        for (final i in list)
          if (byKey[i.key] != null) byKey[i.key]!,
      ]),
      onCreateNew: onCreateNew == null
          ? null
          : () async {
              final created = await onCreateNew!.call();
              if (created == null) return null;
              byKey['${created.id}'] = created;
              return _spatialItem(created);
            },
      createLabel: 'Nouveau lieu',
    );
  }
}
