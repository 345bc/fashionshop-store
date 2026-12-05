import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:zella_admin_flutter/features/auth/presentation/provider/auth_provider.dart';
import 'package:zella_admin_flutter/features/categories/data/models/category_response_model.dart';
import 'package:zella_admin_flutter/features/categories/presentation/providers/categories_provider.dart';
import 'package:zella_admin_flutter/features/suppliers/data/models/supplier_response_model.dart';
import 'package:zella_admin_flutter/features/suppliers/presentation/providers/suppliers_provider.dart';
import 'package:zella_admin_flutter/features/sizeguides/data/models/size_guide_response_model.dart';
import 'package:zella_admin_flutter/features/sizeguides/presentation/providers/size_guides_provider.dart';
import 'package:zella_admin_flutter/features/products/presentation/providers/product_variants_provider.dart';
import 'package:zella_admin_flutter/features/products/presentation/providers/products_provider.dart';
import 'package:zella_admin_flutter/features/products/data/models/product_response_model.dart';
import 'package:zella_admin_flutter/features/products/presentation/screens/product_form_screen.dart';
import 'package:zella_admin_flutter/features/products/presentation/screens/products_screen.dart';
import 'package:zella_admin_flutter/widgets/common/zella_checkbox.dart';

import 'support/fake_auth.dart';

class FormCategories extends CategoriesProvider {
  @override
  Future<void> loadOptions() async {}
  @override
  List<CategoryResponseModel> get options => [
    CategoryResponseModel.fromJson({'id': 1, 'name': 'Áo'}),
  ];
}

class FormSuppliers extends SuppliersProvider {
  @override
  Future<void> loadOptions() async {}
  @override
  List<SupplierResponseModel> get options => [
    SupplierResponseModel.fromJson({'id': 2, 'name': 'Nhà cung cấp'}),
  ];
}

class FormGuides extends SizeGuidesProvider {
  @override
  Future<void> loadItems() async {}
  @override
  List<SizeGuideResponseModel> get items => [
    SizeGuideResponseModel.fromJson({'id': 3, 'name': 'Bảng size'}),
  ];
}

class FormProducts extends ProductsProvider {
  int creates = 0;
  int updates = 0;
  int imageLoads = 0;
  Map<String, dynamic>? saved;
  @override
  Future<Map<String, dynamic>> createItem(Map<String, dynamic> data) async {
    creates++;
    saved = data;
    return {'id': 10};
  }

  @override
  Future<void> updateItem(int id, Map<String, dynamic> data) async {
    expect(id, 10);
    updates++;
    saved = data;
  }

  @override
  Future<List<Map<String, dynamic>>> loadImages(int id) async {
    imageLoads++;
    return [];
  }
}

class DeleteProducts extends ProductsProvider {
  Set<int>? requested;
  @override
  final items = [
    ProductResponseModel.fromJson({'id': 1, 'name': 'Áo mới'}),
    ProductResponseModel.fromJson({
      'id': 2,
      'name': 'Áo đã bán',
      'hasOrders': true,
    }),
  ];

  @override
  Future<void> loadItems({int page = 0, String? query}) async {}

  @override
  Future<({Set<int> deleted, Map<int, String> errors})> deleteItems(
    Set<int> ids,
  ) async {
    requested = ids;
    items.removeWhere((item) => item.id == 1);
    notifyListeners();
    return (
      deleted: {1},
      errors: {2: 'Sản phẩm đã có đơn hàng, không thể xóa.'},
    );
  }
}

class _FormVariants extends ProductVariantsProvider {
  final created = <Map<String, dynamic>>[];

  @override
  Future<
    ({List<Map<String, dynamic>> sizes, List<Map<String, dynamic>> colors})
  >
  loadOptions() async => (
    sizes: [
      {'id': 1, 'name': 'S'},
      {'id': 2, 'name': 'M'},
    ],
    colors: [
      {'id': 10, 'name': 'Đen'},
    ],
  );

  @override
  Future<Map<String, dynamic>> createItem(
    Map<String, dynamic> data, {
    bool refresh = true,
  }) async {
    created.add(data);
    return {'id': created.length};
  }
}

