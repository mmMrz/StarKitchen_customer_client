# 星星厨房 · 顾客端

Flutter 工程，Web 优先，同一套代码后期可导出 Android APK。给点菜人使用：浏览菜品、加入购物车、用星星计价下单。

## 功能

- 只展示服务端上架的菜品：菜品图、菜名、星星定价。
- `+` 加入购物车；购物车支持增减数量、清空。
- 实时下单，不做预约；订单总价按服务端定价计算。
- 菜单 5 秒轮询一次，菜品下架后顾客端即时不再展示。

## 运行（Chrome 调试）

```powershell
cd customer
flutter pub get
./scripts/run.ps1
```

`run.ps1` 默认连接 Chrome，并把 `flutter run` 控制台输出写入 `logs/flutter-run-时间戳.log`。指定设备时：

```powershell
./scripts/run.ps1 -DeviceId <设备ID> -BaseUrl http://192.168.5.2:8000
```

## 构建

```powershell
# Web 静态产物，输出到 build/web；后端根路径直接托管该目录
flutter build web --release --dart-define=BASE_URL=http://192.168.5.2:8000

# 后期导出 Android APK
flutter build apk --release --dart-define=BASE_URL=http://192.168.5.2:8000
```

Web 产物构建完成后，浏览器访问后端地址 `http://192.168.5.2:8000/` 即可；不需要单独启动静态文件服务器。修改顾客端代码后需要重新执行 `flutter build web`。

## 运行日志

- 应用启动、菜单加载、下单成功或失败，由 `lib/logger.dart` 输出带时间戳的日志。
- `scripts/run.ps1` 通过 Tee 把控制台同时保存到 `logs/flutter-run-时间戳.log`。
- `logs/` 是运行时目录，已在 `.gitignore` 中忽略；报错分析优先看最新一份 `flutter-run-*.log`。

## 测试

后端在本机 `8000` 启动后：

```powershell
flutter test test/live_api_test.dart
```

该测试读取实时菜单、下一笔测试订单，并把订单标记完成以清理现场。

## 配置说明

- 本机后端地址：`http://192.168.5.2:8000`；`BASE_URL` 是服务端根地址，不带 `/api`。
- `--dart-define` 在编译期固定进产物，`flutter run` 和 `flutter build` 都必须传；后端电脑 IP 变化时同步替换。
- 后端启动要监听局域网：`uvicorn app.main:app --host 0.0.0.0 --port 8000`，否则手机连不上。
- 本工程不保存星星余额、不做本地菜品缓存；菜单和价格以服务端为准。
