package com.huit.zella.product;

import com.huit.zella.common.api.ApiResponse;
import lombok.AccessLevel;
import lombok.experimental.FieldDefaults;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;
import java.util.List;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RestController @RequiredArgsConstructor
@RequestMapping("/api/v1/product")
public class BoughtTogetherController {
    BoughtTogetherService service;
    @GetMapping("/bought-together")
    public ApiResponse<BoughtTogetherService.Result> get(@RequestParam List<Long> productIds,
            @RequestParam(defaultValue="24") int size) {
        return ApiResponse.success(service.get(productIds,size));
    }

    @GetMapping("/{id}/bought-together")
    public ApiResponse<BoughtTogetherService.Result> get(@PathVariable long id,@RequestParam(defaultValue="8") int size) {
        return ApiResponse.success(service.get(id,size));
    }
}
