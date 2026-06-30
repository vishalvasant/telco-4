package com.att.telco.rating;

import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface RatedUsageRepository extends JpaRepository<RatedUsage, Long> {
    List<RatedUsage> findByBilledFlagOrderByMsisdnAsc(String billedFlag);
    List<RatedUsage> findAllByOrderByMsisdnAscPeriodStartAsc();
}
