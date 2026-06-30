package com.att.telco.gateway;

import jakarta.servlet.http.HttpServletRequest;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.*;
import org.springframework.util.StreamUtils;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.client.RestClient;
import java.io.IOException;
import java.nio.charset.StandardCharsets;

@RestController
public class ProxyController {
    private final RestClient subscriberClient;
    private final RestClient cdrClient;
    private final RestClient ratingClient;
    private final RestClient billingClient;
    private final RestClient paymentClient;

    public ProxyController(RestClient.Builder builder,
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

    @RequestMapping(value = "/api/subscribers/**", method = {RequestMethod.GET, RequestMethod.POST,
            RequestMethod.PUT, RequestMethod.PATCH, RequestMethod.DELETE})
    public ResponseEntity<String> proxySubscribers(HttpServletRequest request) throws IOException {
        return forward(subscriberClient, request);
    }

    @RequestMapping(value = "/api/plans/**", method = {RequestMethod.GET})
    public ResponseEntity<String> proxyPlans(HttpServletRequest request) throws IOException {
        return forward(subscriberClient, request);
    }

    @RequestMapping(value = "/api/cdr/**", method = {RequestMethod.GET, RequestMethod.POST,
            RequestMethod.PUT, RequestMethod.PATCH, RequestMethod.DELETE})
    public ResponseEntity<String> proxyCdr(HttpServletRequest request) throws IOException {
        return forward(cdrClient, request);
    }

    @RequestMapping(value = "/api/rating/**", method = {RequestMethod.GET, RequestMethod.POST,
            RequestMethod.PUT, RequestMethod.PATCH, RequestMethod.DELETE})
    public ResponseEntity<String> proxyRating(HttpServletRequest request) throws IOException {
        return forward(ratingClient, request);
    }

    @RequestMapping(value = "/api/billing/**", method = {RequestMethod.GET, RequestMethod.POST,
            RequestMethod.PUT, RequestMethod.PATCH, RequestMethod.DELETE})
    public ResponseEntity<String> proxyBilling(HttpServletRequest request) throws IOException {
        return forward(billingClient, request);
    }

    @RequestMapping(value = {"/api/payments/**", "/api/disputes/**"}, method = {RequestMethod.GET,
            RequestMethod.POST, RequestMethod.PUT, RequestMethod.PATCH, RequestMethod.DELETE})
    public ResponseEntity<String> proxyPayments(HttpServletRequest request) throws IOException {
        return forward(paymentClient, request);
    }

    private ResponseEntity<String> forward(RestClient client, HttpServletRequest request) throws IOException {
        String path = request.getRequestURI();
        String query = request.getQueryString();
        String uri = query != null ? path + "?" + query : path;
        String body = readBody(request);
        HttpMethod method = HttpMethod.valueOf(request.getMethod());

        RestClient.RequestBodySpec spec = client.method(method).uri(uri);
        if (body != null && !body.isBlank()) {
            spec = spec.body(body);
        }
        if (request.getContentType() != null) {
            spec = spec.header(HttpHeaders.CONTENT_TYPE, request.getContentType());
        }

        ResponseEntity<String> response = spec
                .retrieve()
                .toEntity(String.class);

        return ResponseEntity.status(response.getStatusCode()).body(response.getBody());
    }

    private String readBody(HttpServletRequest request) throws IOException {
        byte[] bytes = StreamUtils.copyToByteArray(request.getInputStream());
        return bytes.length == 0 ? null : new String(bytes, StandardCharsets.UTF_8);
    }
}
