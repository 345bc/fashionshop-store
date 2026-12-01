package com.huit.zella.auth;

import com.fasterxml.jackson.annotation.JsonIgnore;
import com.fasterxml.jackson.annotation.JsonProperty;
import org.springframework.security.core.authority.SimpleGrantedAuthority;

import java.io.Serializable;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.stream.Stream;


//Serializable → đánh dấu object có thể serialize
// (chuyển thành dữ liệu) để lưu trữ hoặc truyền đi.
public record CurrentUser(
        Long id,
        String email,
        String username,
        List<String> roles,
        String activeRole,

        @JsonIgnore
        Map<String, Set<String>> permissionsByRole
) implements Serializable {
    public CurrentUser(Long id, String email, String username, List<String> roles, String activeRole) {
        this(id, email, username, roles, activeRole, Map.of());
    }

    public CurrentUser(Long id, String email, String username, List<String> roles) {
        this(id, email, username, roles, roles.isEmpty() ? null : roles.getFirst());
    }

    public CurrentUser withActiveRole(String role) {
        if (role == null || !roles.contains(role)) {
            throw new com.huit.zella.common.exception.BusinessException(
                    org.springframework.http.HttpStatus.FORBIDDEN, "ROLE_NOT_ASSIGNED", "Vai trò không còn được cấp cho tài khoản");
        }
        return new CurrentUser(id, email, username, roles, role, permissionsByRole);
    }

    @JsonProperty("roleSelectionRequired")
    public boolean roleSelectionRequired() {
        return activeRole == null;
    }

    public CurrentUser pendingRoleSelection() {
        return new CurrentUser(id, email, username, roles, null, permissionsByRole);
    }

    @JsonProperty("permissions")
    public Set<String> permissions() {
        return activeRole == null ? Set.of() : permissionsByRole.getOrDefault(activeRole, Set.of());
    }

    public List<SimpleGrantedAuthority> authorities() {
        if (activeRole == null) return List.of();
        return Stream.concat(Stream.of("ROLE_" + activeRole), permissions().stream())
                .map(SimpleGrantedAuthority::new)
                .toList();
    }

    public CurrentUser forStorefront() {
        if (permissionsByRole.getOrDefault("USER", Set.of()).contains("STOREFRONT_LOGIN") && roles.contains("USER")) {
            return withActiveRole("USER");
        }
        throw new com.huit.zella.common.exception.BusinessException(
                org.springframework.http.HttpStatus.FORBIDDEN, "STOREFRONT_ACCESS_DENIED",
                "Tài khoản chưa có quyền đăng nhập cửa hàng");
    }

    public boolean hasRole(String role) {
        return role.equals(activeRole);
    }
}
