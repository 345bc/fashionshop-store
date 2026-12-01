package com.huit.zella.order;

import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import java.math.BigDecimal;
import java.util.List;

public record OrderRequest(
        Long customerUserId,

        @NotBlank(message = "Tên người nhận không được để trống")
        @Size(max = 150, message = "Tên người nhận không được vượt quá {max} ký tự")
        String recipientName,

        @NotBlank(message = "Số điện thoại người nhận không được để trống")
        @Pattern(regexp = "0[0-9]{9}", message = "Số điện thoại phải có 10 chữ số và bắt đầu bằng 0")
        String recipientPhone,

        @NotBlank(message = "Địa chỉ không được để trống")
        @Size(max = 350, message = "Địa chỉ không được vượt quá {max} ký tự")
        String address,

        @Size(max = 500, message = "Ghi chú không được vượt quá {max} ký tự")
        String note,

        @NotNull(message = "Phí vận chuyển là bắt buộc")
        @DecimalMin(value = "0", message = "Phí vận chuyển phải lớn hơn hoặc bằng {value}")
        @Digits(integer = 16, fraction = 2, message = "Phí vận chuyển chỉ được có tối đa {integer} chữ số phần nguyên và {fraction} chữ số thập phân")
        BigDecimal shippingFee,

        @NotBlank(message = "Phương thức thanh toán không được để trống")
        @Pattern(regexp = "ONLINE", message = "Phương thức thanh toán không đúng định dạng")
        String paymentMethod,

        @NotEmpty(message = "Danh sách mặt hàng không được để trống")
        @Size(max = 200, message = "Danh sách mặt hàng không được vượt quá {max} phần tử")
        List<@Valid Item> items
) {
    public record Item(
            @NotNull(message = "Mã biến thể là bắt buộc")
            Long variantId,

            @NotNull(message = "Số lượng là bắt buộc")
            @Positive(message = "Số lượng phải lớn hơn 0")
            Integer quantity
    ) {}
}
