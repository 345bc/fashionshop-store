class RoleAccess {
  static const labels = {
    'ADMIN': 'Quản trị viên',
    'SALES': 'Bán hàng',
    'WAREHOUSE': 'Kho',
    'CUSTOMER_SUPPORT': 'Chăm sóc khách hàng',
    'MARKETING': 'Marketing',
    'USER': 'Khách hàng',
  };

  static bool isBackOfficeRole(String? role) => role != null && role != 'USER';

  static const routePermissions = <String, List<String>>{
    '/': ['DASHBOARD_VIEW'],
    '/reports': ['DASHBOARD_VIEW'],
    '/customers': ['CUSTOMER_VIEW'],
    '/users': ['USER_VIEW'],
    '/roles': ['ROLE_VIEW'],
    '/roles/new': ['ROLE_CREATE'],
    '/roles/edit': ['ROLE_EDIT'],
    '/roles/view': ['ROLE_VIEW'],
    '/staff': ['STAFF_VIEW'],
    '/orders': ['ORDER_VIEW'],
    '/orders/detail': ['ORDER_DETAIL'],
    '/feedback': ['REVIEW_VIEW'],
    '/inventory': ['INVENTORY_VIEW'],
    '/inventory/detail': ['INVENTORY_MOVEMENTS'],
    '/purchases': ['GOODS_RECEIPT_VIEW'],
    '/purchases/detail': ['GOODS_RECEIPT_DETAIL'],
    '/purchases/form': ['GOODS_RECEIPT_CREATE', 'GOODS_RECEIPT_EDIT'],
    '/suppliers': ['SUPPLIER_VIEW'],
    '/suppliers/form': ['SUPPLIER_CREATE', 'SUPPLIER_EDIT'],
    '/products': ['PRODUCT_VIEW'],
    '/products/new': ['PRODUCT_CREATE'],
    '/products/edit': ['PRODUCT_EDIT'],
    '/product-variants': ['PRODUCT_VARIANT_VIEW'],
    '/products/variants/new': ['PRODUCT_VARIANT_CREATE'],
    '/products/variants/edit': ['PRODUCT_VARIANT_EDIT'],
    '/categories': ['CATEGORY_CREATE', 'CATEGORY_EDIT', 'CATEGORY_DELETE'],
    '/categories/form': ['CATEGORY_CREATE', 'CATEGORY_EDIT'],
    '/colors': ['COLOR_CREATE', 'COLOR_EDIT'],
    '/sizes': ['SIZE_CREATE', 'SIZE_EDIT'],
    '/sizeguides': ['SIZE_GUIDE_VIEW', 'SIZE_GUIDE_CREATE', 'SIZE_GUIDE_EDIT'],
    '/posts': ['POST_VIEW'],
    '/post-categories': ['POST_CATEGORY_VIEW'],
    '/posts/form': ['POST_CREATE', 'POST_EDIT'],
    '/post-categories/form': ['POST_CATEGORY_CREATE', 'POST_CATEGORY_EDIT'],
    '/promotions': ['CAMPAIGN_VIEW'],
    '/vouchers': ['CAMPAIGN_VIEW'],
    '/promotion-programs': ['CAMPAIGN_VIEW'],
    '/vouchers/form': ['CAMPAIGN_CREATE', 'CAMPAIGN_EDIT'],
    '/promotion-programs/form': ['CAMPAIGN_CREATE', 'CAMPAIGN_EDIT'],
  };

  static bool canOpen(String? role, String route, [List<String>? permissions]) {
    if (route == '/bought-together') return false;
    if (permissions != null) {
      if ((route == '/roles/new' || route == '/roles/edit') &&
          (!permissions.contains('ROLE_VIEW') ||
              !permissions.contains('PERMISSION_VIEW'))) {
        return false;
      }
      return isBackOfficeRole(role) &&
          (routePermissions[route]?.any(permissions.contains) ?? false);
    }
    if (route == '/orders/detail') route = '/orders';
    return switch (role) {
      'ADMIN' => routePermissions.containsKey(route),
      'SALES' => ['/orders', '/customers', '/products'].contains(route),
      'WAREHOUSE' => [
        '/orders',
        '/inventory',
        '/inventory/detail',
        '/purchases',
        '/purchases/detail',
        '/purchases/form',
        '/suppliers',
        '/suppliers/form',
        '/products',
        '/product-variants',
        '/products/variants/new',
        '/products/variants/edit',
      ].contains(route),
      'CUSTOMER_SUPPORT' => [
        '/orders',
        '/customers',
        '/feedback',
      ].contains(route),
      'MARKETING' => [
        '/posts',
        '/post-categories',
        '/posts/form',
        '/post-categories/form',
        '/promotions',
        '/vouchers',
        '/promotion-programs',
        '/vouchers/form',
        '/promotion-programs/form',
        '/products',
      ].contains(route),
      _ => false,
    };
  }

  static String home(String? role, [List<String>? permissions]) {
    final preferred = switch (role) {
      'ADMIN' => '/',
      'SALES' || 'CUSTOMER_SUPPORT' => '/orders',
      'WAREHOUSE' => '/inventory',
      'MARKETING' => '/promotions',
      _ => '/',
    };
    if (permissions == null || canOpen(role, preferred, permissions)) {
      return preferred;
    }
    return routePermissions.keys.firstWhere(
      (route) => canOpen(role, route, permissions),
      orElse: () => '/unauthorized',
    );
  }
}
