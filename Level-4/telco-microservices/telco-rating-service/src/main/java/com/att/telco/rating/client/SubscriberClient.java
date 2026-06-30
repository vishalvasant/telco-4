package com.att.telco.rating.client;

import com.att.telco.rating.dto.RatePlanDto;
import com.att.telco.rating.dto.SubscriberDto;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;

@Component
public class SubscriberClient {
    private final RestClient restClient;

    public SubscriberClient(RestClient.Builder builder,
                            @Value("${telco.subscriber-service-url}") String baseUrl) {
        this.restClient = builder.baseUrl(baseUrl).build();
    }

    public SubscriberDto getSubscriber(String msisdn) {
        return restClient.get()
                .uri("/api/subscribers/{msisdn}", msisdn)
                .retrieve()
                .body(SubscriberDto.class);
    }

    public RatePlanDto getPlan(String planCode) {
        return restClient.get()
                .uri("/api/plans/{code}", planCode)
                .retrieve()
                .body(RatePlanDto.class);
    }
}
