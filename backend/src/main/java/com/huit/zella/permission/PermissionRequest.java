package com.huit.zella.permission;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

public record PermissionRequest(
        @NotBlank(message = "Mã quyền không được để trống")
        @Size(max = 80, message = "Mã quyền không được vượt quá 80 ký tự")
        @Pattern(regexp = "[A-Za-z][A-Za-z0-9]*(?:_[A-Za-z0-9]+)*", message = "Mã quyền chỉ gồm chữ cái, chữ số và dấu gạch dưới")
        String code,

        @NotBlank(message = "Mô tả quyền không được để trống")
        @Size(max = 150, message = "Mô tả quyền không được vượt quá 150 ký tự")
        String description
) {
}
