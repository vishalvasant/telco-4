package com.telco.subscriber.service;

import com.telco.subscriber.model.Subscriber;
import com.telco.subscriber.repository.SubscriberRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

/**
 * Subscriber Service - Business logic migrated from TELCICS1.cbl and related batch programs
 */
@Service
@RequiredArgsConstructor
public class SubscriberService {

    private final SubscriberRepository repository;

    @Transactional(readOnly = true)
    public List<Subscriber> getAllSubscribers() {
        return repository.findAll();
    }

    @Transactional(readOnly = true)
    public Optional<Subscriber> getSubscriberByMsisdn(String msisdn) {
        return repository.findById(msisdn);
    }

    @Transactional(readOnly = true)
    public Optional<Subscriber> getSubscriberByAccountNum(String accountNum) {
        return repository.findByAccountNum(accountNum);
    }

    @Transactional
    public Subscriber createSubscriber(Subscriber subscriber) {
        if (subscriber.getActivationDate() == null) {
            subscriber.setActivationDate(LocalDate.now());
        }
        subscriber.setStatusCode("PE"); // Pending until activated
        return repository.save(subscriber);
    }

    @Transactional
    public Subscriber updateSubscriber(String msisdn, Subscriber updatedSubscriber) {
        return repository.findById(msisdn)
            .map(existing -> {
                existing.setLastName(updatedSubscriber.getLastName());
                existing.setFirstName(updatedSubscriber.getFirstName());
                existing.setStreet(updatedSubscriber.getStreet());
                existing.setCity(updatedSubscriber.getCity());
                existing.setState(updatedSubscriber.getState());
                existing.setZip(updatedSubscriber.getZip());
                existing.setPlanCode(updatedSubscriber.getPlanCode());
                existing.setCreditLimit(updatedSubscriber.getCreditLimit());
                existing.setBillingDay(updatedSubscriber.getBillingDay());
                existing.setRecordVersion(existing.getRecordVersion() + 1);
                return repository.save(existing);
            })
            .orElseThrow(() -> new RuntimeException("Subscriber not found: " + msisdn));
    }

    @Transactional
    public void activateSubscriber(String msisdn) {
        repository.findById(msisdn)
            .ifPresent(sub -> {
                sub.setStatusCode("AC");
                sub.setActivationDate(LocalDate.now());
                repository.save(sub);
            });
    }

    @Transactional
    public void suspendSubscriber(String msisdn) {
        repository.findById(msisdn)
            .ifPresent(sub -> {
                sub.setStatusCode("SU");
                repository.save(sub);
            });
    }

    @Transactional
    public void terminateSubscriber(String msisdn) {
        repository.findById(msisdn)
            .ifPresent(sub -> {
                sub.setStatusCode("TR");
                sub.setExpiryDate(LocalDate.now());
                repository.save(sub);
            });
    }

    @Transactional(readOnly = true)
    public List<Subscriber> getSubscribersForBilling(Integer billingDay) {
        return repository.findActiveSubscribersByBillingDay(billingDay);
    }
}
