import 'package:flutter/material.dart';

import '../../../core/theme/siamois_colors.dart';
import '../../../core/widgets/ui/siamois_picker_field.dart';
import 'person_directory_store.dart';
import 'person_option.dart';
import 'project_form_models.dart';

String _personLabel(PersonOption person, Map<int, PersonOption>? byId) {
  final resolved = PersonOption.resolve(person, directoryById: byId);
  if (resolved != null && resolved.hasDisplayName) return resolved.display;
  return person.display;
}

SiamoisPickerItem _personItem(PersonOption p, Map<int, PersonOption>? byId) =>
    SiamoisPickerItem(
      key: '${p.id}',
      label: _personLabel(p, byId),
      leading: const CircleAvatar(
        radius: 16,
        backgroundColor: SiamoisColors.primaryContainer,
        child: Icon(
          Icons.person_outline_rounded,
          size: 18,
          color: SiamoisColors.primary,
        ),
      ),
    );

SiamoisPickerLoader _personLoader(
  PersonDirectoryStore directory,
  int organizationId,
  Map<int, PersonOption>? byId,
  Map<String, PersonOption> known,
) {
  return (query) async {
    final result = await directory.search(
      organizationId: organizationId,
      query: query,
    );
    for (final p in result.items) {
      known['${p.id}'] = p;
    }
    return SiamoisPickerResult(
      result.items.map((p) => _personItem(p, byId)).toList(),
      note: result.fromCache ? 'Annuaire local (hors ligne possible).' : null,
    );
  };
}

/// Sélection d'une personne de l'organisation.
class ProjectFormPersonAutocomplete extends StatelessWidget {
  const ProjectFormPersonAutocomplete({
    super.key,
    required this.field,
    required this.directory,
    required this.organizationId,
    this.value,
    required this.onChanged,
    this.directoryById,
    this.isRequired = false,
  });

  final ProjectFormField field;
  final PersonDirectoryStore directory;
  final int organizationId;
  final PersonOption? value;
  final ValueChanged<PersonOption?> onChanged;
  final Map<int, PersonOption>? directoryById;
  final bool isRequired;

  @override
  Widget build(BuildContext context) {
    final known = <String, PersonOption>{
      if (value != null) '${value!.id}': value!,
    };
    return SiamoisPickerField(
      label: field.label,
      isRequired: isRequired,
      selected: [if (value != null) _personItem(value!, directoryById)],
      searchLabel: 'Rechercher une personne',
      emptyMessage: 'Aucune personne trouvée.',
      loadOptions:
          _personLoader(directory, organizationId, directoryById, known),
      onChanged: (list) =>
          onChanged(list.isEmpty ? null : known[list.first.key]),
    );
  }
}

/// Sélection multiple de personnes.
class ProjectFormPersonMultiSelector extends StatelessWidget {
  const ProjectFormPersonMultiSelector({
    super.key,
    required this.field,
    required this.directory,
    required this.organizationId,
    required this.selected,
    required this.onChanged,
    this.directoryById,
    this.isRequired = false,
  });

  final ProjectFormField field;
  final PersonDirectoryStore directory;
  final int organizationId;
  final List<PersonOption> selected;
  final ValueChanged<List<PersonOption>> onChanged;
  final Map<int, PersonOption>? directoryById;
  final bool isRequired;

  @override
  Widget build(BuildContext context) {
    final known = <String, PersonOption>{
      for (final p in selected) '${p.id}': p,
    };
    return SiamoisPickerField(
      label: field.label,
      multiple: true,
      isRequired: isRequired,
      requiredMessage: 'Sélectionnez au moins une personne',
      selected: selected.map((p) => _personItem(p, directoryById)).toList(),
      searchLabel: 'Rechercher une personne',
      emptyMessage: 'Aucune personne trouvée.',
      loadOptions:
          _personLoader(directory, organizationId, directoryById, known),
      onChanged: (list) => onChanged([
        for (final i in list)
          if (known[i.key] != null) known[i.key]!,
      ]),
    );
  }
}
