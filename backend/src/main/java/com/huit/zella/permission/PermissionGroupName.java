package com.huit.zella.permission;

import lombok.AccessLevel;
import lombok.NoArgsConstructor;

import java.util.Set;

@NoArgsConstructor(access = AccessLevel.PRIVATE)
public final class PermissionGroupName {
    private static final Set<String> RESERVED = Set.of("ROLE", "PERMISSION", "USER", "STAFF", "STOREFRONT");

    public static String from(String code) {
        int separator = code.indexOf('_');
        return separator > 0 && separator <= 50 ? code.substring(0, separator) : "OTHER";
    }

    public static boolean isGrantable(String groupName) {
        return !RESERVED.contains(groupName);
    }
}
