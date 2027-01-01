// Salon and coaching screens save their icons as emoji. They are drawn as line icons here; an emoji that
// is not listed (one the owner typed) stays as it is. Mirrors web/src/Glyph.jsx.
part of 'leaves.dart';

const _glyphs = <int, IconData>{
  0x2702: Icons.content_cut, 0x23F1: Icons.timer_outlined, 0x23F3: Icons.schedule, 0x2728: Icons.auto_awesome_outlined, 0x2B50: Icons.star_border,
  0x1F334: Icons.eco_outlined, 0x1F33F: Icons.eco_outlined, 0x1F381: Icons.card_giftcard, 0x1F389: Icons.celebration_outlined, 0x1F3A8: Icons.palette_outlined,
  0x1F3C6: Icons.emoji_events_outlined, 0x1F3EA: Icons.storefront_outlined, 0x1F3EB: Icons.school_outlined, 0x1F451: Icons.workspace_premium_outlined,
  0x1F465: Icons.groups_outlined, 0x1F469: Icons.person_outline, 0x1F470: Icons.person_outline, 0x1F481: Icons.person_outline, 0x1F484: Icons.auto_awesome_outlined,
  0x1F485: Icons.back_hand_outlined, 0x1F486: Icons.spa_outlined, 0x1F487: Icons.content_cut, 0x1F4AC: Icons.chat_bubble_outline, 0x1F4C5: Icons.event_outlined,
  0x1F4C7: Icons.contact_page_outlined, 0x1F4CA: Icons.bar_chart, 0x1F4D2: Icons.menu_book_outlined, 0x1F4DA: Icons.menu_book_outlined, 0x1F4DD: Icons.description_outlined,
  0x1F4DE: Icons.call_outlined, 0x1F4E3: Icons.campaign_outlined, 0x1F4E5: Icons.inbox_outlined, 0x1F4E8: Icons.inbox_outlined, 0x1F5D3: Icons.calendar_month_outlined,
  0x1F68C: Icons.directions_bus_outlined, 0x1F6B6: Icons.directions_walk, 0x1F9D4: Icons.person_outline, 0x1F9D6: Icons.spa_outlined, 0x1F9F4: Icons.water_drop_outlined,
  0x1F9FE: Icons.receipt_long_outlined, 0x1F4BA: Icons.event_seat_outlined, 0x2705: Icons.check_circle_outline, 0x1F3AC: Icons.movie_outlined,
  0x1F534: Icons.sensors, 0x1F4C4: Icons.description_outlined, 0x1F3E0: Icons.home_outlined,
};

Widget _glyph(String emoji, double size, Color color) {
  final icon = emoji.isEmpty ? null : _glyphs[emoji.runes.first];
  return icon == null ? Text(emoji, style: TextStyle(fontSize: size * .92, color: color)) : Icon(icon, size: size, color: color);
}
