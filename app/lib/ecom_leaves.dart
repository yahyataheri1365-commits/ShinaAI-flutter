// Dedicated E-Commerce widgets matching shared/components.js.
part of 'leaves.dart';

Widget? _ecomLeaf(BuildContext context, String type, Map<String, dynamic> p, LeafEnv env, Color primary) {
  switch (type) {
    case 'ecomcard':
      return _ShopProductCard(p: p, env: env, color: _c(p, 'color') ?? primary);
    case 'productgrid':
      return _ProductShelfGrid(p: p, env: env, color: _c(p, 'color') ?? primary);
    case 'variantpicker':
      return _VariantPickerCard(p: p, color: _c(p, 'color') ?? primary);
    case 'flashsale':
      return _FlashSaleBanner(p: p, env: env, color: _c(p, 'color') ?? primary);
    case 'pincodecheck':
      return _PincodeCheckCard(p: p, color: _c(p, 'color') ?? primary);
    case 'cartitem':
      return _CartLineItemCard(p: p, env: env, color: _c(p, 'color') ?? primary);
    case 'couponbox':
      return _CouponBoxCard(p: p, color: _c(p, 'color') ?? primary);
    case 'billsummary':
      return _BillSummaryCard(p: p, env: env, color: _c(p, 'color') ?? primary);
    case 'splitcategory':
      return _SplitCategoryBrowser(p: p, color: _c(p, 'color') ?? primary);
    case 'ordertracker':
      return _OrderTrackerCard(p: p, env: env, color: _c(p, 'color') ?? primary);
    default:
      return null;
  }
}

class _ShopProductCard extends StatefulWidget {
  const _ShopProductCard({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;

  @override
  State<_ShopProductCard> createState() => _ShopProductCardState();
}

class _ShopProductCardState extends State<_ShopProductCard> {
  late bool wish = _b(widget.p, 'wishlist', false);
  bool added = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final layout = _s(p, 'layout', 'card');
    final inStock = _b(p, 'inStock', true);
    final badge = _s(p, 'discountBadge', '');
    final brand = _s(p, 'brand', '');
    final title = _s(p, 'title', 'Product');
    final price = _s(p, 'price', '₹2,499');
    final mrp = _s(p, 'mrp', '');
    final rating = _d(p, 'rating', 4.7);
    final rev = _s(p, 'reviewCount', '1k');
    final cta = _s(p, 'ctaText', 'Add to Bag');

    void tap() {
      final a = p['action'];
      if (a is Map) widget.env.onAction(a.cast<String, dynamic>());
    }

    if (layout == 'horizontal') {
      return Card(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Color(0xFFE2E8F0))),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: tap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                ClipRRect(borderRadius: BorderRadius.circular(10), child: SizedBox(width: 92, height: 92, child: pictureOf(p, widget.env))),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (brand.isNotEmpty) Text(brand, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF64748B))),
                      Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                      Text('★ ${rating.toStringAsFixed(1)} ($rev)', style: const TextStyle(fontSize: 11, color: Color(0xFFD97706))),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(price, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                          if (mrp.isNotEmpty) Text(mrp, style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8), decoration: TextDecoration.lineThrough)),
                          FilledButton(
                            style: FilledButton.styleFrom(backgroundColor: added ? const Color(0xFF16A34A) : widget.color, padding: const EdgeInsets.symmetric(horizontal: 12), minimumSize: const Size(0, 32)),
                            onPressed: inStock ? () => setState(() => added = !added) : null,
                            child: Text(inStock ? (added ? 'Added ✓' : cta) : 'Sold Out', style: const TextStyle(fontSize: 11)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Color(0xFFE2E8F0))),
      child: InkWell(
        onTap: tap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                SizedBox(height: layout == 'compact' ? 120 : 165, width: double.infinity, child: pictureOf(p, widget.env)),
                if (badge.isNotEmpty)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: const Color(0xFFDC2626), borderRadius: BorderRadius.circular(99)),
                      child: Text(badge, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                    ),
                  ),
                Positioned(
                  top: 6,
                  right: 6,
                  child: CircleAvatar(
                    radius: 15,
                    backgroundColor: Colors.white.withValues(alpha: 0.92),
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      icon: Icon(wish ? Icons.favorite : Icons.favorite_border, size: 16, color: wish ? Colors.red : const Color(0xFF475569)),
                      onPressed: () => setState(() => wish = !wish),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(11),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(brand, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF64748B)))),
                      Text('★ ${rating.toStringAsFixed(1)} ($rev)', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFFB45309))),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(price, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      if (mrp.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        Text(mrp, style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8), decoration: TextDecoration.lineThrough)),
                      ],
                      const Spacer(),
                      FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: added ? const Color(0xFF16A34A) : widget.color, padding: const EdgeInsets.symmetric(horizontal: 12), minimumSize: const Size(0, 34)),
                        onPressed: inStock ? () => setState(() => added = !added) : null,
                        child: Text(inStock ? (added ? 'In Bag ✓' : cta) : 'Out of Stock', style: const TextStyle(fontSize: 11)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductShelfGrid extends StatelessWidget {
  const _ProductShelfGrid({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final heading = _s(p, 'heading', 'Trending Drops');
    final cols = _s(p, 'columns', '2');
    final items = _objs(p, 'items');
    Widget card(Map<String, dynamic> it) {
      final sc = it['screen'] as String?;
      return Card(
        elevation: 0,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Color(0xFFE2E8F0))),
        child: InkWell(
          onTap: sc != null && sc.isNotEmpty ? () => env.onNavigate(sc) : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 100, width: double.infinity, child: pictureOf(it, env)),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_s(it, 'brand', ''), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Color(0xFF64748B))),
                    Text(_s(it, 'title', ''), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Flexible(child: Text(_s(it, 'price', ''), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800))),
                        const SizedBox(width: 4),
                        Text(_s(it, 'discount', ''), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF16A34A))),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (heading.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(heading, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
        if (cols == 'scroll')
          SizedBox(
            height: 188,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => SizedBox(width: 148, child: card(items[i])),
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: cols == '3' ? 3 : 2, mainAxisSpacing: 8, crossAxisSpacing: 8, mainAxisExtent: 188),
            itemCount: items.length,
            itemBuilder: (_, i) => card(items[i]),
          ),
      ],
    );
  }
}

