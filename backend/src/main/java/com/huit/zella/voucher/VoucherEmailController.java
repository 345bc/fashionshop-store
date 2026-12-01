package com.huit.zella.voucher;

import com.huit.zella.common.api.ApiResponse;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import lombok.AccessLevel;
import lombok.experimental.FieldDefaults;
import lombok.RequiredArgsConstructor;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;
import java.util.Set;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RestController @RequestMapping("/api/v1/campaigns/voucher/{id}/email") @RequiredArgsConstructor

public class VoucherEmailController {
    VoucherEmailService service;
    public record VoucherEmailAudienceRequest(
            @NotEmpty(message = "Danh sách hạng thành viên không được để trống")
            @Size(max = 3, message = "Danh sách hạng thành viên không được vượt quá {max} phần tử")
            Set<@NotNull(message = "Hạng thành viên là bắt buộc") @Pattern(regexp = "STANDARD|SILVER|GOLD", message = "Hạng thành viên phải là STANDARD, SILVER hoặc GOLD") String> tiers
    ) {}
    public record VoucherEmailSendRequest(
            @NotEmpty(message = "Danh sách hạng thành viên không được để trống")
            @Size(max = 3, message = "Danh sách hạng thành viên không được vượt quá {max} phần tử")
            Set<@NotNull(message = "Hạng thành viên là bắt buộc") @Pattern(regexp = "STANDARD|SILVER|GOLD", message = "Hạng thành viên phải là STANDARD, SILVER hoặc GOLD") String> tiers,

            @NotBlank(message = "Mã nhóm người nhận không được để trống")
            @Pattern(regexp = "[a-f0-9]{64}", message = "Mã nhóm người nhận không đúng định dạng")
            String audienceKey
    ) {}

    @PreAuthorize("hasAuthority('VOUCHER_EMAIL_PREVIEW')")
    @PostMapping("/preview")
    public ApiResponse<VoucherEmailService.Preview> preview(@PathVariable Long id, @Valid @RequestBody VoucherEmailAudienceRequest request) {
        return ApiResponse.success(service.preview(id, request.tiers()));
    }

    @PreAuthorize("hasAuthority('VOUCHER_EMAIL_CREATE')")
    @PostMapping("/send")
    public ApiResponse<VoucherEmailService.SendResult> send(@PathVariable Long id, @Valid @RequestBody VoucherEmailSendRequest request) {
        return ApiResponse.success(service.send(id, request.tiers(), request.audienceKey()), "Đã đưa email voucher vào hàng đợi.");
    }
}
