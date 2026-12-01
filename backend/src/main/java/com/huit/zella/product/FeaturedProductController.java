package com.huit.zella.product;

import com.huit.zella.common.api.ApiResponse;
import lombok.AccessLevel;
import lombok.experimental.FieldDefaults;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;
import java.util.List;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RestController @RequestMapping("/api/v1/product/featured") @RequiredArgsConstructor
public class FeaturedProductController {
    FeaturedProductService service;
    @GetMapping public ApiResponse<FeaturedProductService.Result> get(@RequestParam(defaultValue="8") int size) {
        return ApiResponse.success(service.get(size));
    }

    @GetMapping("/best-sellers")
    public ApiResponse<List<ProductCardResponse>> bestSellers(@RequestParam(defaultValue = "8") int size) {
        return ApiResponse.success(service.bestSellers(size));
    }
}