class _VariantPickerCard extends StatefulWidget {
  const _VariantPickerCard({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;

  @override
  State<_VariantPickerCard> createState() => _VariantPickerCardState();
}

class _VariantPickerCardState extends State<_VariantPickerCard> {
  int cIdx = 0;
  int sIdx = 0;
  int qty = 1;

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final colors = _objs(p, 'colors');
    final sizes = _strs(p, 'sizes', ['S', 'M', 'L', 'XL']);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Color(0xFFE2E8F0))),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(_s(p, 'title', 'Select Variant'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700))),
                if (_b(p, 'showSizeGuide', true)) Text('Size Guide', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: widget.color)),
              ],
            ),
            if (colors.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (var i = 0; i < colors.length; i++)
                    GestureDetector(
                      onTap: () => setState(() => cIdx = i),
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: hexColor(colors[i]['hex'], Colors.black),
                          border: Border.all(color: i == cIdx ? widget.color : const Color(0xFFCBD5E1), width: i == cIdx ? 2.5 : 1),
                        ),
                      ),
                    ),
                ],
              ),
            ],
            if (sizes.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (var i = 0; i < sizes.length; i++)
                    ChoiceChip(
                      label: Text(sizes[i]),
                      selected: i == sIdx,
                      onSelected: (_) => setState(() => sIdx = i),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: Text(_s(p, 'stockText', ''), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFFDC2626)))),
                if (_b(p, 'showQtyStepper', true))
                  Row(
                    children: [
                      IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.remove_circle_outline, size: 20), onPressed: () => setState(() => qty = qty > 1 ? qty - 1 : 1)),
                      Text('$qty', style: const TextStyle(fontWeight: FontWeight.w700)),
                      IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.add_circle_outline, size: 20), onPressed: () => setState(() => qty = qty < 10 ? qty + 1 : 10)),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FlashSaleBanner extends StatelessWidget {
  const _FlashSaleBanner({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final bg = hexColor(p['bg'], const Color(0xFF0F172A));
    final pct = (_d(p, 'claimedPercent', 78) / 100.0).clamp(0.0, 1.0);
    final hh = _d(p, 'hours', 2).toInt().toString().padLeft(2, '0');
    final mm = _d(p, 'minutes', 18).toInt().toString().padLeft(2, '0');
    final ss = _d(p, 'seconds', 45).toInt().toString().padLeft(2, '0');
    final cta = _s(p, 'ctaText', 'Shop Deals');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(99)),
                child: Text(_s(p, 'badge', 'FLASH SALE'), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
              ),
              const Spacer(),
              Text('$hh:$mm:$ss', style: const TextStyle(color: Colors.white, fontFamily: 'monospace', fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 8),
          Text(_s(p, 'title', ''), style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
          if (_s(p, 'subtitle', '').isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(_s(p, 'subtitle', ''), style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 12)),
          ],
          const SizedBox(height: 10),
          LinearProgressIndicator(value: pct, minHeight: 6, backgroundColor: Colors.white24, valueColor: AlwaysStoppedAnimation(color)),
          if (cta.isNotEmpty) ...[
            const SizedBox(height: 10),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black, minimumSize: const Size(0, 34)),
              onPressed: () {
                final a = p['action'];
                if (a is Map) env.onAction(a.cast<String, dynamic>());
              },
              child: Text('$cta →'),
            ),
          ],
        ],
      ),
    );
  }
}

