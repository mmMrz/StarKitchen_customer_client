import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// 轻量运行日志。
///
/// 三条去向：
/// 1. 浏览器控制台（`flutter run` 或 F12），`scripts/run.ps1` 会把控制台写进项目 `logs/`；
/// 2. 批量上报到后端 `POST /api/client-logs`，后端落到 `backend/logs/customer-web.log`，
///    这样手机上用 Chrome 跑也能事后翻日志；
/// 3. 上报失败就留在内存队列里等下次，最多攒 200 行，不阻塞业务。
///
/// 不引入日志框架，保持家庭项目依赖最小。
String? _sinkBase;
Timer? _timer;
final List<String> _buffer = <String>[];
const int _flushThreshold = 20;
const int _maxBuffer = 200;

/// 在 `runApp` 前调用，告诉日志往哪儿上报（一般就是后端根地址）。
void configureLogSink(String baseUrl) {
  _sinkBase = baseUrl;
  _timer ??= Timer.periodic(const Duration(seconds: 3), (_) => flushLogs());
}

String _stamp() => DateTime.now().toIso8601String();

void _emit(String level, String message) {
  final line = '[${_stamp()}] $level $message';
  // ignore: avoid_print
  print(line);
  _buffer.add(line);
  if (_buffer.length > _maxBuffer) {
    _buffer.removeRange(0, _buffer.length - _maxBuffer);
  }
  if (_buffer.length >= _flushThreshold) {
    flushLogs();
  }
}

/// 把缓冲区推给后端；失败保留，下一轮再试。
Future<void> flushLogs() async {
  final base = _sinkBase;
  if (base == null || _buffer.isEmpty) return;
  final batch = List<String>.from(_buffer);
  _buffer.removeRange(0, batch.length);
  try {
    await http
        .post(
          Uri.parse('$base/api/client-logs'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({'source': 'customer-web', 'lines': batch}),
        )
        .timeout(const Duration(seconds: 3));
  } catch (_) {
    _buffer.insertAll(0, batch);
    if (_buffer.length > _maxBuffer) {
      _buffer.removeRange(0, _buffer.length - _maxBuffer);
    }
  }
}

void logInfo(String message) => _emit('INFO', message);

void logError(String message, Object error, [StackTrace? stackTrace]) {
  _emit('ERROR', '$message: $error');
  if (stackTrace != null) {
    _emit('ERROR', stackTrace.toString());
  }
}
