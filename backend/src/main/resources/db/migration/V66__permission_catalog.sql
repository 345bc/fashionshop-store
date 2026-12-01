ALTER TABLE permissions ADD
    description NVARCHAR(150) NULL,
    system_managed BIT NOT NULL CONSTRAINT df_permissions_system_managed DEFAULT 1;
GO

INSERT INTO permissions (code, group_name, description)
VALUES
    ('PERMISSION_CREATE', 'PERMISSION', N'Thêm quyền vào danh mục'),
    ('PERMISSION_DELETE', 'PERMISSION', N'Xóa quyền khỏi danh mục');

INSERT INTO role_permissions (role_id, permission_code)
SELECT r.id, p.code
FROM roles r CROSS JOIN permissions p
WHERE r.role_code = 'ADMIN' AND p.code IN ('PERMISSION_CREATE', 'PERMISSION_DELETE');
