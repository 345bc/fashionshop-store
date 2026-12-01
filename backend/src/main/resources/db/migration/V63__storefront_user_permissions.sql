INSERT INTO permissions (code, group_name) VALUES
    ('STOREFRONT_LOGIN', 'STOREFRONT'),
    ('STOREFRONT_PROFILE', 'STOREFRONT'),
    ('STOREFRONT_CART', 'STOREFRONT'),
    ('STOREFRONT_ORDERS', 'STOREFRONT'),
    ('STOREFRONT_LOYALTY', 'STOREFRONT'),
    ('STOREFRONT_CHECKOUT', 'STOREFRONT'),
    ('STOREFRONT_CHAT', 'STOREFRONT');

INSERT INTO role_permissions (role_id, permission_code)
SELECT r.id, p.code
FROM roles r CROSS JOIN permissions p
WHERE r.role_code = 'USER' AND p.group_name = 'STOREFRONT';
