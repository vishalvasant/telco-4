package com.att.telco.payment;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.time.LocalDate;
import java.util.List;

@Service
public class DisputeService {
    private final DisputeRepository disputes;

    public DisputeService(DisputeRepository disputes) {
        this.disputes = disputes;
    }

    @Transactional
    public Dispute openDispute(DisputeRequest req) {
        Dispute d = new Dispute();
        d.setBillId(req.billId());
        d.setMsisdn(req.msisdn());
        d.setReason(req.reason());
        d.setDisputedAmount(req.disputedAmount());
        d.setStatus("OP");
        d.setOpenedDate(LocalDate.now());
        return disputes.save(d);
    }

    public List<Dispute> listDisputes() {
        return disputes.findAllByOrderByOpenedDateDesc();
    }

    public List<Dispute> listByMsisdn(String msisdn) {
        return disputes.findByMsisdnOrderByOpenedDateDesc(msisdn);
    }
}
