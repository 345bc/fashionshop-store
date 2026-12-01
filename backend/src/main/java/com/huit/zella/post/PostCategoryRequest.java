package com.huit.zella.post;

import jakarta.validation.constraints.*;

public record PostCategoryRequest(
        @NotBlank(message = "Tên không được để trống")
        @Size(max = 100, message = "Tên không được vượt quá {max} ký tự")
        String name,

        boolean active,

        @Size(max = 500, message = "Ảnh thu nhỏ không được vượt quá {max} ký tự")
        @Pattern(regexp = "https?://[^\\s]+", message = "Ảnh phải là URL http hoặc https")
        String thumbnail
) {
    public PostCategoryRequest(String name, boolean active) { this(name, active, null); }
}
