package com.att.telco.billing.client;

import com.att.telco.billing.dto.RatedUsageDto;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import java.util.List;
import java.util.Map;

@Component
public class RatingClient {
    private final RestClient restClient;

    public RatingClient(RestClient.Builder builder,
                        @Value("${telco.rating-service-url}") String baseUrl) {
        this.restClient = builder.baseUrl(baseUrl).build();
    }

    public List<RatedUsageDto> fetchUnbilled() {
        return restClient.get()
                .uri("/api/rating/unbilled")
                .retrieve()
                .body(new ParameterizedTypeReference<>() {});
    }

    public void markBilled(List<Long> ratedUsageIds) {
        restClient.post()
                .uri("/api/rating/mark-billed")
                .body(Map.of("ids", ratedUsageIds))
                .retrieve()
                .toBodilessEntity();
    }
}