class _PincodeCheckCard extends StatefulWidget {
  const _PincodeCheckCard({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;

  @override
  State<_PincodeCheckCard> createState() => _PincodeCheckCardState();
}

class _PincodeCheckCardState extends State<_PincodeCheckCard> {
  late final ctrl = TextEditingController(text: _s(widget.p, 'defaultPincode', '400001'));
  bool ok = true;

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Color(0xFFE2E8F0))),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_s(p, 'title', 'Delivery & Services'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: TextField(controller: ctrl, decoration: const InputDecoration(isDense: true, border: OutlineInputBorder(), hintText: 'Pincode'))),
                const SizedBox(width: 8),
                FilledButton(style: FilledButton.styleFrom(backgroundColor: widget.color), onPressed: () => setState(() => ok = true), child: const Text('Check')),
              ],
            ),
            if (ok) ...[
              const SizedBox(height: 8),
              Text('✓ ${_s(p, 'etaText', '')} (${ctrl.text})', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF16A34A))),
              if (_b(p, 'codAvailable', true)) const Text('• Cash on Delivery available', style: TextStyle(fontSize: 11)),
              if (_s(p, 'returnText', '').isNotEmpty) Text('• ${_s(p, 'returnText', '')}', style: const TextStyle(fontSize: 11)),
            ],
          ],
        ),
      ),
    );
  }
}

class _CartLineItemCard extends StatefulWidget {
  const _CartLineItemCard({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;

  @override
  State<_CartLineItemCard> createState() => _CartLineItemCardState();
}

class _CartLineItemCardState extends State<_CartLineItemCard> {
  late int qty = _d(widget.p, 'qty', 1).toInt();

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final maxQ = _d(p, 'maxQty', 10).toInt();
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Color(0xFFE2E8F0))),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            ClipRRect(borderRadius: BorderRadius.circular(10), child: SizedBox(width: 68, height: 68, child: pictureOf(p, widget.env))),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_s(p, 'title', ''), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(_s(p, 'variant', ''), style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(child: Text(_s(p, 'price', ''), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800))),
                      IconButton(visualDensity: VisualDensity.compact, icon: Icon(Icons.remove, size: 18, color: widget.color), onPressed: () => setState(() => qty = qty > 1 ? qty - 1 : 1)),
                      Text('$qty', style: const TextStyle(fontWeight: FontWeight.w700)),
                      IconButton(visualDensity: VisualDensity.compact, icon: Icon(Icons.add, size: 18, color: widget.color), onPressed: () => setState(() => qty = qty < maxQ ? qty + 1 : maxQ)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CouponBoxCard extends StatefulWidget {
  const _CouponBoxCard({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;

  @override
  State<_CouponBoxCard> createState() => _CouponBoxCardState();
}

class _CouponBoxCardState extends State<_CouponBoxCard> {
  late String applied = _s(widget.p, 'appliedCode', '');
  late final ctrl = TextEditingController(text: applied);

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final coupons = _objs(widget.p, 'coupons');
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Color(0xFFE2E8F0))),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_s(widget.p, 'title', 'Apply Promo Coupon'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: TextField(controller: ctrl, decoration: InputDecoration(isDense: true, border: const OutlineInputBorder(), hintText: _s(widget.p, 'placeholder', 'Coupon code')))),
                const SizedBox(width: 8),
                FilledButton(style: FilledButton.styleFrom(backgroundColor: widget.color), onPressed: () => setState(() => applied = ctrl.text.trim()), child: const Text('Apply')),
              ],
            ),
            if (applied.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('✓ Coupon "$applied" applied', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF16A34A))),
            ],
            for (final cp in coupons)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(_s(cp, 'code', ''), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                subtitle: Text(_s(cp, 'desc', ''), style: const TextStyle(fontSize: 11)),
                trailing: Text(_s(cp, 'savings', ''), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF16A34A))),
                onTap: () => setState(() {
                  applied = _s(cp, 'code', '');
                  ctrl.text = applied;
                }),
              ),
          ],
        ),
      ),
    );
  }
}

