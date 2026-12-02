import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../logger.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// 申请记录页：一条时间线，写清「什么时候申请、厨师什么时候批的」。
class StarHistoryPage extends StatefulWidget {
  const StarHistoryPage({super.key, required this.session});

  final Session session;

  @override
  State<StarHistoryPage> createState() => _StarHistoryPageState();
}

class _StarHistoryPageState extends State<StarHistoryPage> {
  late final ApiClient _api = widget.session.api;
  List<StarRequest> _requests = [];
  bool _loading = true;
  String? _error;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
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
      final requests = await _api.starRequests();
      if (!mounted) return;
      setState(() {
        _requests = requests;
        _error = null;
        _loading = false;
      });
    } catch (e, stackTrace) {
      if (!mounted) return;
      logError('申请记录加载失败', e, stackTrace);
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  int get _approvedStars => _requests
      .where((r) => r.status == 'approved')
      .fold(0, (sum, r) => sum + r.amount);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 4,
        title: const Text(
          '申请记录',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            PageBody(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _summary(),
                  const SizedBox(height: 16),
                  if (_loading && _requests.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 60),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_error != null && _requests.isEmpty) ...[
                    EmptyState(
                      icon: Icons.cloud_off_rounded,
                      title: '记录拉不下来',
                      subtitle: _error,
                    ),
                    FilledButton(onPressed: _load, child: const Text('再试一次')),
                  ] else if (_requests.isEmpty)
                    const EmptyState(
                      icon: Icons.history_rounded,
                      title: '还没有申请记录',
                      subtitle: '在申请页点一下，就会留下一条',
                    )
                  else
                    for (final (index, request) in _requests.indexed)
                      _timelineRow(request, first: index == 0),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summary() {
    return SurfaceCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Row(
        children: [
          _metric('申请总数', '${_requests.length} 次'),
          Container(
            width: 1,
            height: 28,
            margin: const EdgeInsets.symmetric(horizontal: 18),
            color: AppColors.line,
          ),
          _metric('批到的星星', '$_approvedStars 颗'),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.coralSoft,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: const Text(
              '一次一颗',
              style: TextStyle(
                color: AppColors.coral,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _metric(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ],
    );
  }

  Widget _timelineRow(StarRequest request, {required bool first}) {
    final (label, color, bg, icon) = switch (request.status) {
      'approved' => ('厨师已批', AppColors.mint, AppColors.mintSoft, Icons.check),
      'rejected' => (
        '厨师拒绝',
        AppColors.danger,
        const Color(0xFFFCECEC),
        Icons.close,
      ),
      _ => ('等厨师批', AppColors.coral, AppColors.coralSoft, Icons.schedule),
    };

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  margin: const EdgeInsets.only(top: 22),
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
                Expanded(
                  child: Container(
                    width: 2,
                    color: first ? Colors.transparent : AppColors.line,
                    margin: const EdgeInsets.only(top: 2),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SurfaceCard(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '申请 1 颗星',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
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
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(icon, size: 13, color: color),
                              const SizedBox(width: 4),
                              Text(
                                label,
                                style: TextStyle(
                                  color: color,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _stamp(
                      '申请时间',
                      formatFullTime(request.createdAt),
                      AppColors.inkSoft,
                    ),
                    const SizedBox(height: 4),
                    _stamp(
                      '处理时间',
                      request.decidedAt == null
                          ? '还没处理'
                          : formatFullTime(request.decidedAt!),
                      request.decidedAt == null
                          ? AppColors.muted
                          : AppColors.inkSoft,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stamp(String label, String value, Color color) {
    return Row(
      children: [
        SizedBox(
          width: 64,
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ),
        Text(value, style: TextStyle(fontSize: 12.5, color: color)),
      ],
    );
  }
}
