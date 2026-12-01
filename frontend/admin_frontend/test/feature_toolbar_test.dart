import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:zella_admin_flutter/widgets/common/feature_toolbar.dart';

void main() {
  testWidgets('Search border fills the same height as the filter', (
    tester,
  ) async {
    for (final width in [700.0, 300.0]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                child: FeatureToolbar(
                  searchHint: 'Tìm theo tên, mã, email...',
                  onSearchChanged: (_) {},
                  filterWidget: const SizedBox(
                    key: ValueKey('filter'),
                    height: 38,
                    width: 110,
                    child: Center(child: Text('Trạng thái')),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.getSize(find.byType(InputDecorator)).height, 38);
      expect(tester.getSize(find.byKey(const ValueKey('filter'))).height, 38);
      if (width == 700) {
        expect(
          tester.getTopLeft(find.byType(InputDecorator)).dy,
          tester.getTopLeft(find.byKey(const ValueKey('filter'))).dy,
        );
      }
      expect(tester.takeException(), isNull);
    }
  });
  testWidgets('Enter submits immediately and clear cancels a pending search', (
    tester,
  ) async {
    final queries = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FeatureToolbar(
            searchHint: 'Tìm kiếm',
            onSearchChanged: queries.add,
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'áo');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    expect(queries, ['áo']);
    await tester.pump(const Duration(milliseconds: 600));
    expect(queries, ['áo']);

    await tester.enterText(find.byType(TextField), 'quần');
    await tester.pump();
    await tester.tap(find.byTooltip('Xóa từ khóa'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(queries, ['áo', '']);
  });
}
