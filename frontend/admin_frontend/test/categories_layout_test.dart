import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:zella_admin_flutter/features/categories/data/models/category_response_model.dart';
import 'package:zella_admin_flutter/features/categories/presentation/providers/categories_provider.dart';
import 'package:zella_admin_flutter/features/categories/presentation/screens/categories_screen.dart';

void main() {
  testWidgets('Categories retain metadata and actions at narrow widths', (
    tester,
  ) async {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://localhost:8080');
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1000, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        home: ChangeNotifierProvider<CategoriesProvider>(
          create: (_) => _Categories(),
          child: const CategoriesScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final heading = find.text('Danh mục').first;
    final addButton = find.text('Thêm danh mục');
    final category = find.text('Áo khoác dài');
    final parent = find.text('Thời trang nữ');
    final status = find.text('Hoạt động');

    expect(tester.getRect(addButton).right, greaterThan(900));
    expect(tester.getCenter(parent).dy, tester.getCenter(category).dy);

    expect(
      tester.getTopLeft(find.text('Hiển thị 1-15 trong số 90 mục')).dx,
      lessThan(70),
    );
    expect(
      tester.getTopRight(find.byIcon(Symbols.chevron_right)).dx,
      greaterThan(920),
    );

    tester.view.physicalSize = const Size(320, 800);
    await tester.pumpAndSettle();

    expect(
      tester.getTopLeft(addButton).dy,
      greaterThan(tester.getBottomLeft(heading).dy),
    );
    expect(
      tester.getTopLeft(parent).dy,
      greaterThan(tester.getTopLeft(category).dy),
    );
    expect(status, findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _Categories extends CategoriesProvider {
  @override
  int get totalElements => 90;

  @override
  List<CategoryResponseModel> get pageItems => const [
    CategoryResponseModel(
      id: 1,
      name: 'Áo khoác dài',
      slug: 'ao-khoac-dai',
      parentId: 2,
      parentName: 'Thời trang nữ',
      isActive: true,
    ),
  ];

  @override
  Future<void> loadItems({int page = 0, String? query}) async {}

  @override
  Future<List<CategoryResponseModel>> loadParentOptions() async => [];
}
