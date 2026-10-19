import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:installed_apps/installed_apps.dart';

/// Resolves and caches the launcher icon of an installed app.
///
/// Enumerating every installed app with `withIcon: true` transfers and decodes
/// hundreds of icon bitmaps in one call. That is heavy enough to cause a
/// visible CPU spike — which shows up as jank, heat and battery drain — for
/// what is really a handful of icon look-ups. Asking for one package at a time
/// and remembering the answer keeps the work proportional to what is on screen.
class InstalledAppIcons {
  InstalledAppIcons._();

  static final Map<String, Uint8List?> _cache = {};
  static final Map<String, Future<Uint8List?>> _inFlight = {};

  /// The launcher icon for [packageName], or `null` when the app is not
  /// installed or its icon cannot be read.
  ///
  /// Results (including misses) are cached for the life of the process; a
  /// concurrent call for the same package shares the in-flight request instead
  /// of issuing a second platform-channel round trip.
  static Future<Uint8List?> load(String packageName) {
    if (packageName.isEmpty) return Future.value(null);

    if (_cache.containsKey(packageName)) {
      return Future.value(_cache[packageName]);
    }

    return _inFlight.putIfAbsent(packageName, () async {
      Uint8List? bytes;

      try {
        final app = await InstalledApps.getAppInfo(packageName, withIcon: true);
        bytes = app?.icon;
      } catch (_) {
        // A missing or unreadable app is not an error: the caller renders a
        // neutral placeholder instead.
        bytes = null;
      }

      _cache[packageName] = bytes;
      _inFlight.remove(packageName);

      return bytes;
    });
  }
}

/// The launcher icon of the installed app with [packageName].
///
/// While the icon is loading, or when the app is not installed, [fallback] is
/// shown (a neutral account glyph by default). The widget is intentionally
/// self-contained so callers never have to walk the installed-app list.
class InstalledAppIcon extends StatelessWidget {
  const InstalledAppIcon({
    super.key,
    required this.packageName,
    this.size = 42,
    this.borderRadius,
    this.fallback,
  });

  final String packageName;
  final double size;

  /// Corner radius of the icon. Defaults to a proportion of [size] that matches
  /// the app's other rounded-square icons.
  final BorderRadius? borderRadius;

  /// Shown while loading and when no icon is available.
  final Widget? fallback;

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(size * 0.28);

    return FutureBuilder<Uint8List?>(
      future: InstalledAppIcons.load(packageName),
      builder: (context, snapshot) {
        final bytes = snapshot.data;

        if (bytes == null || bytes.isEmpty) {
          return fallback ?? _PlaceholderIcon(size: size, radius: radius);
        }

        return ClipRRect(
          borderRadius: radius,
          child: Image.memory(
            bytes,
            width: size,
            height: size,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) =>
                fallback ?? _PlaceholderIcon(size: size, radius: radius),
          ),
        );
      },
    );
  }
}

class _PlaceholderIcon extends StatelessWidget {
  const _PlaceholderIcon({required this.size, required this.radius});

  final double size;
  final BorderRadius radius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: radius,
      ),
      child: Icon(
        Icons.account_balance_outlined,
        size: size * 0.55,
        color: scheme.onSurfaceVariant,
      ),
    );
  }
}