class _BillSummaryCard extends StatelessWidget {
  const _BillSummaryCard({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final cta = _s(p, 'ctaText', 'Proceed to Checkout');
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Color(0xFFE2E8F0))),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(_s(p, 'title', 'Price Details'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            _row('Subtotal (${_d(p, 'itemCount', 2).toInt()} items)', _s(p, 'subtotal', '')),
            _row('Discount', _s(p, 'discount', ''), green: true),
            _row('Coupon', _s(p, 'couponSavings', ''), green: true),
            _row('Delivery', _s(p, 'deliveryFee', ''), green: true),
            const Divider(),
            Row(
              children: [
                const Text('Grand Total', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const Spacer(),
                Text(_s(p, 'total', ''), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              ],
            ),
            if (_s(p, 'savingsBanner', '').isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
                decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(8)),
                child: Text(_s(p, 'savingsBanner', ''), textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF15803D), fontSize: 11, fontWeight: FontWeight.w700)),
              ),
            ],
            if (cta.isNotEmpty) ...[
              const SizedBox(height: 10),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: color),
                onPressed: () {
                  final a = p['action'];
                  if (a is Map) env.onAction(a.cast<String, dynamic>());
                },
                child: Text('$cta →'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _row(String k, String val, {bool green = false}) => val.isEmpty
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            children: [
              Text(k, style: const TextStyle(fontSize: 12, color: Color(0xFF475569))),
              const Spacer(),
              Text(val, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: green ? const Color(0xFF16A34A) : const Color(0xFF0F172A))),
            ],
          ),
        );
}

class _SplitCategoryBrowser extends StatefulWidget {
  const _SplitCategoryBrowser({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;

  @override
  State<_SplitCategoryBrowser> createState() => _SplitCategoryBrowserState();
}

class _SplitCategoryBrowserState extends State<_SplitCategoryBrowser> {
  int idx = 0;

  @override
  Widget build(BuildContext context) {
    final cats = _objs(widget.p, 'categories');
    if (cats.isEmpty) return const SizedBox.shrink();
    final i = idx.clamp(0, cats.length - 1);
    final subs = _s(cats[i], 'subItems', '').split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
    return Container(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE2E8F0))),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 92,
              child: Column(
                children: [
                  for (var c = 0; c < cats.length; c++)
                    InkWell(
                      onTap: () => setState(() => idx = c),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                        decoration: BoxDecoration(
                          color: c == i ? Colors.white : const Color(0xFFF8FAFC),
                          border: Border(left: BorderSide(color: c == i ? widget.color : Colors.transparent, width: 3)),
                        ),
                        child: Column(
                          children: [
                            Icon(navIcons[cats[c]['icon']] ?? Icons.category, size: 18, color: c == i ? widget.color : const Color(0xFF64748B)),
                            const SizedBox(height: 4),
                            Text(_s(cats[c], 'name', ''), textAlign: TextAlign.center, style: TextStyle(fontSize: 11, fontWeight: c == i ? FontWeight.w700 : FontWeight.w500)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_s(cats[i], 'name', ''), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [for (final s in subs) Chip(label: Text(s, style: const TextStyle(fontSize: 11)), visualDensity: VisualDensity.compact)],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderTrackerCard extends StatelessWidget {
  const _OrderTrackerCard({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final steps = _strs(p, 'steps', ['Placed', 'Packed', 'Shipped', 'Out for Delivery', 'Delivered']);
    final active = _d(p, 'step', 3).toInt();
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Color(0xFFE2E8F0))),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(_s(p, 'orderId', '#ORY-8842'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: 'monospace', fontSize: 12, fontWeight: FontWeight.w700))),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(99)),
                  child: Text(_s(p, 'status', ''), style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(_s(p, 'eta', ''), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
            Text(_s(p, 'itemSummary', ''), style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
            const SizedBox(height: 10),
            Row(
              children: [
                for (var s = 0; s < steps.length; s++)
                  Expanded(
                    child: Column(
                      children: [
                        Container(height: 5, margin: const EdgeInsets.symmetric(horizontal: 2), decoration: BoxDecoration(color: s <= active ? color : const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(99))),
                        const SizedBox(height: 4),
                        Text(steps[s], textAlign: TextAlign.center, style: TextStyle(fontSize: 9, fontWeight: s <= active ? FontWeight.w700 : FontWeight.w400)),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
