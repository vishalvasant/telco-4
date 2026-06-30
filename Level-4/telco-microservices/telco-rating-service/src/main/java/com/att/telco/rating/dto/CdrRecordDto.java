package com.att.telco.rating.dto;

import java.time.LocalDate;

public record CdrRecordDto(Long id, Long seqNum, String msisdn, String typeCode,
                           LocalDate startDate, String ratedFlag, String batchId,
                           int durationSecs, int dataVolumeKb, int smsCount) {}
