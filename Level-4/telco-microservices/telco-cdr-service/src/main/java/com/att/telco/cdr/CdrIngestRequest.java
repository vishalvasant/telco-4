package com.att.telco.cdr;

import java.time.LocalDate;
import java.util.List;

public record CdrIngestRequest(String batchId, List<CdrInput> records) {
    public record CdrInput(Long seqNum, String msisdn, String typeCode, LocalDate startDate,
                           Integer durationSecs, Integer dataVolumeKb, Integer smsCount) {}
}
