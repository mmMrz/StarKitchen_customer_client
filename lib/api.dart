// 服务端 API 客户端与数据模型（顾客端）。
//
// 地址优先级：构造参数 > --dart-define=BASE_URL=... > 网页用当前页面同源 > localhost。
// 网页一般由后端根路径直接托管，同源最稳，换机器换 IP 都不用重编。
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

import 'logger.dart';

class ApiException implements Exception {
  ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class Account {
  Account({
    required this.id,
    required this.role,
    required this.name,
    required this.stars,
  });

  final int id;
  final String role;
  final String name;
  final int stars;

  Account copyWith({int? stars}) =>
      Account(id: id, role: role, name: name, stars: stars ?? this.stars);

  factory Account.fromJson(Map<String, dynamic> json) => Account(
    id: json['id'] as int,
    role: json['role'] as String,
    name: json['name'] as String,
    stars: json['stars'] as int,
  );
}

class Dish {
  Dish({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.priceStars,
    required this.available,
    required this.createdAt,
  });

  final int id;
  final String name;
  final String imageUrl;
  final int priceStars;
  final bool available;
  final String createdAt;

  factory Dish.fromJson(Map<String, dynamic> json) => Dish(
    id: json['id'] as int,
    name: json['name'] as String,
    imageUrl: json['image_url'] as String,
    priceStars: json['price_stars'] as int,
    available: json['available'] as bool,
    createdAt: json['created_at'] as String,
  );
}

class OrderItem {
  OrderItem({
    required this.dishId,
    required this.name,
    required this.imageUrl,
    required this.priceStars,
    required this.qty,
    required this.subtotalStars,
  });

  final int dishId;
  final String name;
  final String imageUrl;
  final int priceStars;
  final int qty;
  final int subtotalStars;

  factory OrderItem.fromJson(Map<String, dynamic> json) => OrderItem(
    dishId: json['dish_id'] as int,
    name: json['name'] as String,
    imageUrl: json['image_url'] as String,
    priceStars: json['price_stars'] as int,
    qty: json['qty'] as int,
    subtotalStars: json['subtotal_stars'] as int,
  );
}

class Order {
  Order({
    required this.id,
    required this.customerId,
    required this.createdAt,
    required this.status,
    required this.totalStars,
    required this.items,
    this.acceptedAt,
    this.doneAt,
  });

  final int id;
  final int customerId;
  final String createdAt;
  final String status;
  final int totalStars;
  final List<OrderItem> items;

  /// 厨师接单时刻，未接单为 null。
  final String? acceptedAt;

  /// 厨师出菜完成时刻，未完成（含已取消）为 null。
  final String? doneAt;

  factory Order.fromJson(Map<String, dynamic> json) => Order(
    id: json['id'] as int,
    customerId: json['customer_id'] as int,
    createdAt: json['created_at'] as String,
    status: json['status'] as String,
    totalStars: json['total_stars'] as int,
    items: (json['items'] as List)
        .map((e) => OrderItem.fromJson(e as Map<String, dynamic>))
        .toList(),
    acceptedAt: json['accepted_at'] as String?,
    doneAt: json['done_at'] as String?,
  );
}

class StarRequest {
  StarRequest({
    required this.id,
    required this.accountId,
    required this.amount,
    required this.status,
    required this.createdAt,
    required this.decidedAt,
  });

  final int id;
  final int accountId;
  final int amount;
  final String status;
  final String createdAt;
  final String? decidedAt;

  factory StarRequest.fromJson(Map<String, dynamic> json) => StarRequest(
    id: json['id'] as int,
    accountId: json['account_id'] as int,
    amount: json['amount'] as int,
    status: json['status'] as String,
    createdAt: json['created_at'] as String,
    decidedAt: json['decided_at'] as String?,
  );
}

class OrderLine {
  OrderLine({required this.dishId, required this.qty});

