package com.att.telco.gateway;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.client.RestClient;
import java.util.LinkedHashMap;
import java.util.Map;

@RestController
public class PlatformHealthController {
    private final RestClient subscriberClient;
    private final RestClient cdrClient;
    private final RestClient ratingClient;
    private final RestClient billingClient;
    private final RestClient paymentClient;

    public PlatformHealthController(RestClient.Builder builder,
                                    @Value("${telco.subscriber-service-url}") String subscriberUrl,
                                    @Value("${telco.cdr-service-url}") String cdrUrl,
                                    @Value("${telco.rating-service-url}") String ratingUrl,
                                    @Value("${telco.billing-service-url}") String billingUrl,
                                    @Value("${telco.payment-service-url}") String paymentUrl) {
        this.subscriberClient = builder.baseUrl(subscriberUrl).build();
        this.cdrClient = builder.baseUrl(cdrUrl).build();
        this.ratingClient = builder.baseUrl(ratingUrl).build();
        this.billingClient = builder.baseUrl(billingUrl).build();
        this.paymentClient = builder.baseUrl(paymentUrl).build();
    }

    @GetMapping("/api/health/platform")
    public Map<String, Object> platformHealth() {
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("gateway", "UP");
        result.put("subscriber", check(subscriberClient));
        result.put("cdr", check(cdrClient));
        result.put("rating", check(ratingClient));
        result.put("billing", check(billingClient));
        result.put("payment", check(paymentClient));
        boolean allUp = result.values().stream()
                .filter(v -> v instanceof Map)
                .map(v -> (Map<?, ?>) v)
                .allMatch(m -> "UP".equals(m.get("status")));
        result.put("status", allUp ? "UP" : "DEGRADED");
        return result;
    }

    private Map<String, Object> check(RestClient client) {
        try {
            Map<String, Object> health = client.get()
                    .uri("/actuator/health")
                    .retrieve()
                    .body(new ParameterizedTypeReference<>() {});
            String status = health != null && "UP".equals(health.get("status")) ? "UP" : "DOWN";
            return Map.of("status", status);
        } catch (Exception e) {
            return Map.of("status", "DOWN", "error", e.getMessage());
        }
    }
}
