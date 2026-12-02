import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../logger.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'star_history_page.dart';

/// 申请星星页：一次申请 1 颗，厨师同意后到账；右上角进完整申请记录。
class StarRequestPage extends StatefulWidget {
  const StarRequestPage({super.key, required this.session});

  final Session session;

  @override
  State<StarRequestPage> createState() => _StarRequestPageState();
}

class _StarRequestPageState extends State<StarRequestPage> {
  late final ApiClient _api = widget.session.api;
  List<StarRequest> _requests = [];
  bool _loading = true;
  bool _submitting = false;
  String? _error;
  Timer? _poll;

  static const int _previewCount = 3;

  @override
  void initState() {
    super.initState();
    _load();
    _poll = Timer.periodic(const Duration(seconds: 5), (_) {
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
      if (!silent) await widget.session.refresh();
    } catch (e, stackTrace) {
      if (!mounted) return;
      logError('申请记录加载失败', e, stackTrace);
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  int get _pendingCount => _requests.where((r) => r.status == 'pending').length;

  Future<void> _apply() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      await _api.createStarRequest();
      logInfo('星星申请已提交');
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('申请发出去啦，等厨师批一颗给你')));
      await _load();
    } catch (e, stackTrace) {
      logError('星星申请失败', e, stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _openHistory() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StarHistoryPage(session: widget.session),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.session,
      builder: (context, _) => RefreshIndicator(
        onRefresh: () async {
          await _load();
          await widget.session.refresh();
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 26),
          children: [
            PageBody(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionHeader(
                    title: '星星',
                    subtitle: '一次申请一颗，厨师点头就到账',
                    trailing: _historyEntry(),
                  ),
                  _hero(),
                  const SizedBox(height: 22),
                  SectionHeader(
                    title: '最近记录',
                    subtitle: _requests.isEmpty
                        ? null
                        : '共 ${_requests.length} 条，点右上角看全部',
                    trailing: _pendingCount > 0
                        ? Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.coralSoft,
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                            ),
                            child: Text(
                              '$_pendingCount 条等审批',
                              style: const TextStyle(
                                color: AppColors.coral,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          )
                        : null,
                  ),
                  _recent(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _historyEntry() {
    return TextButton.icon(
      onPressed: _openHistory,
      style: TextButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.ink,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          side: const BorderSide(color: AppColors.line),
        ),
        textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
      ),
      icon: const Icon(Icons.receipt_long_rounded, size: 16),
      label: const Text('申请记录'),
    );
  }

  Widget _hero() {
    final stars = widget.session.stars;
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF9774F), Color(0xFFE2543A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.surface),
        boxShadow: [
          BoxShadow(
            color: AppColors.coral.withValues(alpha: 0.28),
            blurRadius: 26,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text(
                '当前星星',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.4,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: const Text(
                  '下单扣星 · 取消退回',
                  style: TextStyle(color: Colors.white, fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$stars',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 54,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1.5,
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(left: 6, bottom: 8),
                child: Icon(Icons.star_rounded, color: AppColors.sun, size: 26),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _submitting ? null : _apply,
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.coral,
              minimumSize: const Size(0, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.chip + 4),
              ),
            ),
            icon: const Icon(Icons.add_circle_outline, size: 19),
            label: Text(
              _submitting ? '提交中…' : '申请得到 1 颗星',
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _recent() {
    if (_loading && _requests.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null && _requests.isEmpty) {
      return Column(
        children: [
          EmptyState(
            icon: Icons.cloud_off_rounded,
            title: '记录拉不下来',
            subtitle: _error,
          ),
          FilledButton(onPressed: _load, child: const Text('再试一次')),
        ],
      );
    }
    if (_requests.isEmpty) {
      return const EmptyState(
        icon: Icons.auto_awesome_rounded,
        title: '还没申请过',
        subtitle: '点上面的按钮，一次要一颗',
      );
    }
    final preview = _requests.take(_previewCount).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final request in preview) _requestRow(request),
        if (_requests.length > preview.length)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: TextButton(
              onPressed: _openHistory,
              child: Text('查看全部 ${_requests.length} 条记录'),
            ),
          ),
      ],
    );
  }

  Widget _requestRow(StarRequest request) {
    final (label, color, bg) = switch (request.status) {
      'approved' => ('厨师已批', AppColors.mint, AppColors.mintSoft),
      'rejected' => ('被拒了', AppColors.danger, const Color(0xFFFCECEC)),
      _ => ('等厨师批', AppColors.coral, AppColors.coralSoft),
    };
    final decided = request.decidedAt;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SurfaceCard(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        onTap: _openHistory,
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.sunSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.star_rounded, color: AppColors.sun),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '申请 ${request.amount} 颗星',
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    decided == null
                        ? '${formatFullTime(request.createdAt)} 提交'
                        : '${formatFullTime(request.createdAt)} → ${formatFullTime(decided)}',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
      ),
    );
  }
}
