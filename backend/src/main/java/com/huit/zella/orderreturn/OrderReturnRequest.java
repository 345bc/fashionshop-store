package com.huit.zella.orderreturn;

import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import java.util.List;

public record OrderReturnRequest(
        @NotNull(message = "Mã đơn hàng là bắt buộc")
        @Positive(message = "Mã đơn hàng phải lớn hơn 0")
        Long orderId,

        @NotBlank(message = "Lý do không được để trống")
        @Size(max = 500, message = "Lý do không được vượt quá {max} ký tự")
        String reason,

        @NotEmpty(message = "Danh sách mặt hàng không được để trống")
        @Size(max = 200, message = "Danh sách mặt hàng không được vượt quá {max} phần tử")
        List<@NotNull(message = "Mặt hàng là bắt buộc") @Valid Item> items
) {
    public record Item(
            @NotNull(message = "Mã mặt hàng trong đơn là bắt buộc")
            @Positive(message = "Mã mặt hàng trong đơn phải lớn hơn 0")
            Long orderItemId,

            @NotNull(message = "Số lượng là bắt buộc")
            @Positive(message = "Số lượng phải lớn hơn 0")
            Integer quantity
    ) {}
}

