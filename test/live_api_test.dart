import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:customer/api.dart';

/// 连真实后端的 API 冒烟测试：账户、菜单、下单、状态流转。
///
/// 默认跳过（会扣真实账户的星星、往真实库里写订单）。需要时先启动后端再跑：
///   PowerShell: $env:LIVE_API="1"; flutter test test/live_api_test.dart
void main() {
  final enabled = Platform.environment['LIVE_API'] == '1';

  test('live backend 账户/菜单/下单/完成', () async {
    final api = ApiClient();
    final customer = await api.account('customer');
    expect(customer.stars, greaterThanOrEqualTo(1));

    final dishes = await api.menu();
    expect(dishes.length, greaterThanOrEqualTo(3));

    final dish = dishes.first;
    final order = await api.placeOrder([OrderLine(dishId: dish.id, qty: 1)]);
    expect(order.totalStars, dish.priceStars);
    expect(order.status, 'pending');
    expect(order.items.single.qty, 1);

    final client = http.Client();
    for (final status in ['accepted', 'done']) {
      final res = await client.patch(
        Uri.parse('http://localhost:8000/api/orders/${order.id}/status'),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode({'status': status}),
      );
      expect(res.statusCode, 200, reason: res.body);
    }
    client.close();
  }, skip: enabled ? false : '需要 LIVE_API=1 且本机 8000 端口有后端');
}
