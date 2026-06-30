package com.telco.subscriber.controller;

import com.telco.subscriber.model.Subscriber;
import com.telco.subscriber.service.SubscriberService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Subscriber REST Controller
 * Modernized from TELCICS1.cbl (CICS transaction TINQ - Inquiry)
 */
@RestController
@RequestMapping("/api/subscribers")
@RequiredArgsConstructor
public class SubscriberController {

    private final SubscriberService service;

    @GetMapping
    public ResponseEntity<List<Subscriber>> getAllSubscribers() {
        return ResponseEntity.ok(service.getAllSubscribers());
    }

    @GetMapping("/{msisdn}")
    public ResponseEntity<Subscriber> getSubscriber(@PathVariable String msisdn) {
        return service.getSubscriberByMsisdn(msisdn)
            .map(ResponseEntity::ok)
            .orElse(ResponseEntity.notFound().build());
    }

    @GetMapping("/account/{accountNum}")
    public ResponseEntity<Subscriber> getSubscriberByAccount(@PathVariable String accountNum) {
        return service.getSubscriberByAccountNum(accountNum)
            .map(ResponseEntity::ok)
            .orElse(ResponseEntity.notFound().build());
    }

    @PostMapping
    public ResponseEntity<Subscriber> createSubscriber(@Valid @RequestBody Subscriber subscriber) {
        Subscriber created = service.createSubscriber(subscriber);
        return ResponseEntity.status(HttpStatus.CREATED).body(created);
    }

    @PutMapping("/{msisdn}")
    public ResponseEntity<Subscriber> updateSubscriber(
            @PathVariable String msisdn,
            @Valid @RequestBody Subscriber subscriber) {
        try {
            Subscriber updated = service.updateSubscriber(msisdn, subscriber);
            return ResponseEntity.ok(updated);
        } catch (RuntimeException e) {
            return ResponseEntity.notFound().build();
        }
    }

    @PostMapping("/{msisdn}/activate")
    public ResponseEntity<Void> activateSubscriber(@PathVariable String msisdn) {
        service.activateSubscriber(msisdn);
        return ResponseEntity.ok().build();
    }

    @PostMapping("/{msisdn}/suspend")
    public ResponseEntity<Void> suspendSubscriber(@PathVariable String msisdn) {
        service.suspendSubscriber(msisdn);
        return ResponseEntity.ok().build();
    }

    @PostMapping("/{msisdn}/terminate")
    public ResponseEntity<Void> terminateSubscriber(@PathVariable String msisdn) {
        service.terminateSubscriber(msisdn);
        return ResponseEntity.ok().build();
    }

    @GetMapping("/billing-day/{day}")
    public ResponseEntity<List<Subscriber>> getSubscribersByBillingDay(@PathVariable Integer day) {
        return ResponseEntity.ok(service.getSubscribersForBilling(day));
    }
}
