package com.huit.zella.enums;

import java.math.BigDecimal;

import lombok.AccessLevel;
import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.experimental.Accessors;
import lombok.experimental.FieldDefaults;

@Getter
@AllArgsConstructor
@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
public enum ShippingFeeConfig {
    STANDARD(30_000, 600_000, 30_000);

    int baseFee;
    int discountThreshold;
    int discountAmount;
}

