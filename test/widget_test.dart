import 'package:flutter_test/flutter_test.dart';

import 'package:customer/api.dart';

void main() {
  test('Account.fromJson 解析账户与星星', () {
    final account = Account.fromJson(const {
      'id': 2,
      'role': 'customer',
      'name': '张晶',
      'stars': 20,
    });

    expect(account.name, '张晶');
    expect(account.stars, 20);
    expect(account.copyWith(stars: 18).stars, 18);
  });

  test('Dish.fromJson 按服务端字段解析', () {
    final dish = Dish.fromJson(const {
      'id': 1,
      'name': '红烧牛肉',
      'image_url': '/uploads/seed.jpg',
      'price_stars': 3,
      'available': true,
      'created_at': '2026-12-02T00:00:00+00:00',
    });

    expect(dish.name, '红烧牛肉');
    expect(dish.priceStars, 3);
    expect(dish.available, isTrue);
  });

  test('Order.fromJson 解析明细、总价与客户', () {
    final order = Order.fromJson(const {
      'id': 7,
      'customer_id': 2,
      'created_at': '2026-12-02T00:00:00+00:00',
      'status': 'accepted',
      'total_stars': 6,
      'items': [
        {
          'dish_id': 1,
          'name': '红烧牛肉',
          'image_url': '/uploads/seed.jpg',
          'price_stars': 3,
          'qty': 2,
          'subtotal_stars': 6,
        },
      ],
    });

    expect(order.customerId, 2);
    expect(order.status, 'accepted');
    expect(order.totalStars, 6);
    expect(order.items.single.qty, 2);
  });

  test('StarRequest.fromJson 区分待审批与已处理', () {
    final pending = StarRequest.fromJson(const {
      'id': 3,
      'account_id': 2,
      'amount': 1,
      'status': 'pending',
      'created_at': '2026-12-02T00:00:00+00:00',
      'decided_at': null,
    });
    final approved = StarRequest.fromJson(const {
      'id': 2,
      'account_id': 2,
      'amount': 1,
      'status': 'approved',
      'created_at': '2026-12-02T00:00:00+00:00',
      'decided_at': '2026-12-02T01:00:00+00:00',
    });

    expect(pending.status, 'pending');
    expect(pending.decidedAt, isNull);
    expect(approved.status, 'approved');
    expect(approved.decidedAt, isNotNull);
  });
}
