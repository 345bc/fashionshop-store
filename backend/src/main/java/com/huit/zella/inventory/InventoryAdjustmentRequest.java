package com.huit.zella.inventory;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import java.util.List;
public record InventoryAdjustmentRequest(
        @NotBlank(message = "Lý do không được để trống")
        @Size(max = 500, message = "Lý do không được vượt quá {max} ký tự")
        String reason,

        @NotEmpty(message = "Danh sách mặt hàng không được để trống")
        @Size(max = 200, message = "Danh sách mặt hàng không được vượt quá {max} phần tử")
        List<@Valid Item> items
) {
    public record Item(
            @NotNull(message = "Mã biến thể là bắt buộc")
            Long variantId,

            @NotNull(message = "Số lượng dự kiến là bắt buộc")
            @Min(value = 0, message = "Số lượng dự kiến phải lớn hơn hoặc bằng {value}")
            Integer expectedQuantity,

            @NotNull(message = "Số lượng kiểm kê là bắt buộc")
            @Min(value = 0, message = "Số lượng kiểm kê phải lớn hơn hoặc bằng {value}")
            Integer countedQuantity
    ) {}
}
