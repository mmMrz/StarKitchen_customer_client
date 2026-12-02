import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'logger.dart';

/// 全局会话：固定账户「张晶」+ 星星余额，三端页面共用。
/// 页面是否可见。切到后台/换标签时各页轮询暂停，少发无意义的请求。
bool customerAppActive = true;

class Session extends ChangeNotifier {
  Session(this.api);

  final ApiClient api;

  Account? account;
  String? error;
  bool _refreshing = false;

  int get stars => account?.stars ?? 0;

  Future<void> refresh() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      final next = await api.account('customer');
      account = next;
      error = null;
    } catch (e, stackTrace) {
      error = '$e';
      logError('账户刷新失败', e, stackTrace);
    } finally {
      _refreshing = false;
      notifyListeners();
    }
  }
}
