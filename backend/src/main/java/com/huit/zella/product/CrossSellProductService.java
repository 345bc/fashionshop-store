package com.huit.zella.product;

import org.springframework.stereotype.Service;

import java.math.BigDecimal;

@Service
public class CrossSellProductService {
    private static final Settings SETTINGS = new Settings(
            180, new BigDecimal("0.01"), new BigDecimal("0.10"), BigDecimal.ONE, 8, true);

    public record Settings(
            int windowDays,
            BigDecimal minSupport,
            BigDecimal minConfidence,
            BigDecimal minLift,
            int maxRecommendations,
            boolean enabled
    ) {}

    public Settings get() {
        return SETTINGS;
    }
}
