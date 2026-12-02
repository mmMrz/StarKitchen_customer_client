import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'logger.dart';
import 'pages/menu_page.dart';
import 'pages/profile_page.dart';
import 'pages/star_request_page.dart';
import 'session.dart';
import 'theme.dart';

void main() {
  // 网页端日志除了控制台，也批量上报到后端落盘（backend/logs/customer-web.log）。
  configureLogSink(ApiClient().base);
  runApp(const CustomerApp());
}

class CustomerApp extends StatelessWidget {
  const CustomerApp({super.key, this.api});

  final ApiClient? api;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '星星厨房',
      debugShowCheckedModeBanner: false,
      theme: buildCustomerTheme(),
      home: CustomerShell(api: api),
    );
  }
}

class CustomerShell extends StatefulWidget {
  const CustomerShell({super.key, this.api});

  final ApiClient? api;

  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends State<CustomerShell>
    with WidgetsBindingObserver {
  late final Session _session = Session(widget.api ?? ApiClient());
  int _index = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _session.refresh();
    _timer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (customerAppActive) _session.refresh();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    if (customerAppActive != active) {
      customerAppActive = active;
      logInfo('页面可见性切换：$state，轮询${active ? '恢复' : '暂停'}');
      if (active) _session.refresh();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _index,
          children: [
            MenuPage(
              session: _session,
              onApplyStars: () => setState(() => _index = 1),
            ),
            StarRequestPage(session: _session),
            ProfilePage(session: _session),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.restaurant_menu_rounded),
            selectedIcon: Icon(Icons.restaurant_menu_rounded),
            label: '点菜',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome),
            label: '申请星星',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: '我的',
          ),
        ],
      ),
    );
  }
}
