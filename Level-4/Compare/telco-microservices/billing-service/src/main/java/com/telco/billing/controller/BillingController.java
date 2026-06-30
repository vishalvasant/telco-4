package com.telco.billing.controller;

import com.telco.billing.model.Bill;
import com.telco.billing.service.BillingService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Billing REST Controller
 * Modernized from TELBIL01.cbl and TELCICS2.cbl
 */
@RestController
@RequestMapping("/api/bills")
@RequiredArgsConstructor
public class BillingController {

    private final BillingService service;

    @GetMapping
    public ResponseEntity<List<Bill>> getAllBills() {
        return ResponseEntity.ok(service.getAllBills());
    }

    @GetMapping("/{billId}")
    public ResponseEntity<Bill> getBill(@PathVariable String billId) {
        return service.getBillById(billId)
            .map(ResponseEntity::ok)
            .orElse(ResponseEntity.notFound().build());
    }

    @GetMapping("/subscriber/{msisdn}")
    public ResponseEntity<List<Bill>> getBillsBySubscriber(@PathVariable String msisdn) {
        return ResponseEntity.ok(service.getBillsByMsisdn(msisdn));
    }

    @GetMapping("/overdue")
    public ResponseEntity<List<Bill>> getOverdueBills() {
        return ResponseEntity.ok(service.getOverdueBills());
    }
}
