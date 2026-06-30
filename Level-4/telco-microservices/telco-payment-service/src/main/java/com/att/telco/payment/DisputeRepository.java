package com.att.telco.payment;

import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface DisputeRepository extends JpaRepository<Dispute, Long> {
    List<Dispute> findByMsisdnOrderByOpenedDateDesc(String msisdn);
    List<Dispute> findAllByOrderByOpenedDateDesc();
}
