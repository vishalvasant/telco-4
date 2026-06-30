package com.att.telco.payment;

import org.springframework.web.bind.annotation.*;
import java.util.List;

@RestController
@RequestMapping("/api/disputes")
public class DisputeController {
    private final DisputeService service;

    public DisputeController(DisputeService service) {
        this.service = service;
    }

    @PostMapping
    public Dispute post(@RequestBody DisputeRequest req) {
        return service.openDispute(req);
    }

    @GetMapping
    public List<Dispute> list() {
        return service.listDisputes();
    }

    @GetMapping("/msisdn/{msisdn}")
    public List<Dispute> byMsisdn(@PathVariable String msisdn) {
        return service.listByMsisdn(msisdn);
    }
}
