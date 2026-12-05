import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zella_admin_flutter/core/network/api_client.dart';
import 'package:zella_admin_flutter/core/security/role_access.dart';
import 'package:zella_admin_flutter/features/users/presentation/screens/role_form_screen.dart';

void main() {
  test(
    'Viewing roles and editing permissions require their own authorities',
    () {
      expect(
        RoleAccess.canOpen('AUDITOR', '/roles/view', ['ROLE_VIEW']),
        isTrue,
      );
      expect(
        RoleAccess.canOpen('AUDITOR', '/roles/edit', [
          'ROLE_VIEW',
          'ROLE_EDIT',
        ]),
        isFalse,
      );
      expect(
        RoleAccess.canOpen('AUDITOR', '/roles/edit', [
          'ROLE_VIEW',
          'ROLE_EDIT',
          'PERMISSION_VIEW',
        ]),
        isTrue,
      );
    },
  );

  testWidgets(
    'Group selection updates the summary and guards unsaved changes',
    (tester) async {
      dotenv.loadFromString(
        envString: 'API_BASE_URL=http://localhost:8080/api/v1',
      );
      SharedPreferences.setMockInitialValues({});
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1200, 1000);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final dio = ApiClient().dio;
      final fixture = InterceptorsWrapper(
        onRequest: (options, handler) {
          expect(options.path, '/permission');
          handler.resolve(
            Response(
              requestOptions: options,
              data: {
                'data': [
                  {
                    'groupName': 'Đơn hàng',
                    'permissions': [
                      {'code': 'ORDER_VIEW', 'grantable': true},
                      {'code': 'ORDER_EDIT', 'grantable': true},
                      {'code': 'ORDER_LOCKED', 'grantable': false},
                    ],
                  },
                ],
              },
            ),
          );
        },
      );
      dio.interceptors.add(fixture);
      addTearDown(() => dio.interceptors.remove(fixture));

      var closed = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: RoleFormScreen(onClose: () => closed = true)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chọn cả nhóm'));
      await tester.pump();
      expect(find.text('2 quyền được chọn'), findsOneWidget);
      final restricted = tester.widget<CheckboxListTile>(
        find.widgetWithText(CheckboxListTile, 'ORDER_LOCKED'),
      );
      expect(restricted.value, isFalse);
      expect(restricted.onChanged, isNull);

      await tester.tap(find.text('Quay lại'));
      await tester.pumpAndSettle();
      expect(find.text('Bỏ thay đổi chưa lưu?'), findsOneWidget);
      await tester.tap(find.text('Bỏ thay đổi'));
      await tester.pumpAndSettle();
      expect(closed, isTrue);
    },
  );
}
