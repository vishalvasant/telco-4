package com.att.telco.billing;

import org.springframework.web.bind.annotation.*;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/billing")
public class BillingController {
    private final BillingService service;

    public BillingController(BillingService service) {
        this.service = service;
    }

    @PostMapping("/finalize")
    public Map<String, Object> finalizeBills() {
        return service.finalizeBills();
    }

    @GetMapping("/bills")
    public List<Bill> bills() {
        return service.listBills();
    }

    @GetMapping("/bills/{billId}")
    public Bill bill(@PathVariable String billId) {
        return service.findById(billId).orElseThrow();
    }

    @GetMapping("/extract")
    public List<Map<String, Object>> extract() {
        return service.extract();
    }

    @PostMapping("/month-end")
    public Map<String, Object> monthEnd() {
        return service.monthEnd();
    }

    @PostMapping("/{billId}/payment")
    public Bill applyPayment(@PathVariable String billId, @RequestBody PaymentApplyRequest req) {
        return service.applyPayment(billId, req.amount());
    }
}
