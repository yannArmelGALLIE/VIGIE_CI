import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../design/tokens.dart';
import 'translations.dart';
import 'vigie_language.dart';

/// Choix de la langue, honnête sur ce qui est réellement traduit.
///
/// Une langue sans traduction vérifiée est affichée, mais grisée et
/// annoncée comme à venir : l'utilisateur sait à quoi s'en tenir, et
/// personne ne promet une prise en charge qui n'existe pas.
class LanguagePicker extends StatelessWidget {
  const LanguagePicker({
    required this.current,
    required this.onSelect,
    this.accent = VigieColors.greenAccent,
    super.key,
  });

  final VigieLanguage current;
  final ValueChanged<VigieLanguage> onSelect;
  final Color accent;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final language in VigieLanguage.values) ...[
        if (language != VigieLanguage.values.first)
          const SizedBox(height: 8),
        _Row(
          language: language,
          selected: language == current,
          accent: accent,
          onSelect: onSelect,
        ),
      ],
    ],
  );
}

class _Row extends StatelessWidget {
  const _Row({
    required this.language,
    required this.selected,
    required this.accent,
    required this.onSelect,
  });

  final VigieLanguage language;
  final bool selected;
  final Color accent;
  final ValueChanged<VigieLanguage> onSelect;

  @override
  Widget build(BuildContext context) {
    final coverage = VigieStrings.coverage(language);
    final usable = coverage > 0;
    final percent = (coverage * 100).round();

    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: selected,
      button: usable,
      enabled: usable,
      child: GestureDetector(
        onTap: usable ? () => onSelect(language) : null,
        behavior: HitTestBehavior.opaque,
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? accent.withValues(alpha: 0.1) : VigieColors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? accent : VigieColors.borderMid,
              width: selected ? 2 : 1.5,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected ? LucideIcons.circleCheck : LucideIcons.circle,
                size: 18,
                color: usable
                    ? (selected ? accent : VigieColors.slateFaint)
                    : VigieColors.slateFaint,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      language.label,
                      style: vigieText(
                        family: VigieFonts.app,
                        size: 15,
                        weight: FontWeight.w700,
                        color: usable
                            ? VigieColors.ink
                            : VigieColors.slateMuted,
                      ),
                    ),
                    if (!usable || coverage < 1) ...[
                      const SizedBox(height: 2),
                      Text(
                        usable
                            ? 'Traduction partielle · $percent % · le reste '
                                  'reste en français'
                            : 'Traduction à venir · aucune phrase vérifiée '
                                  'pour l\'instant',
                        style: vigieText(
                          family: VigieFonts.app,
                          size: 12,
                          weight: FontWeight.w500,
                          color: VigieColors.slateAlt,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
