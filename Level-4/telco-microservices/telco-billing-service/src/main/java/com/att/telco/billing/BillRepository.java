package com.att.telco.billing;

import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.Optional;

public interface BillRepository extends JpaRepository<Bill, String> {
    List<Bill> findAllByOrderByIssueDateDesc();
    List<Bill> findByStatus(String status);
    Optional<Bill> findByRatedUsageId(Long ratedUsageId);
}
