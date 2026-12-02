# AGENTS.md — 顾客端接手说明

## 技术边界

- Flutter + `http`；UI 和状态在 `lib/main.dart`，数据模型与 API 调用在 `lib/api.dart`。
- 不做星星余额账本、预约、菜品编辑、登录鉴权；这些属于服务端或后续需求。
- 只通过 HTTP/JSON 访问服务端，不直连数据库，不引入本地数据库。

## 必须保持的行为合同

1. 进入页面先拉取上架菜单；网络失败时给出可重试的错误状态，不能留空白屏。
2. 下单过程中禁止重复提交；提交成功后清空购物车并刷新菜单。
3. 菜品是否上架、菜品价格、图片路径只信任服务端返回，前端不写死价格。
4. 服务端返回的图片路径是 `/uploads/...`，必须通过 `ApiClient.imageUrl` 拼接完整地址。
5. 轮询为静默刷新：后台刷新失败时保留上次菜单，不要反复打断当前操作。
6. 下单失败提示使用服务端返回的 `detail`；没有 `detail` 时显示通用请求失败。

## 代码约定

- 新增服务端字段时，先更新 `lib/api.dart` 的 `Dish` / `Order` / `OrderItem` JSON 映射。
- 购物车只保存 `dish_id -> 数量`；菜品信息从当前菜单列表查找。
- 不要在工程内硬编码服务端地址；统一走 `--dart-define=BASE_URL`。
- 关键流程和错误统一走 `lib/logger.dart`，不要在业务代码里直接 `print`；`scripts/run.ps1` 会把 `flutter run` 输出落到 `logs/`。

## 验证命令

```powershell
flutter analyze
flutter test
flutter build web
```

`test/live_api_test.dart` 会连本机 `8000` 后端读取菜单、下单并把测试订单标记完成；后端未启动时不要单独跑这个文件。
