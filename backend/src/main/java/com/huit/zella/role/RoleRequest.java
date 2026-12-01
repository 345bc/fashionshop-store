package com.huit.zella.role;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

import java.util.Set;

public record RoleRequest(
        @NotBlank(message = "Mã vai trò không được để trống")
        @Size(max = 50, message = "Mã vai trò không được vượt quá {max} ký tự")
        @Pattern(regexp = "[A-Za-z][A-Za-z0-9_]{0,49}", message = "Mã vai trò chỉ gồm chữ, số và dấu gạch dưới")
        String roleCode,

        @NotBlank(message = "Tên vai trò không được để trống")
        @Size(max = 100, message = "Tên vai trò không được vượt quá {max} ký tự")
        String roleName,

        @Size(max = 255, message = "Mô tả không được vượt quá {max} ký tự")
        String description,

        Set<@NotBlank(message = "Mã quyền không được để trống") @Size(max = 80, message = "Mã quyền không được vượt quá {max} ký tự") String> permissions
) {}
