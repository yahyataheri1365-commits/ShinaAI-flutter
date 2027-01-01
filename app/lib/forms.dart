// Form helpers shared by the advanced form components. Mirrors web/src/forms.js: keep them in step.

class FieldSpec {
  const FieldSpec(this.label, this.type, this.required);
  final String label, type;
  final bool required;
}

/// "Phone | phone | required" → FieldSpec. A line without "|" is a text field.
FieldSpec parseFieldSpec(String line) {
  final parts = line.split('|').map((s) => s.trim()).toList();
  const types = ['text', 'email', 'phone', 'number', 'date', 'multiline', 'password'];
  final t = parts.length > 1 ? parts[1].toLowerCase() : '';
  return FieldSpec(
    parts.isEmpty || parts[0].isEmpty ? 'Field' : parts[0],
    types.contains(t) ? t : 'text',
    parts.skip(1).any((p) => p.toLowerCase() == 'required'),
  );
}

final _rules = {
  'email': (RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$'), 'Enter a valid email address'),
  'phone': (RegExp(r'^\+?[0-9 ()-]{7,20}$'), 'Enter a valid phone number'),
  'number': (RegExp(r'^-?\d+(\.\d+)?$'), 'Enter a number'),
  'url': (RegExp(r'^https?://[^\s.]+\.[^\s]{2,}', caseSensitive: false), 'Enter a link starting with https://'),
  'pincode': (RegExp(r'^[1-9][0-9]{5}$'), 'Enter a 6-digit PIN code'),
};

/// Error text for a value, or null when it is fine.
String? validateValue(String? value, {bool required = false, String validate = 'none', int minLength = 0, int maxLength = 0, String errorText = ''}) {
  final v = (value ?? '').trim();
  String fail(String m) => errorText.isNotEmpty ? errorText : m;
  if (v.isEmpty) return required ? fail('This field is required') : null;
  final rule = _rules[validate];
  if (rule != null && !rule.$1.hasMatch(v)) return fail(rule.$2);
  if (minLength > 0 && v.length < minLength) return fail('Use at least $minLength characters');
  if (maxLength > 0 && v.length > maxLength) return fail('Use at most $maxLength characters');
  return null;
}

/// Rules a field type implies (wizard and repeater fields).
String typeRule(String type) => const {'email': 'email', 'phone': 'phone', 'number': 'number'}[type] ?? 'none';

/// Password checks and a 0–4 score.
({List<(String, bool)> checks, int score, String label}) passwordStrength(String pw, [int minLength = 8]) {
  final checks = [
    ('At least $minLength characters', pw.length >= minLength),
    ('An uppercase letter', RegExp(r'[A-Z]').hasMatch(pw)),
    ('A lowercase letter', RegExp(r'[a-z]').hasMatch(pw)),
    ('A number', RegExp(r'\d').hasMatch(pw)),
    ('A symbol (!@#…)', RegExp(r'[^A-Za-z0-9]').hasMatch(pw)),
  ];
  final passed = checks.where((c) => c.$2).length;
  final score = pw.isEmpty ? 0 : pw.length < minLength ? 1 : (passed - 1).clamp(1, 4);
  return (checks: checks, score: score, label: const ['', 'Weak', 'Fair', 'Good', 'Strong'][score]);
}

const strengthColors = [0xFFE2E8F0, 0xFFDC2626, 0xFFF59E0B, 0xFF2563EB, 0xFF16A34A];

/// Groups the whole part of a number: 1,00,000 (Indian) or 100,000.
String groupDigits(String whole, bool indian) {
  final s = whole.replaceFirst(RegExp(r'^0+(?=\d)'), '');
  String every(String x, int n) => x.replaceAllMapped(RegExp('\\B(?=(\\d{$n})+(?!\\d))'), (_) => ',');
  if (!indian || s.length <= 3) return every(s, 3);
  return '${every(s.substring(0, s.length - 3), 2)},${s.substring(s.length - 3)}';
}

/// Cleans what the user typed into an amount and formats it.
String formatAmount(String raw, {bool decimals = true, bool indian = true}) {
  var s = raw.replaceAll(RegExp(r'[^\d.]'), '');
  final dot = s.indexOf('.');
  if (dot >= 0) s = s.substring(0, dot + 1) + s.substring(dot + 1).replaceAll('.', '');
  final parts = s.split('.');
  var whole = parts[0];
  String? frac = parts.length > 1 && decimals ? parts[1] : null;
  whole = groupDigits(whole.isEmpty && frac != null ? '0' : whole, indian);
  return frac != null ? '$whole.${frac.length > 2 ? frac.substring(0, 2) : frac}' : whole;
}

/// Answers as message text: "Label: value" lines.
String answersText(List<(String, String)> pairs) => pairs.where((p) => p.$2.trim().isNotEmpty).map((p) => '${p.$1}: ${p.$2}').join('\n');