Future<void> openForm(
  WidgetTester tester,
  Widget dialog,
  FormProducts products, {
  double width = 1200,
  ProductVariantsProvider? variants,
}) async {
  tester.view.physicalSize = Size(width, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<CategoriesProvider>(
          create: (_) => FormCategories(),
        ),
        ChangeNotifierProvider<SuppliersProvider>(
          create: (_) => FormSuppliers(),
        ),
        ChangeNotifierProvider<SizeGuidesProvider>(create: (_) => FormGuides()),
        ChangeNotifierProvider<ProductsProvider>.value(value: products),
        if (variants != null)
          ChangeNotifierProvider<ProductVariantsProvider>.value(
            value: variants,
          ),
      ],
      child: MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () =>
                  Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => dialog)),
              child: const Text('Mở'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Mở'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(
    () => dotenv.loadFromString(
      envString: 'API_BASE_URL=http://localhost:8080/api/v1',
    ),
  );

  testWidgets('create starts empty and validates before calling API', (
    tester,
  ) async {
    final products = FormProducts();
    await openForm(tester, const ProductFormScreen(), products);
    expect(find.text('Thêm sản phẩm'), findsOneWidget);
    expect(products.imageLoads, 0);
    expect(find.byType(Dialog), findsNothing);
    await tester.ensureVisible(find.text('Đăng sản phẩm'));
    await tester.tap(find.text('Đăng sản phẩm'));
    await tester.pumpAndSettle();
    expect(find.text('Vui lòng nhập tên'), findsOneWidget);
    expect(products.creates, 0);
    expect(products.updates, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('create saves multiple inline variants in the product form', (
    tester,
  ) async {
    final products = FormProducts();
    final variants = _FormVariants();
    addTearDown(variants.dispose);
    await openForm(
      tester,
      const ProductFormScreen(allowVariants: true),
      products,
      variants: variants,
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nhập tên sản phẩm'),
      'Áo thử',
    );
    for (final (hint, option) in [
      ('Chọn danh mục', 'Áo'),
      ('Chọn nhà cung cấp', 'Nhà cung cấp'),
      ('Chọn bảng kích thước', 'Bảng size'),
    ]) {
      final field = find.widgetWithText(InkWell, hint);
      await tester.ensureVisible(field);
      await tester.tap(field);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, option));
      await tester.pumpAndSettle();
    }
    final basePrice = find.widgetWithText(TextFormField, '0');
    await tester.ensureVisible(basePrice);
    await tester.enterText(basePrice, '100000');

    final toggle = find.widgetWithText(SwitchListTile, 'Thêm biến thể');
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    for (final (hint, options) in [
      ('Chọn kích cỡ', ['S', 'M']),
      ('Chọn màu sắc', ['Đen']),
    ]) {
      final picker = find.widgetWithText(InkWell, hint);
      await tester.ensureVisible(picker);
      await tester.tap(picker);
      await tester.pumpAndSettle();
      for (final option in options) {
        await tester.tap(find.widgetWithText(ListTile, option));
        await tester.pump();
      }
      await tester.tap(find.text('Xong'));
      await tester.pumpAndSettle();
    }
    final variantPrice = find.widgetWithText(TextFormField, 'Nhập giá bán');
    await tester.ensureVisible(variantPrice);
    await tester.enterText(variantPrice, '120000');
    final submit = find.text('Đăng sản phẩm');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(products.creates, 1);
    expect(variants.created.map((v) => v['productId']), [10, 10]);
    expect(variants.created.map((v) => v['sizeId']), unorderedEquals([1, 2]));
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('edit prefills shared form and updates the existing product', (
    tester,
  ) async {
    final products = FormProducts();
    await openForm(
      tester,
      const ProductFormScreen(
        product: {
          'id': 10,
          'name': 'Áo ban đầu',
          'basePrice': 150000,
          'categoryId': 1,
          'supplierId': 2,
          'sizeGuideId': 3,
          'isActive': false,
        },
      ),
      products,
    );
    expect(find.text('Chỉnh sửa sản phẩm'), findsOneWidget);
    expect(products.imageLoads, 1);
    await tester.enterText(find.byType(TextFormField).first, 'Áo đã sửa');
    await tester.ensureVisible(find.text('Lưu nháp'));
    await tester.tap(find.text('Lưu nháp'));
    await tester.pumpAndSettle();
    expect(products.creates, 0);
    expect(products.updates, 1);
    expect(products.saved?['name'], 'Áo đã sửa');
    expect(products.saved?['isActive'], false);
    expect(products.saved?['categoryId'], 1);
    expect(find.text('Chỉnh sửa sản phẩm'), findsNothing);
    expect(find.text('Cập nhật sản phẩm thành công'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });
  testWidgets('ordered product name is read only', (tester) async {
    await openForm(
      tester,
      const ProductFormScreen(
        product: {
          'id': 10,
          'name': 'Áo đã có đơn',
          'basePrice': 150000,
          'categoryId': 1,
          'supplierId': 2,
          'sizeGuideId': 3,
          'hasOrders': true,
        },
      ),
      FormProducts(),
    );
    expect(
      tester.widget<TextField>(find.byType(TextField).first).readOnly,
      isTrue,
    );
    expect(
      find.text('Sản phẩm đã có đơn hàng, không thể đổi tên.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'bulk delete requires confirmation and reports skipped products',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final products = DeleteProducts();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>(create: (_) => FakeAuth()),
            ChangeNotifierProvider<CategoriesProvider>(
              create: (_) => FormCategories(),
            ),
            ChangeNotifierProvider<ProductsProvider>(create: (_) => products),
          ],
          child: const MaterialApp(home: ProductsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ZellaCheckbox).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Xóa sản phẩm đã chọn'));
      await tester.pumpAndSettle();
      expect(products.requested, isNull);
      await tester.tap(find.text('Xóa'));
      await tester.pumpAndSettle();
      expect(products.requested, {1, 2});
      expect(find.text('Áo mới'), findsNothing);
      expect(find.text('Áo đã bán'), findsOneWidget);
      expect(find.textContaining('Đã xóa 1/2 sản phẩm'), findsOneWidget);
      FToast().removeQueuedCustomToasts();
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('publish activates an inactive product', (tester) async {
    final products = FormProducts();
    await openForm(
      tester,
      const ProductFormScreen(
        product: {
          'id': 10,
          'name': 'Áo nháp',
          'basePrice': 150000,
          'categoryId': 1,
          'supplierId': 2,
          'sizeGuideId': 3,
          'isActive': false,
        },
      ),
      products,
    );
    await tester.ensureVisible(find.text('Lưu và đăng sản phẩm'));
    await tester.tap(find.text('Lưu và đăng sản phẩm'));
    await tester.pumpAndSettle();
    expect(products.saved?['isActive'], true);
    expect(products.updates, 1);
    expect(products.creates, 0);
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });
  testWidgets('product page fits a narrow screen without a dialog', (
    tester,
  ) async {
    await openForm(
      tester,
      const ProductFormScreen(),
      FormProducts(),
      width: 360,
    );
    expect(find.byType(Dialog), findsNothing);
    await tester.ensureVisible(find.text('Lưu nháp'));
    await tester.pumpAndSettle();
    expect(find.text('Lưu nháp'), findsOneWidget);
    expect(find.text('Đăng sản phẩm'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
