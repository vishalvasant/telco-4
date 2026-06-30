package com.att.telco.cdr;

import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.Optional;

public interface CdrRecordRepository extends JpaRepository<CdrRecord, Long> {
    List<CdrRecord> findByRatedFlagOrderByMsisdnAscStartDateAsc(String ratedFlag);
    long countByRatedFlag(String ratedFlag);
    Optional<CdrRecord> findBySeqNum(Long seqNum);
}
