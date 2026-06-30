package com.att.telco.payment.dto;

import java.math.BigDecimal;
import java.util.Map;

public record SubscriberBalanceRequest(BigDecimal delta) {
    public Map<String, BigDecimal> toBody() {
        return Map.of("delta", delta);
    }
}
