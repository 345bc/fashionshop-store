package com.huit.zella.product;

import com.huit.zella.common.api.ApiResponse;
import com.huit.zella.promotion.NewProductSpotlightService;
import lombok.AccessLevel;
import lombok.experimental.FieldDefaults;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;
import java.util.List;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RestController @RequestMapping("/api/v1/product/campaign-displays") @RequiredArgsConstructor
public class CampaignDisplayController {
    NewProductSpotlightService service;
    @GetMapping("/filters")
    public ApiResponse<List<NewProductSpotlightService.CampaignOption>> filters() {
        return ApiResponse.success(service.catalogCampaigns());
    }

    @GetMapping public ApiResponse<List<NewProductSpotlightService.Spotlight>> list() {
        return ApiResponse.success(service.list());
    }
}
