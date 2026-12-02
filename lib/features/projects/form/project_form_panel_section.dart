import 'package:flutter/material.dart';

import '../../../core/widgets/ui/siamois_section_card.dart';
import '../../../core/widgets/ui/siamois_spacing.dart';
import 'project_form_layout.dart';

/// Section visuelle d’un panneau du formulaire projet.
class ProjectFormPanelSection extends StatefulWidget {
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
  State<ProjectFormPanelSection> createState() =>
      _ProjectFormPanelSectionState();
}

class _ProjectFormPanelSectionState extends State<ProjectFormPanelSection> {
  bool _collapsed = false;

  @override
  Widget build(BuildContext context) {
    final panel = widget.panel;
    return Padding(
      padding: const EdgeInsets.only(bottom: SiamoisSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SiamoisFormSectionHeader(
            title: panel.displayTitle,
            isFirst: widget.isFirst,
            collapsed: _collapsed,
            onToggle: () => setState(() => _collapsed = !_collapsed),
          ),
          // Replié, le contenu reste monté : saisies et validation sont conservées.
          Visibility(
            visible: !_collapsed,
            maintainState: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ...panel.slots.map(
                  (slot) => Padding(
                    padding:
                        const EdgeInsets.only(bottom: SiamoisSpacing.sm + 2),
                    child: widget.fieldBuilder(slot),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
