package com.huit.zella.permission;

import com.huit.zella.common.exception.BusinessException;
import jakarta.persistence.EntityManager;
import lombok.AccessLevel;
import lombok.RequiredArgsConstructor;
import lombok.experimental.FieldDefaults;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.data.domain.Sort;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Set;
import java.util.stream.Collectors;

@Service
@RequiredArgsConstructor
@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
public class PermissionService {
    PermissionRepository permissions;
    EntityManager entityManager;

    @Transactional(readOnly = true)
    public List<PermissionGroupResponse> getGrouped() {
        var groups = permissions.findAll(Sort.by("groupName", "code")).stream()
                .collect(Collectors.groupingBy(Permission::getGroupName, LinkedHashMap::new,
                        Collectors.mapping(PermissionResponse::from, Collectors.toList())));
        return groups.entrySet().stream()
                .map(entry -> new PermissionGroupResponse(entry.getKey(), entry.getValue()))
                .toList();
    }

    @Transactional(readOnly = true)
    public Set<String> grantableCodes() {
        return permissions.findAll().stream()
                .filter(permission -> PermissionGroupName.isGrantable(permission.getGroupName()))
                .map(Permission::getCode)
                .collect(Collectors.toSet());
    }

    @Transactional
    public PermissionResponse create(PermissionRequest request) {
        String code = request.code().trim().toUpperCase(Locale.ROOT);
        if (permissions.existsById(code)) throw duplicate();
        Permission permission = new Permission(code, request.description().trim(), PermissionGroupName.from(code));
        entityManager.persist(permission);
        try {
            permissions.flush();
        } catch (DataIntegrityViolationException exception) {
            throw duplicate();
        }
        return PermissionResponse.from(permission);
    }

    @Transactional
    public void delete(String code) {
        Permission permission = permissions.findById(code.trim().toUpperCase(Locale.ROOT))
                .orElseThrow(() -> new BusinessException(HttpStatus.NOT_FOUND, "PERMISSION_NOT_FOUND", "Không tìm thấy quyền"));
        if (permission.isSystemManaged()) {
            throw new BusinessException(HttpStatus.CONFLICT, "PROTECTED_PERMISSION", "Không thể xóa quyền hệ thống");
        }
        permissions.delete(permission);
        try {
            permissions.flush();
        } catch (DataIntegrityViolationException exception) {
            throw new BusinessException(HttpStatus.CONFLICT, "PERMISSION_IN_USE", "Quyền đang được cấp cho vai trò");
        }
    }

    private BusinessException duplicate() {
        return new BusinessException(HttpStatus.CONFLICT, "PERMISSION_ALREADY_EXISTS", "Mã quyền đã tồn tại");
    }
}
