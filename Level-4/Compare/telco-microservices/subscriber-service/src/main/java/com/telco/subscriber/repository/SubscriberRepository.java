package com.telco.subscriber.repository;

import com.telco.subscriber.model.Subscriber;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface SubscriberRepository extends JpaRepository<Subscriber, String> {
    
    Optional<Subscriber> findByAccountNum(String accountNum);
    
    List<Subscriber> findByStatusCode(String statusCode);
    
    List<Subscriber> findByPlanCode(String planCode);
    
    @Query("SELECT s FROM Subscriber s WHERE s.statusCode = 'AC' AND s.billingDay = ?1")
    List<Subscriber> findActiveSubscribersByBillingDay(Integer billingDay);
}
