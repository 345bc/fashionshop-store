package com.huit.zella.user;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.Size;

import java.util.Set;

public record UserRequest(
        @NotBlank(message = "Username is required")
        @Size(max = 50, message = "Username must not exceed 50 characters")
        String username,

        @NotBlank(message = "Password is required")
        @Size(min = 6, max = 50, message = "Mật khẩu phải từ 6 đến 50 ký tự")
        String password,

        @Email(message = "Email không đúng định dạng")
        @NotBlank(message = "Email is required")
        @Size(max = 50, message = "Email must not exceed 100 characters")
        String email,

        @NotEmpty(message = "Roles are required")
        Set<@NotBlank(message = "Mã vai trò không được để trống") @Size(max = 50, message = "Mã vai trò không được vượt quá {max} ký tự") String> roles
) {
}
