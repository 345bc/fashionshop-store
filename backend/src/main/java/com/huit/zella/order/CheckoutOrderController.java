package com.huit.zella.order;

import com.huit.zella.auth.CurrentUser;
import com.huit.zella.cart.CartItemRequest;
import com.huit.zella.cart.CartService;
import com.huit.zella.common.api.ApiResponse;
import com.huit.zella.payment.vnpay.VnPayService;
import com.huit.zella.voucher.VoucherService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import lombok.AccessLevel;
import lombok.experimental.FieldDefaults;
import lombok.RequiredArgsConstructor;
import org.springframework.http.*;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RestController
@RequestMapping("/api/v1/checkout/orders")
@RequiredArgsConstructor
public class CheckoutOrderController {
    OrderService orderService;
    VnPayService vnPayService;
    VoucherService vouchers;
    CartService cart;

    public record CheckoutVoucherRequest(
            @NotBlank(message = "Mã không được để trống")
            @Size(max=50, message = "Mã không được vượt quá {max} ký tự")
            String code,

            @NotEmpty(message = "Danh sách mặt hàng không được để trống")
            @Size(max=200, message = "Danh sách mặt hàng không được vượt quá {max} phần tử")
            List<@NotNull(message = "Mặt hàng là bắt buộc") @Valid CartItemRequest> items
    ) {}
    @PreAuthorize("isAnonymous() or hasAuthority('STOREFRONT_CHECKOUT_VOUCHER')")
    @PostMapping("/voucher")
    public ApiResponse<CheckoutPriceResponse> quoteVoucher(@Valid @RequestBody CheckoutVoucherRequest request,
            @AuthenticationPrincipal CurrentUser user) {
        return ApiResponse.success(vouchers.quote(request.items(),user==null?null:user.id(),request.code(),cart));
    }
    public record CheckoutQuoteRequest(
            @Size(max=50, message = "Mã voucher không được vượt quá {max} ký tự")
            String voucherCode,

            @NotBlank(message = "Phương thức giao hàng không được để trống")
            @Pattern(regexp="STANDARD|EXPRESS", message = "Phương thức giao hàng phải là STANDARD hoặc EXPRESS")
            String shippingMethod,

            @NotEmpty(message = "Danh sách mặt hàng không được để trống")
            @Size(max=200, message = "Danh sách mặt hàng không được vượt quá {max} phần tử")
            List<@NotNull(message = "Mặt hàng là bắt buộc") @Valid CartItemRequest> items
    ) {}
    @PreAuthorize("isAnonymous() or hasAuthority('STOREFRONT_CHECKOUT_QUOTE')")
    @PostMapping("/quote") public ApiResponse<CheckoutPriceResponse> quote(@Valid @RequestBody CheckoutQuoteRequest request,@AuthenticationPrincipal CurrentUser user) {
        return ApiResponse.success(vouchers.quote(request.items(),user==null?null:user.id(),request.voucherCode(),request.shippingMethod(),cart));
    }

    @PreAuthorize("isAnonymous() or hasAuthority('STOREFRONT_CHECKOUT_CREATE')")
    @PostMapping
    public ResponseEntity<ApiResponse<CheckoutOrderResponse>> create(
            @Valid @RequestBody CheckoutOrderRequest request,
            @AuthenticationPrincipal CurrentUser actor) {
        vnPayService.ensureConfigured();
        return ResponseEntity.status(HttpStatus.CREATED)
            .body(ApiResponse.success(orderService.createCheckout(request, actor == null ? null : actor.id())));
    }

    @PreAuthorize("isAnonymous() or hasAuthority('STOREFRONT_CHECKOUT_LOOKUP')")
    @PostMapping("/lookup")
    public ResponseEntity<ApiResponse<OrderLookupResponse>> lookup(@Valid @RequestBody OrderLookupRequest request) {
        return ResponseEntity.ok().cacheControl(CacheControl.noStore()).body(ApiResponse.success(orderService.lookup(request)));
    }

    @PreAuthorize("isAnonymous() or hasAuthority('STOREFRONT_CHECKOUT_STATUS')")
    @GetMapping("/{code}")
    public ApiResponse<CheckoutOrderResponse> status(@PathVariable String code,
            @RequestHeader("X-Checkout-Token") String token) {
        return ApiResponse.success(orderService.checkoutStatus(code, token));
    }

    @PreAuthorize("isAnonymous() or hasAuthority('STOREFRONT_CHECKOUT_CANCEL')")
    @PostMapping("/{code}/cancel")
    public ApiResponse<CheckoutOrderResponse> cancel(@PathVariable String code,
            @RequestHeader("X-Checkout-Token") String token) {
        return ApiResponse.success(orderService.cancelCheckout(code, token));
    }
}

