package com.att.telco.subscriber;

import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import java.math.BigDecimal;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/subscribers")
public class SubscriberController {
    private final SubscriberRepository subscribers;

    public SubscriberController(SubscriberRepository subscribers) {
        this.subscribers = subscribers;
    }

    @GetMapping
    public List<Subscriber> list() {
        return subscribers.findAll();
    }

    @GetMapping("/{msisdn}")
    public ResponseEntity<Subscriber> get(@PathVariable String msisdn) {
        return subscribers.findById(msisdn).map(ResponseEntity::ok).orElse(ResponseEntity.notFound().build());
    }

    @PatchMapping("/{msisdn}/balance")
    public ResponseEntity<Subscriber> adjustBalance(@PathVariable String msisdn, @RequestBody Map<String, BigDecimal> body) {
        return subscribers.findById(msisdn).map(s -> {
            BigDecimal delta = body.getOrDefault("delta", BigDecimal.ZERO);
            s.setCurrentBalance(s.getCurrentBalance().subtract(delta));
            return ResponseEntity.ok(subscribers.save(s));
        }).orElse(ResponseEntity.notFound().build());
    }
}
