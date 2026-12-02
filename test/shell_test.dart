import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:customer/api.dart';
import 'package:customer/main.dart';

/// 假后端：只为渲染测试提供数据，不碰网络。
class _FakeApi extends ApiClient {
  _FakeApi() : super(baseUrl: 'http://localhost:8000');

  @override
  Future<Account> account(String role) async =>
      Account(id: 2, role: 'customer', name: '张晶', stars: 18);

  @override
  Future<List<Dish>> menu({bool availableOnly = true}) async => [
    Dish(
      id: 1,
      name: '红烧牛肉',
      imageUrl: '/uploads/a.jpg',
      priceStars: 3,
      available: true,
      createdAt: '2026-12-02T00:00:00+00:00',
    ),
    Dish(
      id: 2,
      name: '番茄炖牛腩',
      imageUrl: '/uploads/b.jpg',
      priceStars: 4,
      available: true,
      createdAt: '2026-12-02T00:00:00+00:00',
    ),
  ];

  @override
  Future<List<StarRequest>> starRequests({String? status}) async => [
    StarRequest(
      id: 1,
      accountId: 2,
      amount: 1,
      status: 'pending',
      createdAt: '2026-12-02T00:00:00+00:00',
      decidedAt: null,
    ),
    StarRequest(
      id: 2,
      accountId: 2,
      amount: 1,
      status: 'approved',
      createdAt: '2026-12-01T00:00:00+00:00',
      decidedAt: '2026-12-01T01:00:00+00:00',
    ),
  ];
}

void main() {
  testWidgets('三 Tab 能渲染且可切换', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(CustomerApp(api: _FakeApi()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('今天想吃点什么？'), findsOneWidget);
    expect(find.text('红烧牛肉'), findsOneWidget);
    expect(find.text('18'), findsWidgets);

    await tester.tap(find.text('我的'));
    await tester.pump();
    expect(find.text('我的星星'), findsOneWidget);

    await tester.tap(find.text('申请星星'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('申请得到 1 颗星'), findsOneWidget);
    expect(find.text('申请记录'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
