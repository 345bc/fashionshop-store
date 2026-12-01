package com.huit.zella.order;

import com.huit.zella.customer.CustomerRepository;
import com.huit.zella.customer.MembershipTier;
import com.huit.zella.enums.ShippingFeeConfig;

import java.math.*;

import lombok.AccessLevel;
import lombok.RequiredArgsConstructor;
import lombok.experimental.FieldDefaults;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
public class CheckoutPricingService {
    static ShippingFeeConfig SHIPPING = ShippingFeeConfig.STANDARD;
    CustomerRepository customers;

    @Transactional(readOnly = true)
    public void applyShippingAndMembershipPricing(Order order, Long userId, String method) {
        BigDecimal base = BigDecimal.valueOf(SHIPPING.getBaseFee());
        BigDecimal threshold = BigDecimal.valueOf(SHIPPING.getDiscountThreshold());
        BigDecimal shippingDiscount = order.getSubtotal().compareTo(threshold) >= 0
                ? BigDecimal.valueOf(SHIPPING.getDiscountAmount()) : BigDecimal.ZERO;

        MembershipTier tier = userId == null ? MembershipTier.STANDARD : customers.findByUserId(userId)
                .map(customer -> MembershipTier.fromStoredValue(customer.getMembershipTier()))
                .orElse(MembershipTier.STANDARD);

        BigDecimal percent = BigDecimal.valueOf(tier.getDiscountPercent());

        BigDecimal memberDiscountFee = order.getSubtotal().multiply(percent).divide(new BigDecimal("100"), 0, RoundingMode.DOWN);

        order.setShippingDiscountAmount(shippingDiscount);
        order.setShippingFee(base.subtract(shippingDiscount));
        order.setMembershipDiscountPercent(percent);
        order.setMembershipDiscountAmount(memberDiscountFee);
        order.setDiscountAmount(memberDiscountFee);
        order.setTotalAmount(order.getSubtotal().add(order.getShippingFee()).subtract(memberDiscountFee));
    }

    public CheckoutPriceResponse snapshot(Order order) {
        return new CheckoutPriceResponse(order.getSubtotal(), order.getShippingFee().add(order.getShippingDiscountAmount()),
                order.getShippingDiscountAmount(), order.getShippingFee(), order.getMembershipDiscountPercent(), order.getMembershipDiscountAmount(),
                order.getDiscountAmount().subtract(order.getMembershipDiscountAmount()), order.getDiscountAmount(), order.getTotalAmount(),
                BigDecimal.valueOf(SHIPPING.getDiscountThreshold()), BigDecimal.valueOf(SHIPPING.getDiscountAmount()));
    }
}
