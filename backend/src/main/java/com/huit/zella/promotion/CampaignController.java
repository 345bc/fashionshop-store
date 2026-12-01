package com.huit.zella.promotion;
import com.huit.zella.common.api.ApiResponse;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import java.util.List;
import lombok.AccessLevel;
import lombok.experimental.FieldDefaults;
import lombok.RequiredArgsConstructor;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RestController @RequestMapping("/api/v1/campaigns") @RequiredArgsConstructor

public class CampaignController {
    CampaignManagementService service;
    @PreAuthorize("hasAuthority('CAMPAIGN_PRODUCT_OPTIONS')")
    @GetMapping("/products") public ApiResponse<List<CampaignResponse.ProductOption>> products(){return ApiResponse.success(service.catalog());}

    @PreAuthorize("hasAuthority('CAMPAIGN_VIEW')")
    @GetMapping("/{kind}") public ApiResponse<List<CampaignResponse>> list(@PathVariable String kind){return ApiResponse.success(service.list(kind));}

    @PreAuthorize("hasAuthority('CAMPAIGN_DETAIL')")
    @GetMapping("/{kind}/{id}") public ApiResponse<CampaignResponse> detail(@PathVariable String kind,@PathVariable Long id){return ApiResponse.success(service.detail(kind,id));}

    @PreAuthorize("hasAuthority('CAMPAIGN_CREATE')")
    @PostMapping("/{kind}") public ApiResponse<CampaignResponse> create(@PathVariable String kind,@Valid @RequestBody CampaignRequest request){return ApiResponse.success(service.save(kind,null,request));}

    @PreAuthorize("hasAuthority('CAMPAIGN_EDIT')")
    @PutMapping("/{kind}/{id}") public ApiResponse<CampaignResponse> update(@PathVariable String kind,@PathVariable Long id,@Valid @RequestBody CampaignRequest request){return ApiResponse.success(service.save(kind,id,request));}
    public record CampaignStateRequest(
            boolean enabled
    ){}
    @PreAuthorize("hasAuthority('CAMPAIGN_STATE_EDIT')")
    @PatchMapping("/{kind}/{id}/state") public ApiResponse<CampaignResponse> state(@PathVariable String kind,@PathVariable Long id,@Valid @RequestBody CampaignStateRequest request){return ApiResponse.success(service.state(kind,id,request.enabled()));}
}
