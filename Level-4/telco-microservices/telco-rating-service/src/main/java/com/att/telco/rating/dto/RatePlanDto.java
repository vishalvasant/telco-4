package com.att.telco.rating.dto;

import java.math.BigDecimal;
import java.time.LocalDate;

public record RatePlanDto(String planCode, String planDesc, BigDecimal monthlyFee,
                          BigDecimal voiceLocalRate, int voiceInclMins, int dataInclMb,
                          BigDecimal dataOverageRate, int smsIncluded, BigDecimal discountPct,
                          String taxCode, String statusCode, LocalDate effectiveDate) {}
