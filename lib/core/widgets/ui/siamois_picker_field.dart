import 'dart:async';

import 'package:flutter/material.dart';

import '../../theme/siamois_colors.dart';
import 'siamois_select_field.dart';
import 'siamois_spacing.dart';

/// Option d'un [SiamoisPickerField].
class SiamoisPickerItem {
  const SiamoisPickerItem({
    required this.key,
    required this.label,
    this.subtitle,
    this.leading,
  });

  /// Identifiant stable, sert à comparer les options entre elles.
  final String key;
  final String label;
  final String? subtitle;
  final Widget? leading;
}

/// Résultat d'une recherche d'options.
class SiamoisPickerResult {
  const SiamoisPickerResult(this.items, {this.note});

  final List<SiamoisPickerItem> items;

  /// Mention affichée au-dessus de la liste (ex. « Annuaire local »).
  final String? note;
}

typedef SiamoisPickerLoader = Future<SiamoisPickerResult> Function(
  String query,
);

/// Champ de sélection unifié (vocabulaire, UE, lieux, personnes…).
///
/// Le champ affiche les valeurs choisies ; un toucher ouvre une modale avec un
/// champ de recherche et la liste des options (une seule ou plusieurs).
class SiamoisPickerField extends StatelessWidget {
  const SiamoisPickerField({
    super.key,
    required this.label,
    required this.selected,
    required this.loadOptions,
    required this.onChanged,
    this.multiple = false,
    this.isRequired = false,
    this.requiredMessage,
    this.searchLabel = 'Rechercher',
    this.emptyMessage = 'Aucun résultat.',
    this.minQueryLength = 0,
    this.onCreateNew,
    this.createLabel = 'Nouveau',
    this.enabled = true,
  });

  final String label;
  final List<SiamoisPickerItem> selected;
  final SiamoisPickerLoader loadOptions;

  /// Reçoit la nouvelle sélection (0 ou 1 élément en mode unique).
  final ValueChanged<List<SiamoisPickerItem>> onChanged;
  final bool multiple;
  final bool isRequired;

  /// Message d'erreur si le champ est obligatoire et vide.
  final String? requiredMessage;
  final String searchLabel;
  final String emptyMessage;

  /// Nombre minimal de caractères avant de lancer la recherche (0 = liste
  /// complète dès l'ouverture).
  final int minQueryLength;
  final Future<SiamoisPickerItem?> Function()? onCreateNew;
  final String createLabel;
  final bool enabled;

  Future<void> _open(BuildContext context) async {
    final result = await showModalBottomSheet<List<SiamoisPickerItem>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: SiamoisColors.surfaceCard,
      builder: (_) => _PickerSheet(
        title: label,
        initial: selected,
        onMultiChanged: onChanged,
        loadOptions: loadOptions,
        multiple: multiple,
        searchLabel: searchLabel,
        emptyMessage: emptyMessage,
        minQueryLength: minQueryLength,
        onCreateNew: onCreateNew,
        createLabel: createLabel,
      ),
    );
    if (result != null) onChanged(result);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FormField<List<SiamoisPickerItem>>(
      initialValue: selected,
      validator: (_) => isRequired && selected.isEmpty
          ? (requiredMessage ?? '« $label » est obligatoire')
          : null,
      builder: (state) {
        final hasValue = selected.isNotEmpty;
        return InkWell(
          borderRadius: BorderRadius.circular(SiamoisSpacing.radiusMd),
          onTap: enabled ? () => _open(context) : null,
          child: InputDecorator(
            isEmpty: !hasValue,
            decoration: SiamoisFieldDecoration.forField(
              label: label,
              isRequired: isRequired,
              errorText: state.errorText,
              suffixIcon: hasValue && !multiple
                  ? IconButton(
                      tooltip: 'Effacer',
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: enabled ? () => onChanged(const []) : null,
                    )
                  : const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: SiamoisColors.textSecondary,
                    ),
            ),
            child: hasValue
                ? (multiple
                    ? Wrap(
                        spacing: SiamoisSpacing.xs,
                        runSpacing: SiamoisSpacing.xs,
                        children: [
                          for (final item in selected)
                            SiamoisSelectChip(
                              label: item.label,
                              subtitle: item.subtitle,
                            ),
                        ],
                      )
                    : Text(
                        selected.first.subtitle == null
                            ? selected.first.label
                            : '${selected.first.label} · '
                                '${selected.first.subtitle}',
                        style: theme.textTheme.bodyLarge,
                      ))
                // Vide : le libellé du champ sert de repère, sans second texte.
                : Text(' ', style: theme.textTheme.bodyLarge),
          ),
        );
      },
    );
  }
}

