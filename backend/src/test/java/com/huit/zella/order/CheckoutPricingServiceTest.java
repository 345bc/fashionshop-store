package com.huit.zella.order;

import lombok.AccessLevel;
import lombok.experimental.FieldDefaults;
import com.huit.zella.customer.*;
import java.math.BigDecimal;
import java.util.Optional;
import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
class CheckoutPricingServiceTest {
    CustomerRepository customers=mock(CustomerRepository.class);
    CheckoutPricingService pricing=new CheckoutPricingService(customers);
    private Order order(String subtotal) { Order order=new Order();order.setSubtotal(new BigDecimal(subtotal));return order; }

    @Test void tiersUseApprovedPercentagesAndGuestsHaveNoMembershipDiscount() {
        Customer customer=new Customer();when(customers.findByUserId(1L)).thenReturn(Optional.of(customer));
        for(var rate:java.util.Map.of("STANDARD",0,"SILVER",5,"GOLD",7,"PLATINUM",10).entrySet()) {
            customer.setMembershipTier(rate.getKey());Order order=order("500000");pricing.applyShippingAndMembershipPricing(order,1L,"STANDARD");
            assertEquals(0,BigDecimal.valueOf(rate.getValue()).compareTo(order.getMembershipDiscountPercent()));
            assertEquals(0,BigDecimal.valueOf(5000L*rate.getValue()).compareTo(order.getMembershipDiscountAmount()));
        }
        Order guest=order("500000");pricing.applyShippingAndMembershipPricing(guest,null,"STANDARD");assertEquals(BigDecimal.ZERO,guest.getMembershipDiscountAmount());
    }

    @Test void shippingComesFromEnumAndThresholdUsesSubtotalBeforeDiscount() {
        Customer customer = new Customer();
        customer.setMembershipTier("SILVER");
        when(customers.findByUserId(1L)).thenReturn(Optional.of(customer));
        Order below = order("599999");
        pricing.applyShippingAndMembershipPricing(below, 1L, "STANDARD");
        assertEquals(new BigDecimal("30000"), below.getShippingFee());
        Order eligible = order("600000");
        pricing.applyShippingAndMembershipPricing(eligible, 1L, "STANDARD");
        assertEquals(BigDecimal.ZERO, eligible.getShippingFee());
        assertEquals(new BigDecimal("30000"), pricing.snapshot(eligible).shippingBaseFee());
    }

    @Test void defaultShippingIsChargedAndSnapshotUsesPersistedAmounts() {
        Customer customer=new Customer();customer.setMembershipTier("SILVER");when(customers.findByUserId(1L)).thenReturn(Optional.of(customer));
        Order order=order("519000");pricing.applyShippingAndMembershipPricing(order,1L,"STANDARD");assertEquals(0,new BigDecimal("30000").compareTo(order.getShippingFee()));
        assertEquals(0,new BigDecimal("25950").compareTo(order.getDiscountAmount()));
        order.setShippingFee(new BigDecimal("40000"));
        assertEquals(new BigDecimal("40000"), pricing.snapshot(order).shippingFee());
        assertEquals(new BigDecimal("5"), pricing.snapshot(order).membershipDiscountPercent());
    }
}
