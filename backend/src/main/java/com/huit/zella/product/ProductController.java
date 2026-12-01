package com.huit.zella.product;

import com.huit.zella.common.api.ApiResponse;
import com.huit.zella.common.api.PageResponse;
import jakarta.validation.Valid;
import lombok.AccessLevel;
import lombok.RequiredArgsConstructor;
import lombok.experimental.FieldDefaults;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.math.BigDecimal;
import java.time.Clock;
import java.util.List;

@RestController
@RequestMapping("/api/v1/product")
@RequiredArgsConstructor
@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
public class ProductController {
    @PreAuthorize("hasAuthority('PRODUCT_EDIT_CONTENT')")
    @PatchMapping("/{id}/content")
    public ApiResponse<ProductResponse> updateContent(@PathVariable Long id,
            @Valid @RequestBody ProductContentRequest request) {
        return ApiResponse.success(productService.updateContent(id, request));
    }
    ProductService productService;
    Clock orderClock;

    @GetMapping("/{id}/reviews")
    public ApiResponse<PageResponse<ProductDetailResponse.ReviewItem>> reviews(@PathVariable Long id,
            @RequestParam(defaultValue="0") int page,@RequestParam(defaultValue="20") int size) {
        return ApiResponse.success(PageResponse.from(productService.listReviews(id,
                PageRequest.of(Math.max(0,page),Math.clamp(size,1,50),Sort.by(Sort.Direction.DESC,"id")))));
    }

    @GetMapping("/cards")
    public ApiResponse<PageResponse<ProductCardResponse>> listCards(
            @RequestParam(required = false) String q,
            @RequestParam(required = false) Long categoryId,
            @RequestParam(required = false) BigDecimal minPrice,
            @RequestParam(required = false) BigDecimal maxPrice,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "15") int size,
            @RequestParam(defaultValue = "featured") String sort,
            @RequestParam(required = false) List<Integer> colorIds,
            @RequestParam(required = false) List<Integer> sizeIds,
            @RequestParam(required = false) List<Long> categoryIds,
            @RequestParam(required = false) Long campaignId,
            @RequestParam(name = "new", defaultValue = "false") boolean newProducts
    ) {
        int safeSize = Math.max(1, Math.min(size, 100));
        Sort cardSort = switch (sort) {
            case "low" -> Sort.by(
                    Sort.Order.asc("basePrice"),
                    Sort.Order.desc("id")
            );
            case "high" -> Sort.by(
                    Sort.Order.desc("basePrice"),
                    Sort.Order.desc("id")
            );
            default -> newProducts
                    ? Sort.by(Sort.Order.desc("createdAt"), Sort.Order.desc("id"))
                    : Sort.by(Sort.Direction.DESC, "id");
        };

        if (minPrice != null && maxPrice != null && minPrice.compareTo(maxPrice) > 0) {
            BigDecimal temp = minPrice;
            minPrice = maxPrice;
            maxPrice = temp;
        }

        var pageable = PageRequest.of(Math.max(page, 0), safeSize, cardSort);
        var cards = campaignId != null || newProducts
                ? productService.listCatalogSelection(q, categoryId, categoryIds, colorIds, sizeIds,
                        minPrice, maxPrice, campaignId, newProducts, orderClock.instant(), pageable)
                : productService.listCardsByCategories(q, categoryId, categoryIds, colorIds, sizeIds,
                        minPrice, maxPrice, pageable);
        return ApiResponse.success(PageResponse.from(cards));
    }

    @GetMapping("/similars")
    public ApiResponse<PageResponse<ProductCardResponse>> listSimilar(
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "8") int size,
            @RequestParam() Long productId
    ) {
        int safeSize = Math.max(1, Math.min(size, 100));
        return ApiResponse.success(PageResponse.from(
                productService.listProductSimilar(
                        productId,
                        PageRequest.of(
                                Math.max(page, 0),
                                safeSize
                        )
                )
        ));
    }

    @GetMapping("/new-arrivals")
    public ApiResponse<PageResponse<ProductCardResponse>> listNewArrivals(
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "12") int size
    ) {
        int safeSize = Math.max(1, Math.min(size, 100));
        return ApiResponse.success(PageResponse.from(productService.listNewArrivals(
                PageRequest.of(Math.max(page, 0), safeSize,
                        Sort.by(Sort.Order.desc("createdAt"), Sort.Order.desc("id")))
        )));
    }

    @GetMapping("/detail/{slug}")
    public ApiResponse<ProductDetailResponse> getDetail(@PathVariable String slug) {
        return ApiResponse.success(productService.getProductDetail(slug));
    }

    @GetMapping
    public ApiResponse<PageResponse<ProductResponse>> list(
            @RequestParam(required = false) String q,
            @RequestParam(required = false) Long categoryId,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "15") int size
    ) {
        int safeSize = Math.max(1, Math.min(size, 100));
        return ApiResponse.success(PageResponse.from(productService.list(
                q, categoryId,
                PageRequest.of(Math.max(page, 0), safeSize, Sort.by(Sort.Direction.DESC, "id"))
        )));
    }

    @PreAuthorize("hasAuthority('PRODUCT_CREATE')")
    @PostMapping
    public ResponseEntity<ApiResponse<ProductResponse>> create(
            @Valid @RequestBody ProductRequest request
    ) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.success(productService.create(request)));
    }

    @PreAuthorize("hasAuthority('PRODUCT_VIEW')")
    @GetMapping("/{id}")
    public ApiResponse<ProductResponse> get(@PathVariable Long id) {
        return ApiResponse.success(productService.get(id));
    }

    @PreAuthorize("hasAuthority('PRODUCT_EDIT')")
    @PutMapping("/{id}")
    public ApiResponse<ProductResponse> update(
            @PathVariable Long id,
            @Valid @RequestBody ProductRequest request
    ) {
        return ApiResponse.success(productService.update(id, request));
    }

    @PreAuthorize("hasAuthority('PRODUCT_DELETE')")
    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void delete(@PathVariable Long id) {
        productService.delete(id);
    }
}
