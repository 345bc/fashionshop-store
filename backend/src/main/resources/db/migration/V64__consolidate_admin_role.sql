DECLARE @adminId BIGINT = (SELECT id FROM roles WHERE role_code = 'ADMIN');
DECLARE @superadminId BIGINT = (SELECT id FROM roles WHERE role_code = 'SUPERADMIN');

IF @adminId IS NULL
    THROW 51000, 'ADMIN role must exist before consolidating administrator roles.', 1;

INSERT INTO role_permissions (role_id, permission_code)
SELECT @adminId, p.code
FROM permissions p
WHERE p.group_name <> 'STOREFRONT'
  AND NOT EXISTS (
      SELECT 1 FROM role_permissions rp WHERE rp.role_id = @adminId AND rp.permission_code = p.code
  );

IF @superadminId IS NOT NULL
BEGIN
    UPDATE rs SET revoked_at = SYSUTCDATETIME()
    FROM refresh_sessions rs
    JOIN user_roles ur ON ur.user_id = rs.user_id
    WHERE ur.role_id = @superadminId AND rs.revoked_at IS NULL;

    UPDATE u SET auth_version = auth_version + 1
    FROM users u
    JOIN user_roles ur ON ur.user_id = u.id
    WHERE ur.role_id = @superadminId;

    INSERT INTO user_roles (user_id, role_id)
    SELECT old_role.user_id, @adminId
    FROM user_roles old_role
    WHERE old_role.role_id = @superadminId
      AND NOT EXISTS (
          SELECT 1 FROM user_roles existing
          WHERE existing.user_id = old_role.user_id AND existing.role_id = @adminId
      );

    DELETE FROM user_roles WHERE role_id = @superadminId;
    DELETE FROM roles WHERE id = @superadminId;
END;
