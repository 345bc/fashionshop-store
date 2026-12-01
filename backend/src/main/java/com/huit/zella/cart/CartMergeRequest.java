package com.huit.zella.cart;

import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import java.util.List;

public record CartMergeRequest(
        @NotBlank(message = "Mã hợp nhất giỏ hàng không được để trống")
        @Pattern(regexp = "[a-fA-F0-9]{8}-[a-fA-F0-9]{4}-4[a-fA-F0-9]{3}-[89aAbB][a-fA-F0-9]{3}-[a-fA-F0-9]{12}", message = "Mã hợp nhất giỏ hàng phải có định dạng UUID hợp lệ")
        String mergeKey,

        @NotNull(message = "Danh sách mặt hàng là bắt buộc")
        @Size(max = 200, message = "Danh sách mặt hàng không được vượt quá {max} phần tử")
        List<@NotNull(message = "Mặt hàng là bắt buộc") @Valid CartItemRequest> items
) {}
