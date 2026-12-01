package com.huit.zella.permission;

import java.util.List;

public record PermissionGroupResponse(
        String groupName,
        List<PermissionResponse> permissions
) {
}
