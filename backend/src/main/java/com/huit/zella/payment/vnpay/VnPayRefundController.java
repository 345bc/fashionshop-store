package com.huit.zella.payment.vnpay;

import com.huit.zella.auth.CurrentUser;
import com.huit.zella.common.api.ApiResponse;
import com.huit.zella.order.OrderController.OrderNoteRequest;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Positive;
import lombok.AccessLevel;
import lombok.experimental.FieldDefaults;
import lombok.RequiredArgsConstructor;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;
import java.util.List;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RestController @RequiredArgsConstructor
public class VnPayRefundController {
    VnPayRefundService service;

    @PreAuthorize("hasAuthority('PAYMENT_REFUND_CREATE')")
    @PostMapping("/api/v1/order/{id}/vnpay-refund")
    public ApiResponse<VnPayRefundService.RefundView> refundOrder(@PathVariable @Positive Long id,
            @Valid @RequestBody OrderNoteRequest request, @AuthenticationPrincipal CurrentUser actor) {
        return ApiResponse.success(service.submit(id, null, request.note(), actor.id()));
    }

    @PreAuthorize("hasAuthority('PAYMENT_REFUND_RETURN')")
    @PostMapping("/api/v1/order-return/{id}/vnpay-refund")
    public ApiResponse<VnPayRefundService.RefundView> refundReturn(@PathVariable @Positive Long id,
            @Valid @RequestBody OrderNoteRequest request, @AuthenticationPrincipal CurrentUser actor) {
        return ApiResponse.success(service.submit(null, id, request.note(), actor.id()));
    }

    @PreAuthorize("hasAuthority('PAYMENT_REFUND_VIEW')")
    @GetMapping("/api/v1/order/{id}/vnpay-refunds")
    public ApiResponse<List<VnPayRefundService.RefundView>> list(@PathVariable @Positive Long id) {
        return ApiResponse.success(service.list(id));
    }

    @PreAuthorize("hasAuthority('PAYMENT_REFUND_RECONCILE')")
    @PostMapping("/api/v1/payment/vnpay/refunds/{id}/reconcile")
    public ApiResponse<VnPayRefundService.RefundView> reconcile(@PathVariable @Positive Long id) {
        return ApiResponse.success(service.reconcile(id));
    }
}
