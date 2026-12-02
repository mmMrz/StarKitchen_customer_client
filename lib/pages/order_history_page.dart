import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../logger.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// 点菜记录：从下单那一刻起全部留档，未接单 / 进行中 / 已完成 / 已取消都在。
class OrderHistoryPage extends StatefulWidget {
  const OrderHistoryPage({super.key, required this.api});

  final ApiClient api;

  @override
  State<OrderHistoryPage> createState() => _OrderHistoryPageState();
}

class _OrderHistoryPageState extends State<OrderHistoryPage> {
  final List<Order> _orders = [];
  String _filter = 'all';
  bool _loading = true;
  String? _error;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    logInfo('顾客端点菜记录页启动');
    _load();
    _poll = Timer.periodic(const Duration(seconds: 6), (_) {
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
      final orders = await widget.api.orders();
      if (!mounted) return;
      setState(() {
        _orders
          ..clear()
          ..addAll(orders);
        _error = null;
        _loading = false;
      });
    } catch (e, stackTrace) {
      if (!mounted) return;
      logError('点菜记录加载失败', e, stackTrace);
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  List<Order> get _visible => _filter == 'all'
      ? _orders
      : _orders.where((o) => o.status == _filter).toList();

  int get _spent => _orders
      .where((o) => o.status != 'cancelled')
      .fold(0, (sum, o) => sum + o.totalStars);

  int get _done => _orders.where((o) => o.status == 'done').length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 4,
        title: const Text(
          '点菜记录',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.3,
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            _summary(),
            const SizedBox(height: 14),
            _filters(),
            const SizedBox(height: 12),
            ..._body(),
          ],
        ),
      ),
    );
  }

  Widget _summary() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(AppRadius.surface),
        boxShadow: AppShadows.lifted,
      ),
      child: Row(
        children: [
          _stat('下单', '${_orders.length} 次'),
          _divider(),
          _stat('花掉', '$_spent 颗'),
          _divider(),
          _stat('吃到', '$_done 单'),
        ],
      ),
    );
  }

  Widget _divider() => Container(
    width: 1,
    height: 30,
    margin: const EdgeInsets.symmetric(horizontal: 14),
    color: Colors.white.withValues(alpha: 0.16),
  );

  Widget _stat(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: Colors.white54, fontSize: 11.5),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _filters() {
    const items = [
      ('all', '全部'),
      ('pending', '等接单'),
      ('accepted', '进行中'),
      ('done', '已完成'),
      ('cancelled', '已取消'),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: GestureDetector(
                onTap: () => setState(() => _filter = item.$1),
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: _filter == item.$1 ? AppColors.ink : Colors.white,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(
                      color: _filter == item.$1
                          ? AppColors.ink
                          : AppColors.line,
                    ),
                  ),
                  child: Text(
                    item.$2,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: _filter == item.$1
                          ? Colors.white
                          : AppColors.muted,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _body() {
    if (_loading && _orders.isEmpty) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 60),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (_error != null && _orders.isEmpty) {
      return [
        EmptyState(
          icon: Icons.cloud_off_rounded,
          title: '记录拉不下来',
          subtitle: _error,
        ),
        FilledButton(onPressed: _load, child: const Text('再试一次')),
      ];
    }
    final visible = _visible;
    if (visible.isEmpty) {
      return [
        EmptyState(
          icon: Icons.receipt_long_rounded,
          title: _orders.isEmpty ? '还没点过菜' : '这一段没有单',
          subtitle: _orders.isEmpty ? '去菜单点两下，下单就记在这' : '换个筛选看看',
        ),
      ];
    }
    return [for (final order in visible) _orderCard(order)];
  }

  /// 下单 / 接单 / 完成三个时间点，有哪个显示哪个。
  Widget _timeTrail(Order order) {
    final entries = <(String, String?)>[
      ('下单', order.createdAt),
      ('接单', order.acceptedAt),
      ('完成', order.doneAt),
    ].where((e) => e.$2 != null).toList();
    return Wrap(
      spacing: 12,
      runSpacing: 4,
      children: [
        for (final (label, iso) in entries)
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$label ',
                  style: const TextStyle(color: AppColors.muted),
                ),
                TextSpan(
                  text: formatFullTime(iso!),
                  style: const TextStyle(
                    color: AppColors.inkSoft,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            style: const TextStyle(fontSize: 11.5, height: 1.3),
          ),
      ],
    );
  }

  Widget _orderCard(Order order) {
    final (label, color, bg) = switch (order.status) {
      'accepted' => ('进行中', AppColors.mint, AppColors.mintSoft),
      'done' => ('已完成', AppColors.inkSoft, const Color(0xFFF1F2F4)),
      'cancelled' => ('已取消', AppColors.danger, const Color(0xFFFDECEC)),
      _ => ('等接单', AppColors.coral, AppColors.coralSoft),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SurfaceCard(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  '#${order.id}',
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    formatFullTime(order.createdAt),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 11.5,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      color: color,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _timeTrail(order),
            const SizedBox(height: 8),
            for (final item in order.items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13.5),
                      ),
                    ),
                    Text(
                      '×${item.qty}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '${item.subtotalStars}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      Icons.star_rounded,
                      size: 13,
                      color: AppColors.sun,
                    ),
                  ],
                ),
              ),
            if (order.status == 'cancelled') ...[
              const SizedBox(height: 6),
              const Text(
                '这单取消了，星星原额退回',
                style: TextStyle(color: AppColors.danger, fontSize: 11.5),
              ),
            ],
            const Divider(height: 20),
            Row(
              children: [
                const Icon(Icons.star_rounded, size: 17, color: AppColors.sun),
                Text(
                  ' 共 ${order.totalStars} 颗星',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                Text(
                  '${order.items.length} 道菜',
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 11.5,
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
