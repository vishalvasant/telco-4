package com.att.telco.gateway;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.http.MediaType;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.client.RestClient;
import java.time.LocalDate;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@RestController
public class PipelineController {
    private final RestClient cdrClient;
    private final RestClient ratingClient;
    private final RestClient billingClient;

    public PipelineController(RestClient.Builder builder,
                              @Value("${telco.cdr-service-url}") String cdrUrl,
                              @Value("${telco.rating-service-url}") String ratingUrl,
                              @Value("${telco.billing-service-url}") String billingUrl) {
        this.cdrClient = builder.baseUrl(cdrUrl).build();
        this.ratingClient = builder.baseUrl(ratingUrl).build();
        this.billingClient = builder.baseUrl(billingUrl).build();
    }

    @PostMapping("/api/pipeline/daily")
    public Map<String, Object> runDailyPipeline() {
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("date", LocalDate.now());

        Map<String, Object> ingest = maybeIngestSampleCdrs();
        result.put("ingest", ingest);

        Map<String, Object> rating = ratingClient.post()
                .uri("/api/rating/run")
                .retrieve()
                .body(new ParameterizedTypeReference<>() {});
        result.put("rating", rating);

        Map<String, Object> billing = billingClient.post()
                .uri("/api/billing/finalize")
                .retrieve()
                .body(new ParameterizedTypeReference<>() {});
        result.put("billing", billing);

        return result;
    }

    private Map<String, Object> maybeIngestSampleCdrs() {
        Map<String, Object> stats = cdrClient.get()
                .uri("/api/cdr/stats")
                .retrieve()
                .body(new ParameterizedTypeReference<>() {});

        long unrated = stats != null && stats.get("unrated") instanceof Number n ? n.longValue() : 0;
        if (unrated > 0) {
            return Map.of("skipped", true, "reason", "unrated CDRs exist", "unrated", unrated);
        }

        String batchId = "D" + LocalDate.now().toString().replace("-", "").substring(2);
        Map<String, Object> body = Map.of(
                "batchId", batchId,
                "records", sampleRecords());

        return cdrClient.post()
                .uri("/api/cdr/ingest")
                .contentType(MediaType.APPLICATION_JSON)
                .body(body)
                .retrieve()
                .body(new ParameterizedTypeReference<>() {});
    }

    private List<Map<String, Object>> sampleRecords() {
        LocalDate today = LocalDate.now();
        long base = System.currentTimeMillis() % 1_000_000_000L;
        return List.of(
                record(base + 1, "15551234001", "VO", today, 1800, null, null),
                record(base + 2, "15551234001", "DA", today, null, 512000, null),
                record(base + 3, "15551234002", "VO", today, 600, null, null),
                record(base + 4, "15551234002", "SM", today, null, null, 3),
                record(base + 5, "15551234003", "VO", today, 3600, null, null),
                record(base + 6, "15551234004", "DA", today, null, 2048000, null));
    }

    private Map<String, Object> record(Long seq, String msisdn, String type, LocalDate date,
                                       Integer secs, Integer kb, Integer sms) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("seqNum", seq);
        m.put("msisdn", msisdn);
        m.put("typeCode", type);
        m.put("startDate", date.toString());
        if (secs != null) m.put("durationSecs", secs);
        if (kb != null) m.put("dataVolumeKb", kb);
        if (sms != null) m.put("smsCount", sms);
        return m;
    }
}
