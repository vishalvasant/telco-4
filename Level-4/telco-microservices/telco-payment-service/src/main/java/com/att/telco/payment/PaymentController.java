package com.att.telco.payment;

import org.springframework.web.bind.annotation.*;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/payments")
public class PaymentController {
    private final PaymentService service;

    public PaymentController(PaymentService service) {
        this.service = service;
    }

    @PostMapping
    public Payment post(@RequestBody PaymentRequest req) {
        return service.postPayment(req);
    }

    @GetMapping
    public List<Payment> list() {
        return service.listPayments();
    }

    @GetMapping("/msisdn/{msisdn}")
    public List<Payment> byMsisdn(@PathVariable String msisdn) {
        return service.listByMsisdn(msisdn);
    }

    @GetMapping("/stats")
    public Map<String, Object> stats() {
        return service.stats();
    }
}