  final int dishId;
  final int qty;
}

class ApiClient {
  ApiClient({String? baseUrl})
    : base = (baseUrl ?? _defaultBase()).replaceAll(RegExp(r'/+$'), '');

  static String _defaultBase() {
    const fromEnv = String.fromEnvironment('BASE_URL');
    if (fromEnv.isNotEmpty) return fromEnv;
    if (kIsWeb) return Uri.base.origin; // 后端托管网页时同源
    return 'http://localhost:8000';
  }

  final String base;
  final http.Client _client = http.Client();

  Uri _uri(String path, [Map<String, String>? query]) => Uri.parse('$base$path')
      .replace(queryParameters: query == null || query.isEmpty ? null : query);

  Future<Account> account(String role) async {
    logInfo('GET /api/accounts/$role');
    final res = await _client.get(_uri('/api/accounts/$role'));
    if (res.statusCode != 200) {
      logError('GET /api/accounts/$role 失败', res.statusCode);
      throw ApiException(_message(res));
    }
    return Account.fromJson(
      jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>,
    );
  }

  Future<List<Dish>> menu({bool availableOnly = true}) async {
    logInfo('GET /api/menu availableOnly=$availableOnly');
    final res = await _client.get(
      _uri('/api/menu', {'available_only': availableOnly ? '1' : '0'}),
    );
    if (res.statusCode != 200) {
      logError('GET /api/menu 失败', res.statusCode);
      throw ApiException(_message(res));
    }
    final list = jsonDecode(utf8.decode(res.bodyBytes)) as List;
    logInfo('GET /api/menu 成功，${list.length} 道菜');
    return list.map((e) => Dish.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Order> placeOrder(List<OrderLine> lines) async {
    logInfo('POST /api/orders，${lines.length} 个菜品');
    final res = await _client.post(
      _uri('/api/orders'),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({
        'items': lines.map((l) => {'dish_id': l.dishId, 'qty': l.qty}).toList(),
      }),
    );
    if (res.statusCode != 201) {
      logError('POST /api/orders 失败', res.statusCode);
      throw ApiException(_message(res));
    }
    final order = Order.fromJson(
      jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>,
    );
    logInfo('POST /api/orders 成功，订单 #${order.id}，${order.totalStars} 颗星');
    return order;
  }

  Future<List<Order>> orders({String? status}) async {
    logInfo('GET /api/orders status=$status');
    final res = await _client.get(_uri('/api/orders', {'status': ?status}));
    if (res.statusCode != 200) {
      logError('GET /api/orders 失败', res.statusCode);
      throw ApiException(_message(res));
    }
    final list = jsonDecode(utf8.decode(res.bodyBytes)) as List;
    logInfo('GET /api/orders 成功，${list.length} 笔');
    return list.map((e) => Order.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<StarRequest>> starRequests({String? status}) async {
    logInfo('GET /api/star-requests status=$status');
    final res = await _client.get(
      _uri('/api/star-requests', {'role': 'customer', 'status': ?status}),
    );
    if (res.statusCode != 200) {
      logError('GET /api/star-requests 失败', res.statusCode);
      throw ApiException(_message(res));
    }
    final list = jsonDecode(utf8.decode(res.bodyBytes)) as List;
    return list
        .map((e) => StarRequest.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<StarRequest> createStarRequest() async {
    logInfo('POST /api/star-requests');
    final res = await _client.post(_uri('/api/star-requests'));
    if (res.statusCode != 201) {
      logError('POST /api/star-requests 失败', res.statusCode);
      throw ApiException(_message(res));
    }
    return StarRequest.fromJson(
      jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>,
    );
  }

  String imageUrl(String path) => '$base$path';

  String _message(http.Response res) {
    try {
      final body =
          jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      return body['detail']?.toString() ?? '请求失败（${res.statusCode}）';
    } catch (_) {
      return '请求失败（${res.statusCode}）';
    }
  }
}
