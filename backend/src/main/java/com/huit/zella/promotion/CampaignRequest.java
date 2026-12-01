package com.huit.zella.promotion;
import jakarta.validation.constraints.*;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
public record CampaignRequest(
        @NotBlank(message = "Tên không được để trống")
        @Size(max=200, message = "Tên không được vượt quá {max} ký tự")
        String name,

        @Size(max=500, message = "Mô tả không được vượt quá {max} ký tự")
        String description,

        @NotNull(message = "Thời điểm bắt đầu là bắt buộc")
        Instant startsAt,

        @NotNull(message = "Thời điểm kết thúc là bắt buộc")
        Instant endsAt,

        boolean enabled,
        String code,
        String discountType,
        BigDecimal discountValue,
        BigDecimal minOrderAmount,
        BigDecimal maxDiscountAmount,
        Integer usageLimit,
        BigDecimal discountPercent,
        String targetMode,
        List<Long> productIds,
        Boolean redeemable,
        Integer pointsRequired,

        @Size(max=500, message = "Đường dẫn hình ảnh không được vượt quá {max} ký tự")
        @Pattern(regexp="https?://[^\\s]+", message = "Đường dẫn hình ảnh không đúng định dạng")
        String imageUrl,

        Boolean isDisplay
) {
    public CampaignRequest(String name,String description,Instant startsAt,Instant endsAt,boolean enabled,
        String code,String discountType,BigDecimal discountValue,BigDecimal minOrderAmount,
        BigDecimal maxDiscountAmount,Integer usageLimit,BigDecimal discountPercent,String targetMode,
        List<Long> productIds,Boolean redeemable,Integer pointsRequired) {
        this(name,description,startsAt,endsAt,enabled,code,discountType,discountValue,minOrderAmount,
            maxDiscountAmount,usageLimit,discountPercent,targetMode,productIds,redeemable,pointsRequired,null,null);
    }

    public CampaignRequest {
        redeemable = Boolean.TRUE.equals(redeemable);
    }
}
