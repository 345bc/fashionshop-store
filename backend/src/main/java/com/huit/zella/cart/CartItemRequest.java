package com.huit.zella.cart;

import jakarta.validation.constraints.*;

public record CartItemRequest(
        @NotNull(message = "Mã biến thể là bắt buộc")
        @Positive(message = "Mã biến thể phải lớn hơn 0")
        Long variantId,

        @NotNull(message = "Số lượng là bắt buộc")
        @Min(value = 1, message = "Số lượng phải lớn hơn hoặc bằng {value}")
        @Max(value = 999, message = "Số lượng phải nhỏ hơn hoặc bằng {value}")
        Integer quantity
) {}
