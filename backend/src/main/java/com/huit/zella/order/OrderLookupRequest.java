package com.huit.zella.order;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

public record OrderLookupRequest(
        @NotBlank(message = "Mã không được để trống")
        @Size(max = 32, message = "Mã không được vượt quá {max} ký tự")
        String code,

        @NotBlank(message = "Số điện thoại không được để trống")
        @Pattern(regexp = "0[0-9]{9}", message = "Số điện thoại phải có 10 chữ số và bắt đầu bằng 0")
        String phone
) {}
