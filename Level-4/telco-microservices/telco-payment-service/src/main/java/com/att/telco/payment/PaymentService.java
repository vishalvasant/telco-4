package com.att.telco.payment;

import com.att.telco.payment.client.BillingClient;
import com.att.telco.payment.client.SubscriberClient;
import com.att.telco.payment.dto.BillDto;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.client.RestClientException;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.List;
import java.util.Map;
import java.util.concurrent.atomic.AtomicLong;

@Service
public class PaymentService {
    private final PaymentRepository payments;
    private final BillingClient billingClient;
    private final SubscriberClient subscriberClient;
    private final AtomicLong paySeq = new AtomicLong(System.currentTimeMillis() % 1_000_000_000_000L);

    public PaymentService(PaymentRepository payments, BillingClient billingClient,
                          SubscriberClient subscriberClient) {
        this.payments = payments;
        this.billingClient = billingClient;
        this.subscriberClient = subscriberClient;
    }

    @Transactional
    public Payment postPayment(PaymentRequest req) {
        if (req.amount() == null || req.amount().compareTo(BigDecimal.ZERO) <= 0) {
            throw new IllegalArgumentException("Payment amount must be positive");
        }

        BillDto bill;
        try {
            bill = billingClient.getBill(req.billId());
        } catch (RestClientException e) {
            throw new IllegalArgumentException("Bill not found: " + req.billId());
        }

        String msisdn = req.msisdn() != null ? req.msisdn() : bill.msisdn();
        billingClient.applyPayment(req.billId(), req.amount());
        subscriberClient.adjustBalance(msisdn, req.amount());

        Payment payment = new Payment();
        payment.setPayId(nextPayId());
        payment.setBillId(req.billId());
        payment.setMsisdn(msisdn);
        payment.setAmount(req.amount());
        payment.setMethod(req.method() != null ? req.method() : "CC");
        payment.setReference(req.reference());
        payment.setPayDate(LocalDate.now());
        payment.setPayTime(LocalTime.now());
        payment.setStatus("OK");
        return payments.save(payment);
    }

    public List<Payment> listPayments() {
        return payments.findAllByOrderByPayDateDesc();
    }

    public List<Payment> listByMsisdn(String msisdn) {
        return payments.findByMsisdnOrderByPayDateDesc(msisdn);
    }

    public Map<String, Object> stats() {
        return Map.of("payments", payments.count());
    }

    private String nextPayId() {
        return String.format("%012d", paySeq.incrementAndGet());
    }
}
