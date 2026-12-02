import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../logger.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// 点菜页：菜单、购物车、带星星消耗提示的下单确认。
class MenuPage extends StatefulWidget {
  const MenuPage({
    super.key,
    required this.session,
    required this.onApplyStars,
  });

  final Session session;
  final VoidCallback onApplyStars;

  @override
  State<MenuPage> createState() => _MenuPageState();
}

class _MenuPageState extends State<MenuPage> {
  late final ApiClient _api = widget.session.api;
  final Map<int, int> _cart = {};

  List<Dish> _dishes = [];
  bool _loading = true;
  bool _submitting = false;
  String? _error;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    logInfo('顾客端点菜页启动，后端地址: ${_api.base}');
    _load();
    _poll = Timer.periodic(const Duration(seconds: 8), (_) {
      if (customerAppActive) _load(silent: true);
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    try {
      final dishes = await _api.menu(availableOnly: true);
      if (!mounted) return;
      setState(() {
        _dishes = dishes;
        _cart.removeWhere((id, _) => !dishes.any((d) => d.id == id));
        _error = null;
        _loading = false;
      });
    } catch (e, stackTrace) {
      if (!mounted) return;
      logError('菜单加载失败', e, stackTrace);
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  Dish? _dishById(int id) {
    for (final dish in _dishes) {
      if (dish.id == id) return dish;
    }
    return null;
  }

  int get _cartCount => _cart.values.fold(0, (sum, qty) => sum + qty);

  int get _totalStars => _cart.entries.fold(0, (sum, entry) {
    final dish = _dishById(entry.key);
    return sum + (dish?.priceStars ?? 0) * entry.value;
  });

  void _changeQty(int dishId, int qty) {
    setState(() {
      if (qty <= 0) {
        _cart.remove(dishId);
      } else {
        _cart[dishId] = qty;
      }
    });
  }

  Future<void> _placeOrder() async {
    if (_cart.isEmpty || _submitting) return;
    setState(() => _submitting = true);
    try {
      final order = await _api.placeOrder(
        _cart.entries
            .map((e) => OrderLine(dishId: e.key, qty: e.value))
            .toList(),
      );
      _cart.clear();
      await widget.session.refresh();
      if (!mounted) return;
      _showSuccess(order);
      await _load();
    } catch (e, stackTrace) {
      logError('下单失败', e, stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showSuccess(Order order) {
    final left = widget.session.stars;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          '下单成功',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('订单 #${order.id} 已经送到后厨，等着开饭吧。'),
            const SizedBox(height: 12),
            Text(
              '这单花掉 ${order.totalStars} 颗星，还剩 $left 颗',
              style: const TextStyle(color: AppColors.muted),
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('好嘞'),
          ),
        ],
      ),
    );
  }

  Future<void> _openCheckout() async {
    if (_cart.isEmpty) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final entries = _cart.entries.toList();
          final total = _totalStars;
          final balance = widget.session.stars;
          final enough = total <= balance;
          return Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            padding: EdgeInsets.fromLTRB(
              20,
              10,
              20,
              20 + MediaQuery.of(sheetContext).viewInsets.bottom,
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE9E3DD),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const Text(
                    '确认一下清单',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    '下单后星星立刻扣掉，取消会自动退回',
                    style: TextStyle(color: AppColors.muted, fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 320),
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (final entry in entries)
                          _CheckoutRow(
                            dish: _dishById(entry.key),
                            qty: entry.value,
                            onMinus: () {
                              _changeQty(entry.key, entry.value - 1);
                              setSheetState(() {});
                              if (_cart.isEmpty) Navigator.pop(sheetContext);
                            },
                            onPlus: () {
                              _changeQty(entry.key, entry.value + 1);
                              setSheetState(() {});
                            },
                          ),
                      ],
                    ),
                  ),
                  const Divider(height: 24),
                  Row(
                    children: [
                      const Text(
                        '合计',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const Spacer(),
                      const Icon(
                        Icons.star_rounded,
                        color: AppColors.sun,
                        size: 20,
                      ),
                      Text(
                        ' $total 颗',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    enough
                        ? '余额 $balance → ${balance - total}'
                        : '余额只有 $balance 颗，还差 ${total - balance} 颗',
                    style: TextStyle(
                      fontSize: 13,
                      color: enough ? AppColors.muted : const Color(0xFFE5484D),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (enough)
                    FilledButton(
                      onPressed: _submitting
                          ? null
                          : () {
                              Navigator.pop(sheetContext);
                              _placeOrder();
                            },
                      child: Text(_submitting ? '下单中…' : '确认下单 · 消耗 $total 颗星'),
                    )
                  else
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.mint,
                      ),
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        widget.onApplyStars();
                      },
                      child: const Text('星星不够，去申请'),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.session,
      builder: (context, _) => Stack(
        children: [
          RefreshIndicator(
            onRefresh: () async {
              await Future.wait([_load(), widget.session.refresh()]);
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(child: _header(context)),
                SliverToBoxAdapter(
                  child: PageBody(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                      child: SectionHeader(
                        title: '今日菜单',
                        subtitle: _dishes.isEmpty
                            ? '厨房还在准备'
                            : '${_dishes.length} 道菜在线，点一下加进篮子',
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(child: _body()),
                const SliverToBoxAdapter(child: SizedBox(height: 120)),
              ],
            ),
          ),
          if (_cart.isNotEmpty) _cartBar(context),
        ],
      ),
    );
  }

  Widget _header(BuildContext context) {
    final name = widget.session.account?.name ?? '张晶';
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.fromLTRB(22, 22, 18, 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF9774F), Color(0xFFE2543A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.surface),
        boxShadow: AppShadows.accent,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '嗨，$name',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.82),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  '今天想吃点什么？',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                    height: 1.18,
                    letterSpacing: -0.8,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    '${_dishes.length} 道菜在线，慢慢挑',
                    style: const TextStyle(color: Colors.white, fontSize: 11.5),
                  ),
                ),
              ],
            ),
          ),
          StarPill(stars: widget.session.stars),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading && _dishes.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 80),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null && _dishes.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          children: [
            EmptyState(
              icon: Icons.cloud_off_rounded,
              title: '连不上厨房',
              subtitle: _error,
            ),
            FilledButton(onPressed: _load, child: const Text('再试一次')),
          ],
        ),
      );
    }
    if (_dishes.isEmpty) {
      return const EmptyState(
        icon: Icons.ramen_dining_rounded,
        title: '厨房还没上菜',
        subtitle: '等厨师加两道，再来逛',
      );
    }
    return PageBody(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 560 ? 2 : 1;
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _dishes.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                mainAxisExtent: 300,
              ),
              itemBuilder: (context, index) => _dishCard(_dishes[index]),
            );
          },
        ),
      ),
    );
  }

  Widget _dishCard(Dish dish) {
    final qty = _cart[dish.id] ?? 0;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppShadows.soft,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.network(
                  _api.imageUrl(dish.imageUrl),
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    color: AppColors.coralSoft,
                    child: const Icon(
                      Icons.restaurant_rounded,
                      color: AppColors.coral,
                      size: 34,
                    ),
                  ),
                ),
                // 图片底部压一层很淡的暗场，价格胶囊才压得住
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 72,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0),
                          Colors.black.withValues(alpha: 0.22),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 10,
                  bottom: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          size: 15,
                          color: AppColors.sun,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '${dish.priceStars}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (qty > 0)
                  Positioned(
                    right: 10,
                    top: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.coral,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Text(
                        '已选 $qty',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        dish.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        '现点现做 · 家庭份',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (qty == 0)
                  IconButton.filled(
                    onPressed: () => _changeQty(dish.id, 1),
                    icon: const Icon(Icons.add_rounded, size: 20),
                    tooltip: '加一份',
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.coral,
                      minimumSize: const Size(38, 38),
                    ),
                  )
                else
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _CircleChip(
                        icon: Icons.remove_rounded,
                        onTap: () => _changeQty(dish.id, qty - 1),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Text(
                          '$qty',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      _CircleChip(
                        icon: Icons.add_rounded,
                        filled: true,
                        onTap: () => _changeQty(dish.id, qty + 1),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _cartBar(BuildContext context) {
    return Positioned(
      left: 16,
      right: 16,
      bottom: 16,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 10, 10, 10),
            decoration: BoxDecoration(
              color: AppColors.ink,
              borderRadius: BorderRadius.circular(24),
              boxShadow: AppShadows.lifted,
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.shopping_basket_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$_cartCount 道菜',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          size: 13,
                          color: AppColors.sun,
                        ),
                        Text(
                          ' 合计 $_totalStars 颗',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const Spacer(),
                FilledButton(
                  onPressed: _submitting ? null : _openCheckout,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(_submitting ? '下单中…' : '去下单'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckoutRow extends StatelessWidget {
  const _CheckoutRow({
    required this.dish,
    required this.qty,
    required this.onMinus,
    required this.onPlus,
  });

  final Dish? dish;
  final int qty;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.peach,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.restaurant_rounded, color: AppColors.coral),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dish?.name ?? '菜品已下架',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  '${dish?.priceStars ?? 0} 颗星 / 份',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          _CircleChip(icon: Icons.remove, onTap: onMinus),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              '$qty',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          _CircleChip(icon: Icons.add, filled: true, onTap: onPlus),
        ],
      ),
    );
  }
}

class _CircleChip extends StatelessWidget {
  const _CircleChip({
    required this.icon,
    required this.onTap,
    this.filled = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: filled ? AppColors.coral : AppColors.coralSoft,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: 18,
          color: filled ? Colors.white : AppColors.coral,
        ),
      ),
    );
  }
}
