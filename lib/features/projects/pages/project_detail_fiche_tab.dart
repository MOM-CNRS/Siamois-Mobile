import 'package:flutter/material.dart';

import '../../../core/widgets/ui/siamois_spacing.dart';
import '../vocabulary_models.dart';
import '../form/project_detail_mapper.dart';
import '../form/project_form_models.dart';
import '../form/project_form_panel_section.dart';
import '../form/project_form_readonly_widgets.dart';

/// Onglet Fiche : champs du formulaire en lecture seule.
class ProjectDetailFicheTab extends StatelessWidget {
  const ProjectDetailFicheTab({
    super.key,
    required this.project,
    required this.definition,
    this.vocabByCode = const {},
  });

  final Map<String, dynamic> project;
  final ProjectFormDefinition definition;
  final Map<String, List<ConceptOption>> vocabByCode;

  bool _isMultiline(ProjectFormField field, String? value) {
    switch (field.normalizedType) {
      case ProjectAnswerType.selectMultipleSpatialUnitTree:
      case ProjectAnswerType.selectMultiple:
      case ProjectAnswerType.selectMultiplePhase:
      case ProjectAnswerType.selectMultipleRecordingUnit:
        return true;
      default:
        return (value ?? '').contains('\n');
    }
  }

  @override
  Widget build(BuildContext context) {
    final mapper = ProjectDetailMapper(project, vocabByCode: vocabByCode);

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        SiamoisSpacing.pageHorizontal,
        SiamoisSpacing.md,
        SiamoisSpacing.pageHorizontal,
        SiamoisSpacing.xxl,
      ),
      children: [
        ...ProjectFormPanelSection.buildList(
          panels: definition.panelsWithoutCodeField(),
          fieldBuilder: (slot) {
            final field = slot.field;
            final value = mapper.displayValue(field);
            return ProjectFormReadOnlyField(
              label: field.label,
              value: value,
              hint: field.hint,
              multiline: _isMultiline(field, value),
            );
          },
        ),
      ],
    );
  }
}
