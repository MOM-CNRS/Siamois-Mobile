import 'package:flutter/material.dart';

import '../../theme/siamois_entity_style.dart';
import '../../theme/siamois_colors.dart';
import 'siamois_spacing.dart';

/// Carte d'en-tête pour les écrans de détail (fiche projet / UE).
class SiamoisSectionCard extends StatelessWidget {
  const SiamoisSectionCard({
    super.key,
    required this.title,
    this.subtitle,
    this.footer,
    this.child,
  });

  final String title;
  final String? subtitle;
  final String? footer;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(SiamoisSpacing.lg),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            SiamoisColors.primaryContainer,
            SiamoisColors.surfaceCard,
            SiamoisColors.accentMuted,
          ],
          stops: <double>[0.0, 0.55, 1.0],
        ),
        borderRadius: BorderRadius.circular(SiamoisSpacing.radiusXl),
        border: Border.all(color: SiamoisColors.borderSubtle),
        boxShadow: [
          BoxShadow(
            color: SiamoisColors.shadow,
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w600,
              height: 1.25,
            ),
          ),
          if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              subtitle!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: SiamoisColors.textSecondary,
                height: 1.4,
              ),
            ),
          ],
          if (footer != null && footer!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: SiamoisSpacing.sm,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: SiamoisColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(SiamoisSpacing.radiusSm),
              ),
              child: Text(
                footer!,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: SiamoisColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          if (child != null) ...[
            const SizedBox(height: SiamoisSpacing.md),
            child!,
          ],
        ],
      ),
    );
  }
}

/// Titre de section dans les formulaires — sépare clairement chaque bloc.
class SiamoisFormSectionHeader extends StatelessWidget {
  const SiamoisFormSectionHeader({
    super.key,
    required this.title,
    this.isFirst = false,
    this.collapsed,
    this.onToggle,
  });

  final String title;

  /// `null` : section non repliable. Sinon, l'état replié affiché par le chevron.
  final bool? collapsed;
  final VoidCallback? onToggle;

  /// Réduit l’espace au-dessus du premier bloc d’un formulaire.
  final bool isFirst;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final kind = SiamoisEntityScope.maybeOf(context);
    final accent = kind?.color ?? SiamoisColors.accent;
    final wash = kind?.container ?? SiamoisColors.accentMuted;

    return Padding(
      padding: EdgeInsets.only(
        top: isFirst ? SiamoisSpacing.xs : SiamoisSpacing.xl,
        bottom: SiamoisSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(SiamoisSpacing.radiusMd),
              onTap: collapsed == null ? null : onToggle,
              child: Container(
                padding: const EdgeInsets.fromLTRB(
                  SiamoisSpacing.sm,
                  SiamoisSpacing.sm,
                  SiamoisSpacing.md,
                  SiamoisSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: wash.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(SiamoisSpacing.radiusMd),
                  border: Border.all(color: SiamoisColors.borderSubtle),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 3,
                      height: 16,
                      decoration: BoxDecoration(
                        color: accent,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: SiamoisSpacing.sm),
                    Expanded(
                      child: Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: SiamoisColors.primaryDark,
                          letterSpacing: 0.15,
                          height: 1.2,
                        ),
                      ),
                    ),
                    if (collapsed != null)
                      Icon(
                        collapsed!
                            ? Icons.keyboard_arrow_down_rounded
                            : Icons.keyboard_arrow_up_rounded,
                        color: SiamoisColors.primaryDark,
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: SiamoisSpacing.sm),
          Row(
            children: [
              Container(
                width: 36,
                height: 2,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Expanded(
                child: Container(
                  height: 1,
                  margin: const EdgeInsets.only(left: 0),
                  color: SiamoisColors.border.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
