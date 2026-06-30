package com.telco.billing.repository;

import com.telco.billing.model.Bill;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.time.LocalDate;
import java.util.List;

@Repository
public interface BillRepository extends JpaRepository<Bill, String> {
    
    List<Bill> findByMsisdn(String msisdn);
    
    List<Bill> findByAccountNum(String accountNum);
    
    List<Bill> findByStatusCode(String statusCode);
    
    List<Bill> findByMsisdnAndPeriodStartBetween(String msisdn, LocalDate start, LocalDate end);
    
    List<Bill> findByDueDateBeforeAndStatusCode(LocalDate dueDate, String statusCode);
}
