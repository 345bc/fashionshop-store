package com.huit.zella.enums;

import lombok.AccessLevel;
import lombok.experimental.FieldDefaults;
import lombok.Getter;
import lombok.RequiredArgsConstructor;
import lombok.experimental.Accessors;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@Getter
@Accessors(fluent = true)
@RequiredArgsConstructor
public enum FeaturedProductConfig {
    DEFAULT("Sản phẩm nổi bật", null, 30, 60, 40, true);

    String title;
    String description;
    int windowDays;
    int purchaseWeight;
    int reviewWeight;
    boolean display;
}