class _PickerSheet extends StatefulWidget {
  const _PickerSheet({
    required this.title,
    required this.initial,
    required this.onMultiChanged,
    required this.loadOptions,
    required this.multiple,
    required this.searchLabel,
    required this.emptyMessage,
    required this.minQueryLength,
    required this.onCreateNew,
    required this.createLabel,
  });

  final String title;
  final List<SiamoisPickerItem> initial;

  /// Appelé à chaque (dé)sélection en mode multiple.
  final ValueChanged<List<SiamoisPickerItem>> onMultiChanged;
  final SiamoisPickerLoader loadOptions;
  final bool multiple;
  final String searchLabel;
  final String emptyMessage;
  final int minQueryLength;
  final Future<SiamoisPickerItem?> Function()? onCreateNew;
  final String createLabel;

  @override
  State<_PickerSheet> createState() => _PickerSheetState();
}

class _PickerSheetState extends State<_PickerSheet> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  late final List<SiamoisPickerItem> _selection = List.of(widget.initial);
  SiamoisPickerResult _result = const SiamoisPickerResult([]);
  bool _loading = false;
  String? _error;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _search('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onQueryChanged(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () => _search(q));
  }

  Future<void> _search(String raw) async {
    final query = raw.trim();
    if (query.length < widget.minQueryLength) {
      setState(() {
        _result = const SiamoisPickerResult([]);
        _loading = false;
        _error = null;
      });
      return;
    }
    final id = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await widget.loadOptions(query);
      if (!mounted || id != _requestId) return;
      setState(() {
        _result = result;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || id != _requestId) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  bool _isSelected(SiamoisPickerItem item) =>
      _selection.any((s) => s.key == item.key);

  void _toggle(SiamoisPickerItem item) {
    if (!widget.multiple) {
      Navigator.of(context).pop([item]);
      return;
    }
    setState(() {
      if (_isSelected(item)) {
        _selection.removeWhere((s) => s.key == item.key);
      } else {
        _selection.add(item);
      }
    });
    widget.onMultiChanged(List.of(_selection));
  }

  Future<void> _create() async {
    final created = await widget.onCreateNew!.call();
    if (!mounted || created == null) return;
    if (!widget.multiple) {
      Navigator.of(context).pop([created]);
      return;
    }
    setState(() {
      if (!_isSelected(created)) _selection.add(created);
    });
    widget.onMultiChanged(List.of(_selection));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final media = MediaQuery.of(context);
    // Clavier ouvert : il couvre déjà la barre système ; sinon on laisse la
    // place de la barre de navigation (useSafeArea ne protège que le haut).
    final bottomInset = media.viewInsets.bottom > 0
        ? media.viewInsets.bottom
        : media.viewPadding.bottom;
    final needsMoreChars =
        _searchController.text.trim().length < widget.minQueryLength;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.75,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                SiamoisSpacing.md,
                0,
                SiamoisSpacing.md,
                SiamoisSpacing.sm,
              ),
              child: Text(widget.title, style: theme.textTheme.titleMedium),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: SiamoisSpacing.md,
              ),
              child: TextField(
                controller: _searchController,
                autofocus: false,
                textInputAction: TextInputAction.search,
                decoration: SiamoisFieldDecoration.forField(
                  label: widget.searchLabel,
                  hint: widget.minQueryLength > 0
                      ? 'Au moins ${widget.minQueryLength} caractères'
                      : null,
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: SiamoisColors.textTertiary,
                  ),
                  suffixIcon: _loading
                      ? SiamoisFieldDecoration.loadingSuffix()
                      : SiamoisFieldDecoration.clearSuffix(
                          visible: _searchController.text.isNotEmpty,
                          onClear: () {
                            _searchController.clear();
                            _search('');
                          },
                        ),
                ),
                onChanged: (q) {
                  setState(() {});
                  _onQueryChanged(q);
                },
              ),
            ),
            if (_result.note != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  SiamoisSpacing.md,
                  SiamoisSpacing.xs,
                  SiamoisSpacing.md,
                  0,
                ),
                child: Text(
                  _result.note!,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: SiamoisColors.textSecondary,
                  ),
                ),
              ),
            const SizedBox(height: SiamoisSpacing.xs),
            Expanded(child: _buildList(theme, needsMoreChars)),
            if (widget.onCreateNew != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  SiamoisSpacing.md,
                  SiamoisSpacing.xs,
                  SiamoisSpacing.md,
                  0,
                ),
                child: OutlinedButton.icon(
                  onPressed: _create,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(widget.createLabel),
                ),
              ),
            if (widget.multiple)
              Padding(
                padding: const EdgeInsets.all(SiamoisSpacing.md),
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    _selection.isEmpty
                        ? 'Terminé'
                        : 'Terminé (${_selection.length})',
                  ),
                ),
              )
            else
              const SizedBox(height: SiamoisSpacing.md),
          ],
        ),
      ),
    );
  }

  Widget _buildList(ThemeData theme, bool needsMoreChars) {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(SiamoisSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
              const SizedBox(height: SiamoisSpacing.xs),
              OutlinedButton.icon(
                onPressed: () => _search(_searchController.text),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      );
    }
    if (needsMoreChars) {
      return Center(
        child: Text(
          'Saisissez au moins ${widget.minQueryLength} caractères.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: SiamoisColors.textTertiary,
          ),
        ),
      );
    }
    final items = _result.items;
    if (items.isEmpty) {
      return Center(
        child: _loading
            ? const CircularProgressIndicator()
            : Text(
                widget.emptyMessage,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: SiamoisColors.textTertiary,
                ),
              ),
      );
    }
    return ListView.separated(
      itemCount: items.length,
      separatorBuilder: (_, __) => const Divider(
        height: 1,
        indent: SiamoisSpacing.md,
        endIndent: SiamoisSpacing.md,
        color: SiamoisColors.borderSubtle,
      ),
      itemBuilder: (_, index) {
        final item = items[index];
        final selected = _isSelected(item);
        if (widget.multiple) {
          return SiamoisSelectCheckboxRow(
            key: ValueKey(item.key),
            label: item.label,
            subtitle: item.subtitle,
            value: selected,
            onChanged: (_) => _toggle(item),
          );
        }
        return SiamoisSelectSuggestionTile(
          key: ValueKey(item.key),
          title: item.label,
          subtitle: item.subtitle,
          leading: item.leading,
          selected: selected,
          trailing: selected
              ? const Icon(Icons.check_rounded, color: SiamoisColors.primary)
              : null,
          onTap: () => _toggle(item),
        );
      },
    );
  }
}

/// Filtre local insensible à la casse sur le libellé et le sous-titre.
SiamoisPickerResult filterPickerItems(
  List<SiamoisPickerItem> all,
  String query, {
  String? note,
}) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return SiamoisPickerResult(all, note: note);
  return SiamoisPickerResult(
    all
        .where(
          (i) =>
              i.label.toLowerCase().contains(q) ||
              (i.subtitle?.toLowerCase().contains(q) ?? false),
        )
        .toList(),
    note: note,
  );
}
