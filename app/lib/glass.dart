// The glass designs of the service and business apps. Mirrors shared/glass.js.
import 'dart:convert';
import 'package:flutter/material.dart';
import 'glass_data.dart';

final List<Map<String, dynamic>> _designs = [for (final d in jsonDecode(glassJson) as List) (d as Map).cast<String, dynamic>()];
Map<String, dynamic>? glassDesignOf(Object? id) => _designs.where((d) => d['id'] == id).firstOrNull;

/// #RRGGBB or #RRGGBBAA.
Color glassHex(Object? v) {
  final s = '$v'.substring(1);
  final rgb = int.parse(s.substring(0, 6), radix: 16);
  return Color(((s.length == 8 ? int.parse(s.substring(6), radix: 16) : 255) << 24) | rgb);
}

/// An app kind dressed in a design. 'classic' or nothing leaves the kind as it is.
Map<String, dynamic> glassKind(Map<String, dynamic> kind, Object? id) {
  final d = glassDesignOf(id);
  if (d == null) return kind;
  return {
    ...kind,
    'glass': true,
    'dark': d['dark'],
    'serif': d['serif'] == true,
    for (final k in ['ink', 'mut', 'card', 'line', 'soft', 'on', 'tone']) k: d[k],
    'surface': '#00000000',
    'color': d['accent'],
    'menu': d['bar'],
  };
}

/// The light on a glass card: brighter at the top left.
Gradient? glassShine(bool glass, bool dark) => glass
    ? LinearGradient(begin: Alignment.topLeft, end: Alignment.center, colors: [Colors.white.withValues(alpha: dark ? 0.09 : 0.5), Colors.white.withValues(alpha: 0)])
    : null;

/// The lit background behind every screen.
class GlassBackdrop extends StatelessWidget {
  const GlassBackdrop({super.key, required this.design, required this.child});
  final Map<String, dynamic> design;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final base = [for (final c in design['base'] as List) glassHex(c)];
    return Stack(fit: StackFit.expand, children: [
      DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: base))),
      for (final g in design['glows'] as List)
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment((g[1] as num) / 50 - 1, (g[2] as num) / 50 - 1),
              radius: (g[3] as num) / 55,
              colors: [glassHex(g[0]), glassHex(g[0]).withValues(alpha: 0)],
            ),
          ),
        ),
      child,
    ]);
  }
}
