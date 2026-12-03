import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

/// Compact glass capsule, kept above Android's gesture or button navigation.
class GlassNavigationBar extends StatelessWidget {
  const GlassNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.analysisBusy = false,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final bool analysisBusy;

  static const _labels = ['Accueil', 'Analyse', 'Historique', 'Réglages'];
  static const _icons = [
    Icons.home_outlined,
    Icons.manage_search,
    Icons.history,
    Icons.tune,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final accessible = MediaQuery.accessibleNavigationOf(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 180);
    // Stay 60dp tall at normal text sizes; let large system text grow the bar.
    final height = 60.0 + math.max(
      0.0,
      MediaQuery.textScalerOf(context).scale(11) - 11,
    );

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(height / 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(dark ? 65 : 18),
                  blurRadius: 18,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(height / 2),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                enabled: !accessible && !MediaQuery.highContrastOf(context),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow.withAlpha(
                      accessible || MediaQuery.highContrastOf(context)
                          ? 255
                          : dark
                          ? 205
                          : 220,
                    ),
                    borderRadius: BorderRadius.circular(height / 2),
                    border: Border.all(
                      color: dark
                          ? Colors.white.withAlpha(32)
                          : scheme.outlineVariant.withAlpha(150),
                    ),
                  ),
                  child: SizedBox(
                    height: height,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Row(
                        children: List.generate(_labels.length, (index) {
                          final selected = index == selectedIndex;
                          final color = selected
                              ? (dark ? scheme.secondary : scheme.primary)
                              : scheme.onSurfaceVariant;
                          final label = _labels[index];
                          final busy = index == 1 && analysisBusy;
                          return Expanded(
                            child: Semantics(
                              label: label,
                              value: busy ? 'Analyse en cours' : null,
                              selected: selected,
                              button: true,
                              onTap: () => onDestinationSelected(index),
                              child: ExcludeSemantics(
                                child: AnimatedContainer(
                                  duration: duration,
                                  curve: Curves.easeOut,
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? scheme.primary.withAlpha(
                                            dark ? 42 : 24,
                                          )
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(
                                      height / 2,
                                    ),
                                  ),
                                  child: Material(
                                    type: MaterialType.transparency,
                                    child: InkWell(
                                      onTap: () => onDestinationSelected(index),
                                      borderRadius: BorderRadius.circular(
                                        height / 2,
                                      ),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Badge(
                                            isLabelVisible: busy,
                                            smallSize: 6,
                                            backgroundColor: scheme.primary,
                                            child: Icon(
                                              _icons[index],
                                              size: 21,
                                              color: color,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 2,
                                            ),
                                            child: Text(
                                              label,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w500,
                                                color: color,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
