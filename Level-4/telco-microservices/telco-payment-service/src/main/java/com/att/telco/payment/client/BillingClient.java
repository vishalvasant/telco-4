package com.att.telco.payment.client;

import com.att.telco.payment.dto.BillDto;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import java.math.BigDecimal;
import java.util.Map;

@Component
public class BillingClient {
    private final RestClient restClient;

    public BillingClient(RestClient.Builder builder,
                         @Value("${telco.billing-service-url}") String baseUrl) {
        this.restClient = builder.baseUrl(baseUrl).build();
    }

    public BillDto getBill(String billId) {
        return restClient.get()
                .uri("/api/billing/bills/{billId}", billId)
                .retrieve()
                .body(BillDto.class);
    }

    public BillDto applyPayment(String billId, BigDecimal amount) {
        return restClient.post()
                .uri("/api/billing/{billId}/payment", billId)
                .body(Map.of("amount", amount))
                .retrieve()
                .body(BillDto.class);
    }
}
