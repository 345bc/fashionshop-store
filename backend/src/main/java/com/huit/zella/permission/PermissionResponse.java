package com.huit.zella.permission;

public record PermissionResponse(
        String code,
        String description,
        boolean grantable,
        boolean systemManaged
) {
    public static PermissionResponse from(Permission permission) {
        return new PermissionResponse(permission.getCode(), permission.getDescription(),
                PermissionGroupName.isGrantable(permission.getGroupName()), permission.isSystemManaged());
    }
}
