import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:zella_admin_flutter/features/auth/data/models/user_model.dart';
import 'package:zella_admin_flutter/features/posts/post_form_screen.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:zella_admin_flutter/core/security/role_access.dart';
import 'package:zella_admin_flutter/features/auth/presentation/provider/auth_provider.dart';
import 'package:zella_admin_flutter/features/inventory/presentation/providers/inventory_provider.dart';
import 'package:zella_admin_flutter/features/inventory/presentation/screens/inventory_screen.dart';
import 'package:zella_admin_flutter/features/promotions/presentation/screens/promotions_screen.dart';
import 'package:zella_admin_flutter/main.dart';
import 'package:zella_admin_flutter/screens/unauthorized_screen.dart';

import 'support/fake_auth.dart';

class _FakeInventory extends InventoryProvider {
  @override
  Future<void> loadItems() async {}

  @override
  Future<({int lowStock, int outOfStock})> stockAlerts() async =>
      (lowStock: 0, outOfStock: 0);
}

class _EditorAuth extends FakeAuth {
  _EditorAuth() : super(role: 'WAREHOUSE');

  @override
  UserModel get user => UserModel(
    id: 1,
    email: 'test@example.test',
    username: 'test',
    roles: ['WAREHOUSE'],
    activeRole: 'WAREHOUSE',
    permissions: [
      'INVENTORY_VIEW',
      'POST_VIEW',
      'POST_CREATE',
      'SUPPLIER_CREATE',
    ],
  );
}

void main() {
  testWidgets('Sidebar protects a post draft and clears departed filters', (
    tester,
  ) async {
    dotenv.loadFromString(
      envString: 'API_BASE_URL=http://localhost:8080/api/v1',
    );
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1400, 1000);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final workspace = GlobalKey<MainScreenState>();
    final inventory = _FakeInventory();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>(create: (_) => _EditorAuth()),
          ChangeNotifierProvider<InventoryProvider>(create: (_) => inventory),
        ],
        child: MaterialApp(
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            FlutterQuillLocalizations.delegate,
          ],
          home: MainScreen(key: workspace),
        ),
      ),
    );
    await tester.pumpAndSettle();
    inventory.search('Áo khoác');
    inventory.filter('low');
    inventory.page(2);

    await workspace.currentState!.navigate('/posts/form');
    await tester.pumpAndSettle();
    expect(inventory.query, isEmpty);
    expect(inventory.status, 'all');
    expect(inventory.currentPage, 0);

    await tester.enterText(find.byType(TextFormField).first, 'Bài chưa lưu');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Bỏ thay đổi chưa lưu?'), findsOneWidget);
    await tester.tap(find.text('Tiếp tục chỉnh sửa'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tồn kho'));
    await tester.pumpAndSettle();
    expect(find.text('Bỏ thay đổi chưa lưu?'), findsOneWidget);
    expect(find.text('Bài chưa lưu'), findsOneWidget);
    await tester.tap(find.text('Bỏ thay đổi'));
    await tester.pumpAndSettle();
    expect(find.byType(PostFormScreen), findsNothing);
    expect(find.byType(InventoryScreen), findsOneWidget);

    await workspace.currentState!.navigate('/suppliers/form');
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'Nhà cung cấp mới',
    );
    await tester.tap(find.text('Tồn kho'));
    await tester.pumpAndSettle();
    expect(find.text('Bỏ thay đổi chưa lưu?'), findsOneWidget);
    await tester.tap(find.text('Tiếp tục chỉnh sửa'));
    await tester.pumpAndSettle();
    expect(find.text('Nhà cung cấp mới'), findsOneWidget);
    await tester.tap(find.text('Tồn kho'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bỏ thay đổi'));
    await tester.pumpAndSettle();
    expect(find.byType(InventoryScreen), findsOneWidget);
  });

  testWidgets('Sidebar shows restricted modules and opens 403 on click', (
    tester,
  ) async {
    dotenv.loadFromString(
      envString: 'API_BASE_URL=http://localhost:8080/api/v1',
    );
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1400, 900);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>(
            create: (_) => FakeAuth(role: 'WAREHOUSE'),
          ),
          ChangeNotifierProvider<InventoryProvider>(
            create: (_) => _FakeInventory(),
          ),
        ],
        child: const MaterialApp(home: MainScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final promotions = find.text('Voucher & Khuyến mãi');
    expect(promotions, findsOneWidget);
    await tester.tap(promotions);
    await tester.pumpAndSettle();
    expect(find.byType(UnauthorizedScreen), findsOneWidget);
    expect(find.byType(PromotionsScreen), findsNothing);

    await tester.tap(find.text('Quay lại'));
    await tester.pumpAndSettle();
    expect(find.byType(InventoryScreen), findsOneWidget);

    await tester.tap(promotions);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Về trang chủ'));
    await tester.pumpAndSettle();
    expect(find.byType(InventoryScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('Admin opens all back office modules', () {
    for (final route in [
      '/',
      '/reports',
      '/users',
      '/orders',
      '/inventory',
      '/products/edit',
    ]) {
      expect(RoleAccess.canOpen('ADMIN', route), isTrue, reason: route);
    }
    expect(RoleAccess.isBackOfficeRole('ADMIN'), isTrue);
    expect(RoleAccess.isBackOfficeRole('USER'), isFalse);
    expect(RoleAccess.home('ADMIN'), '/');
  });

  test('Each business role opens only its operational modules', () {
    expect(RoleAccess.canOpen('SALES', '/orders'), isTrue);
    expect(RoleAccess.canOpen('SALES', '/users'), isFalse);
    expect(RoleAccess.canOpen('WAREHOUSE', '/inventory'), isTrue);
    expect(RoleAccess.canOpen('WAREHOUSE', '/orders'), isTrue);
    expect(RoleAccess.canOpen('WAREHOUSE', '/vouchers'), isFalse);
    expect(RoleAccess.canOpen('MARKETING', '/vouchers'), isTrue);
    expect(RoleAccess.canOpen('MARKETING', '/orders'), isFalse);
    expect(RoleAccess.canOpen('CUSTOMER_SUPPORT', '/customers'), isTrue);
    expect(RoleAccess.canOpen('USER', '/orders'), isFalse);
    expect(RoleAccess.canOpen(null, '/'), isFalse);
    expect(RoleAccess.canOpen('MARKETING', '/bought-together'), isFalse);
    expect(RoleAccess.canOpen('ADMIN', '/bought-together'), isFalse);
    for (final role in ['USER', 'SALES', 'WAREHOUSE', 'CUSTOMER_SUPPORT']) {
      expect(RoleAccess.canOpen(role, '/bought-together'), isFalse);
    }
  });

  test('Custom role routes follow permissions from the active session', () {
    const permissions = ['INVENTORY_VIEW'];
    expect(
      RoleAccess.canOpen('STOCK_VIEWER', '/inventory', permissions),
      isTrue,
    );
    expect(RoleAccess.canOpen('STOCK_VIEWER', '/orders', permissions), isFalse);
    expect(RoleAccess.canOpen('WAREHOUSE', '/inventory', []), isFalse);
    expect(RoleAccess.home('STOCK_VIEWER', permissions), '/inventory');
  });
}
