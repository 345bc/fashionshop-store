package com.huit.zella.order;

import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import java.util.List;
import com.huit.zella.order.OrderRequest.Item;

public record CheckoutOrderRequest(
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

        @NotBlank(message = "Phương thức giao hàng không được để trống")
        @Pattern(regexp = "STANDARD|EXPRESS", message = "Phương thức giao hàng phải là STANDARD hoặc EXPRESS")
        String shippingMethod,

        @NotEmpty(message = "Danh sách mặt hàng không được để trống")
        @Size(max = 200, message = "Danh sách mặt hàng không được vượt quá {max} phần tử")
        List<@NotNull(message = "Mặt hàng là bắt buộc") @Valid Item> items,

        @Pattern(regexp = "[a-fA-F0-9]{8}-[a-fA-F0-9]{4}-4[a-fA-F0-9]{3}-[89aAbB][a-fA-F0-9]{3}-[a-fA-F0-9]{12}", message = "Mã phiên thanh toán phải có định dạng UUID hợp lệ")
        String checkoutKey,

        @Size(max=50, message = "Mã voucher không được vượt quá {max} ký tự")
        String voucherCode,

        @Email(message = "Email người nhận không đúng định dạng")
        @Size(max = 254, message = "Email người nhận không được vượt quá {max} ký tự")
        String recipientEmail
) {
    public CheckoutOrderRequest(String recipientName, String recipientPhone, String address, String note,
            String shippingMethod, List<Item> items, String checkoutKey, String voucherCode) {
        this(recipientName, recipientPhone, address, note, shippingMethod, items, checkoutKey, voucherCode, null);
    }

    public CheckoutOrderRequest(String recipientName, String recipientPhone, String address, String note,
            String shippingMethod, List<Item> items) {
        this(recipientName, recipientPhone, address, note, shippingMethod, items, null, null);
    }

    public CheckoutOrderRequest(String recipientName,String recipientPhone,String address,String note,String shippingMethod,List<Item> items,String checkoutKey) {
        this(recipientName,recipientPhone,address,note,shippingMethod,items,checkoutKey,null);
    }
}
