package com.att.telco.rating.client;

import com.att.telco.rating.dto.CdrRecordDto;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import java.util.List;
import java.util.Map;

@Component
public class CdrClient {
    private final RestClient restClient;

    public CdrClient(RestClient.Builder builder,
                     @Value("${telco.cdr-service-url}") String baseUrl) {
        this.restClient = builder.baseUrl(baseUrl).build();
    }

    public List<CdrRecordDto> fetchUnrated() {
        return restClient.get()
                .uri("/api/cdr/unrated")
                .retrieve()
                .body(new ParameterizedTypeReference<>() {});
    }

    public Map<String, Object> markRated(List<Long> ids) {
        return restClient.patch()
                .uri("/api/cdr/mark-rated")
                .body(Map.of("ids", ids))
                .retrieve()
                .body(new ParameterizedTypeReference<>() {});
    }
}
