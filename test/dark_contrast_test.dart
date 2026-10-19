import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:artha_cashflow/core/theme/app_theme.dart';

/// WCAG contrast ratio between two colours.
double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();

  final lighter = la > lb ? la : lb;
  final darker = la > lb ? lb : la;

  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  // Every surface dark-mode text can sit on, from the scaffold to the
  // brightest card.
  final darkSurfaces = [
    AppColors.amoledBlack,
    AppColors.amoledSurface,
    AppColors.amoledSurfaceHigh,
    AppColors.amoledSurfaceHighest,
  ];

  final lightSurfaces = [AppColors.neutral, Colors.white];

  test('dark-mode ink and muted text meet AA on every surface', () {
    for (final surface in darkSurfaces) {
      expect(
        _contrast(AppColors.inkDark, surface),
        greaterThanOrEqualTo(4.5),
        reason: 'inkDark on ${surface.toARGB32().toRadixString(16)}',
      );
      expect(
        _contrast(AppColors.mutedDark, surface),
        greaterThanOrEqualTo(4.5),
        reason: 'mutedDark on ${surface.toARGB32().toRadixString(16)}',
      );
      expect(
        _contrast(AppColors.tertiaryDark, surface),
        greaterThanOrEqualTo(4.5),
        reason: 'tertiaryDark on ${surface.toARGB32().toRadixString(16)}',
      );
    }

    for (final surface in lightSurfaces) {
      expect(_contrast(AppColors.inkLight, surface), greaterThanOrEqualTo(4.5));
      expect(
        _contrast(AppColors.mutedLight, surface),
        greaterThanOrEqualTo(4.5),
      );
    }
  });

  test('every accent stays legible as text in dark mode', () {
    for (final accent in AppColors.accentPresets) {
      final lifted = AppTheme.darkAccent(accent);

      // As text/icon on the scaffold and low surfaces: full AA.
      expect(
        _contrast(lifted, AppColors.amoledBlack),
        greaterThanOrEqualTo(4.5),
        reason: 'accent ${accent.toARGB32().toRadixString(16)} as text',
      );
      expect(
        _contrast(lifted, AppColors.amoledSurface),
        greaterThanOrEqualTo(4.5),
      );

      // On the brightest cards the accent is an icon/label accent rather
      // than body copy;4:1 keeps it clearly readable there.
      expect(
        _contrast(lifted, AppColors.amoledSurfaceHighest),
        greaterThanOrEqualTo(4.0),
      );

      // Button labels on the accent follow the same luminance rule the
      // theme applies via _onPrimary.
      final onPrimary = lifted.computeLuminance() > 0.18
          ? Colors.black
          : Colors.white;

      expect(
        _contrast(onPrimary, lifted),
        greaterThanOrEqualTo(4.5),
        reason: 'label on accent ${accent.toARGB32().toRadixString(16)}',
      );
    }
  });

  test('default accents keep their light-mode contrast', () {
    expect(
      _contrast(AppColors.primary, AppColors.neutral),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      Colors.white.computeLuminance() > AppColors.primary.computeLuminance()
          ? _contrast(Colors.white, AppColors.primary)
          : _contrast(AppColors.primary, Colors.white),
      greaterThanOrEqualTo(4.5),
    );
  });
}
