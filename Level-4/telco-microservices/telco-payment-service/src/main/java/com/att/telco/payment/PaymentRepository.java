package com.att.telco.payment;

import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface PaymentRepository extends JpaRepository<Payment, String> {
    List<Payment> findByMsisdnOrderByPayDateDesc(String msisdn);
    List<Payment> findAllByOrderByPayDateDesc();
}
