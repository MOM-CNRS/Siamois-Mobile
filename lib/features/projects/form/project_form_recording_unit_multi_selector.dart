import 'package:flutter/material.dart';

import '../../../core/widgets/ui/siamois_picker_field.dart';
import 'project_form_models.dart';
import 'recording_unit_option.dart';

/// Sélection multiple d’UE du même projet (hors UE courante).
class ProjectFormRecordingUnitMultiSelector extends StatefulWidget {
  const ProjectFormRecordingUnitMultiSelector({
    super.key,
    required this.field,
    required this.loadOptions,
    required this.selected,
    required this.onChanged,
    this.isRequired = false,
    this.maxSelections,
  });

  final ProjectFormField field;
  final Future<RecordingUnitOptionsLoad> Function() loadOptions;
  final List<RecordingUnitOption> selected;
  final ValueChanged<List<RecordingUnitOption>> onChanged;
  final bool isRequired;

  /// `1` = sélection unique (`SELECT_ONE_RECORDING_UNIT`) ; `null` = illimité.
  final int? maxSelections;

  @override
  State<ProjectFormRecordingUnitMultiSelector> createState() =>
      ProjectFormRecordingUnitMultiSelectorState();
}

class ProjectFormRecordingUnitMultiSelectorState
    extends State<ProjectFormRecordingUnitMultiSelector> {
  List<RecordingUnitOption> _allOptions = const [];
  String? _loadError;
  bool _loading = true;
  bool _fromCache = false;
  Future<void>? _loadFuture;

  @override
  void initState() {
    super.initState();
    _loadFuture = _load();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final result = await widget.loadOptions();
      if (!mounted) return;
      setState(() {
        _allOptions = result.options;
        _loading = false;
        _fromCache = result.fromCache;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.toString();
        _loading = false;
      });
    }
  }

  void updateOptions(List<RecordingUnitOption> options,
      {bool fromCache = false}) {
    if (!mounted) return;
    setState(() {
      _allOptions = options;
      _fromCache = fromCache;
    });
  }

  Future<SiamoisPickerResult> _loadForPicker(String query) async {
    if (_loading) await _loadFuture;
    if (_loadError != null) throw Exception(_loadError);
    return filterPickerItems(
      _allOptions.map(_item).toList(),
      query,
      note: _fromCache
          ? 'Liste issue du cache local (hors ligne possible).'
          : null,
    );
  }

  SiamoisPickerItem _item(RecordingUnitOption o) => SiamoisPickerItem(
        key: o.key,
        label: o.label,
        subtitle: o.typeLabel,
      );

  @override
  Widget build(BuildContext context) {
    final single = widget.maxSelections == 1;
    final byKey = <String, RecordingUnitOption>{
      for (final o in [..._allOptions, ...widget.selected]) o.key: o,
    };
    return SiamoisPickerField(
      label: widget.field.label,
      multiple: !single,
      isRequired: widget.isRequired,
      requiredMessage:
          single ? 'Sélectionnez une UE' : 'Sélectionnez au moins une UE',
      selected: widget.selected.map(_item).toList(),
      searchLabel: 'Rechercher une UE',
      emptyMessage: 'Aucune UE disponible dans ce projet.',
      loadOptions: _loadForPicker,
      onChanged: (list) {
        var next = [
          for (final i in list)
            if (byKey[i.key] != null) byKey[i.key]!,
        ];
        final max = widget.maxSelections;
        if (max != null && next.length > max) {
          next = next.sublist(next.length - max);
        }
        widget.onChanged(next);
      },
    );
  }
}
