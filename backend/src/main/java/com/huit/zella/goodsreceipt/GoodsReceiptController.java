package com.huit.zella.goodsreceipt;

import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;

import com.huit.zella.common.api.PageResponse;
import com.huit.zella.auth.CurrentUser;
import com.huit.zella.common.api.ApiResponse;
import jakarta.validation.Valid;
import lombok.AccessLevel;
import lombok.experimental.FieldDefaults;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;
@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RestController @RequestMapping("/api/v1/goods-receipt") @RequiredArgsConstructor

public class GoodsReceiptController {
    GoodsReceiptService service;
    @PreAuthorize("hasAuthority('GOODS_RECEIPT_RETURNS')")
    @PostMapping("/{id}/returns")
    public ApiResponse<GoodsReceiptResponse> returnToSupplier(@PathVariable Long id,
            @Valid @RequestBody SupplierReturnRequest request, @AuthenticationPrincipal CurrentUser actor) {
        return ApiResponse.success(service.returnToSupplier(id, request, actor.id()));
    }

    @PreAuthorize("hasAuthority('GOODS_RECEIPT_REFUNDS')")
    @PostMapping("/{id}/refunds")
    public ApiResponse<GoodsReceiptResponse> supplierRefund(@PathVariable Long id,
            @Valid @RequestBody SupplierPaymentRequest request, @AuthenticationPrincipal CurrentUser actor) {
        return ApiResponse.success(service.supplierRefund(id, request, actor.id()));
    }

    @PreAuthorize("hasAuthority('GOODS_RECEIPT_VIEW')")
    @GetMapping
    public ApiResponse<PageResponse<GoodsReceiptResponse>> list(
            @RequestParam(required = false) String q,
            @RequestParam(required = false) String status,
            @RequestParam(required = false) String paymentStatus,
            @RequestParam(required = false) Long supplierId,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size
    ) {
        int safeSize = Math.max(1, Math.min(size, 100));
        return ApiResponse.success(PageResponse.from(service.list(
                q, status, paymentStatus, supplierId,
                PageRequest.of(Math.max(page, 0), safeSize, Sort.by(Sort.Direction.DESC, "id"))
        )));
    }

    @PreAuthorize("hasAuthority('GOODS_RECEIPT_DETAIL')")
    @GetMapping("/{id}") public ApiResponse<GoodsReceiptResponse> get(@PathVariable Long id) { return ApiResponse.success(service.get(id)); }

    @PreAuthorize("hasAuthority('GOODS_RECEIPT_CREATE')")
    @PostMapping public ResponseEntity<ApiResponse<GoodsReceiptResponse>> create(@Valid @RequestBody GoodsReceiptRequest request,
        @AuthenticationPrincipal CurrentUser actor) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.success(service.create(request, actor.id())));
    }

    @PreAuthorize("hasAuthority('GOODS_RECEIPT_EDIT')")
    @PutMapping("/{id}") public ApiResponse<GoodsReceiptResponse> update(@PathVariable Long id,
        @Valid @RequestBody GoodsReceiptRequest request) { return ApiResponse.success(service.update(id, request)); }

    @PreAuthorize("hasAuthority('GOODS_RECEIPT_POST')")
    @PostMapping("/{id}/post") public ApiResponse<GoodsReceiptResponse> post(@PathVariable Long id,
        @AuthenticationPrincipal CurrentUser actor) { return ApiResponse.success(service.post(id, actor.id())); }

    @PreAuthorize("hasAuthority('GOODS_RECEIPT_CANCEL')")
    @PostMapping("/{id}/cancel") public ApiResponse<GoodsReceiptResponse> cancel(@PathVariable Long id,
        @AuthenticationPrincipal CurrentUser actor) { return ApiResponse.success(service.cancel(id, actor.id())); }

    @PreAuthorize("hasAuthority('GOODS_RECEIPT_PAYMENTS')")
    @PostMapping("/{id}/payments") public ApiResponse<GoodsReceiptResponse> pay(@PathVariable Long id,
        @Valid @RequestBody SupplierPaymentRequest request, @AuthenticationPrincipal CurrentUser actor) {
        return ApiResponse.success(service.pay(id, request, actor.id()));
    }
}
