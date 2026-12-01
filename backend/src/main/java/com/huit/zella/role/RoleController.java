package com.huit.zella.role;

import com.huit.zella.common.api.ApiResponse;
import jakarta.validation.Valid;
import lombok.AccessLevel;
import lombok.experimental.FieldDefaults;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RestController
@RequestMapping("/api/v1")
@RequiredArgsConstructor
public class RoleController {
    RoleService service;

    @GetMapping("/role")
    @PreAuthorize("hasAuthority('ROLE_VIEW')")
    public ApiResponse<List<RoleService.RoleResponse>> list() {
        return ApiResponse.success(service.list());
    }

    @GetMapping("/role/options")
    @PreAuthorize("hasAuthority('ROLE_OPTIONS_VIEW')")
    public ApiResponse<List<RoleService.RoleOptionResponse>> options() {
        return ApiResponse.success(service.options());
    }

    @PostMapping("/role")
    @PreAuthorize("hasAuthority('ROLE_CREATE')")
    public ApiResponse<RoleService.RoleResponse> create(@Valid @RequestBody RoleRequest request) {
        return ApiResponse.success(service.create(request), "Đã thêm vai trò");
    }

    @PutMapping("/role/{id}")
    @PreAuthorize("hasAuthority('ROLE_EDIT')")
    public ApiResponse<RoleService.RoleResponse> update(@PathVariable Long id,
            @Valid @RequestBody RoleRequest request) {
        return ApiResponse.success(service.update(id, request), "Đã cập nhật vai trò");
    }

    @DeleteMapping("/role/{id}")
    @PreAuthorize("hasAuthority('ROLE_DELETE')")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void delete(@PathVariable Long id) {
        service.delete(id);
    }
}
