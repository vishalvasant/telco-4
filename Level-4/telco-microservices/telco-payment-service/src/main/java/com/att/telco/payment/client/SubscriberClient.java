package com.att.telco.payment.client;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import java.math.BigDecimal;
import java.util.Map;

@Component
public class SubscriberClient {
    private final RestClient restClient;

    public SubscriberClient(RestClient.Builder builder,
                            @Value("${telco.subscriber-service-url}") String baseUrl) {
        this.restClient = builder.baseUrl(baseUrl).build();
    }

    public void adjustBalance(String msisdn, BigDecimal paymentAmount) {
        restClient.patch()
                .uri("/api/subscribers/{msisdn}/balance", msisdn)
                .body(Map.of("delta", paymentAmount))
                .retrieve()
                .toBodilessEntity();
    }
}
