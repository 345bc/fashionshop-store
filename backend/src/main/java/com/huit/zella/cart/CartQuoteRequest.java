package com.huit.zella.cart;

import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import java.util.List;

public record CartQuoteRequest(
        @NotNull(message = "Danh sách mặt hàng là bắt buộc")
        @Size(max = 200, message = "Danh sách mặt hàng không được vượt quá {max} phần tử")
        List<@NotNull(message = "Mặt hàng là bắt buộc") @Valid CartItemRequest> items
) {}
