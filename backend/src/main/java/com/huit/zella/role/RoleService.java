package com.huit.zella.role;

import com.huit.zella.auth.Role;
import com.huit.zella.auth.RoleRepository;
import com.huit.zella.common.exception.BusinessException;
import com.huit.zella.enums.RoleEnum;
import com.huit.zella.permission.PermissionService;
import lombok.AccessLevel;
import lombok.experimental.FieldDefaults;
import lombok.RequiredArgsConstructor;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.data.domain.Sort;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Locale;
import java.util.Set;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@Service
@RequiredArgsConstructor
public class RoleService {
    private static final Set<String> PROTECTED_ROLES = Set.of("ADMIN", "USER");

    RoleRepository roles;
    PermissionService permissions;

    @Transactional(readOnly = true)
    public List<RoleResponse> list() {
        return roles.findAll(Sort.by("roleCode")).stream().map(RoleService::response).toList();
    }

    @Transactional(readOnly = true)
    public List<RoleOptionResponse> options() {
        return roles.findAll(Sort.by("roleCode")).stream().map(role -> new RoleOptionResponse(role.getRoleCode(), role.getRoleName())).toList();
    }

    @Transactional
    public RoleResponse create(RoleRequest request) {
        String code = request.roleCode().trim().toUpperCase(Locale.ROOT);
        if (code.startsWith("ROLE_") || Set.of("EMPLOYEE", "CUSTOMER", "SUPERADMIN").contains(code)) {
            throw new BusinessException(HttpStatus.BAD_REQUEST, "INVALID_ROLE_CODE", "Mã vai trò không hợp lệ");
        }
        if (roles.findByRoleCodeIgnoreCase(code).isPresent()) throw duplicate();
        Role role = new Role();
        role.setRoleCode(code);
        apply(role, request);
        try {
            return response(roles.saveAndFlush(role));
        } catch (DataIntegrityViolationException exception) {
            throw duplicate();
        }
    }

    @Transactional
    public RoleResponse update(Long id, RoleRequest request) {
        Role role = requireEditable(id);
        if (!role.getRoleCode().equalsIgnoreCase(request.roleCode().trim())) {
            throw new BusinessException(HttpStatus.BAD_REQUEST, "ROLE_CODE_IMMUTABLE", "Không thể đổi mã vai trò");
        }
        apply(role, request);
        return response(role);
    }

    @Transactional
    public void delete(Long id) {
        Role role = requireEditable(id);
        if (isBuiltIn(role)) {
            throw protectedRole();
        }
        try {
            roles.delete(role);
            roles.flush();
        } catch (DataIntegrityViolationException exception) {
            throw new BusinessException(HttpStatus.CONFLICT, "ROLE_IN_USE", "Vai trò đang được gán cho tài khoản");
        }
    }

    private Role requireEditable(Long id) {
        Role role = roles.lockByIdForPermissions(id).orElseThrow(() -> new BusinessException(HttpStatus.NOT_FOUND, "ROLE_NOT_FOUND", "Không tìm thấy vai trò"));
        if (PROTECTED_ROLES.contains(role.getRoleCode())) throw protectedRole();
        return role;
    }

    private void apply(Role role, RoleRequest request) {
        if (request.permissions() != null) {
            var grantable = permissions.grantableCodes();
            if (!grantable.containsAll(request.permissions())) {
                throw new BusinessException(HttpStatus.BAD_REQUEST, "INVALID_PERMISSION", "Danh sách có quyền không hợp lệ hoặc không thể cấp");
            }
            role.getPermissions().removeIf(grantable::contains);
            role.getPermissions().addAll(request.permissions());
        }
        role.setRoleName(request.roleName().trim());
        role.setDescription(request.description() == null ? null : request.description().trim());
    }

    private static boolean isBuiltIn(Role role) {
        return java.util.Arrays.stream(RoleEnum.values()).anyMatch(value -> value.name().equals(role.getRoleCode()));
    }

    private static RoleResponse response(Role role) {
        return new RoleResponse(role.getId(), role.getRoleCode(), role.getRoleName(), role.getDescription(), role.getPermissions().stream().sorted().toList(), !PROTECTED_ROLES.contains(role.getRoleCode()), !isBuiltIn(role));
    }

    private BusinessException protectedRole() {
        return new BusinessException(HttpStatus.CONFLICT, "PROTECTED_ROLE", "Vai trò hệ thống được bảo vệ");
    }

    private BusinessException duplicate() {
        return new BusinessException(HttpStatus.CONFLICT, "ROLE_CODE_EXISTS", "Mã vai trò đã tồn tại");
    }

    public record RoleResponse(
            Long id,
            String roleCode,
            String roleName,
            String description,
            List<String> permissions,
            boolean editable,
            boolean deletable
    ) {
    }

    public record RoleOptionResponse(
            String roleCode,
            String roleName
    ) {
    }
}
