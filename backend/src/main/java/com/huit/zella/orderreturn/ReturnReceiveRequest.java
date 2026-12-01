package com.huit.zella.orderreturn;

import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import java.util.List;

public record ReturnReceiveRequest(
        @NotEmpty(message = "Danh sách mặt hàng không được để trống")
        @Size(max = 200, message = "Danh sách mặt hàng không được vượt quá {max} phần tử")
        List<@NotNull(message = "Mặt hàng là bắt buộc") @Valid Item> items
) {
    public record Item(
            @NotNull(message = "Mã mặt hàng trả là bắt buộc")
            @Positive(message = "Mã mặt hàng trả phải lớn hơn 0")
            Long returnItemId,

            @NotBlank(message = "Tình trạng không được để trống")
            @Pattern(regexp = "INTACT|DAMAGED", message = "Tình trạng không đúng định dạng")
            String condition
    ) {}
}

