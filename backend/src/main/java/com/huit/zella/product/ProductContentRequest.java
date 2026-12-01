package com.huit.zella.product;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record ProductContentRequest(
        @NotBlank(message = "Tên không được để trống")
        @Size(max = 200, message = "Tên không được vượt quá {max} ký tự")
        String name,

        @Size(max = 5000, message = "Mô tả không được vượt quá {max} ký tự")
        String description,

        @Size(max = 50, message = "Phong cách không được vượt quá {max} ký tự")
        String style,

        @Size(max = 100, message = "Dịp sử dụng không được vượt quá {max} ký tự")
        String occasion
) {}
