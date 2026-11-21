import 'package:flutter/material.dart';

import '../../../core/widgets/ui/siamois_section_card.dart';
import '../../../core/widgets/ui/siamois_spacing.dart';
import 'project_form_layout.dart';

/// Section visuelle d’un panneau du formulaire projet.
class ProjectFormPanelSection extends StatelessWidget {
  const ProjectFormPanelSection({
    super.key,
    required this.panel,
    required this.fieldBuilder,
    this.isFirst = false,
  });

  final ProjectFormPanelLayout panel;
  final Widget Function(ProjectFormFieldSlot slot) fieldBuilder;

  /// Premier panneau de la liste : en-tête plus compact en haut.
  final bool isFirst;

  /// Construit la liste des panneaux avec le bon espacement du premier bloc.
  static List<Widget> buildList({
    required List<ProjectFormPanelLayout> panels,
    required Widget Function(ProjectFormFieldSlot slot) fieldBuilder,
  }) {
    return [
      for (var i = 0; i < panels.length; i++)
        ProjectFormPanelSection(
          panel: panels[i],
          isFirst: i == 0,
          fieldBuilder: fieldBuilder,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: SiamoisSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SiamoisFormSectionHeader(
            title: panel.displayTitle,
            isFirst: isFirst,
          ),
          ...panel.slots.map(
            (slot) => Padding(
              padding: const EdgeInsets.only(bottom: SiamoisSpacing.sm + 2),
              child: fieldBuilder(slot),
            ),
          ),
        ],
      ),
    );
  }
}
