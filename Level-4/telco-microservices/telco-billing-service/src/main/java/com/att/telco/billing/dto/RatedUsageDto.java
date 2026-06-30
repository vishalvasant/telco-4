package com.att.telco.billing.dto;

import java.math.BigDecimal;
import java.time.LocalDate;

public record RatedUsageDto(Long id, String msisdn, String planCode,
                            BigDecimal baseCharge, BigDecimal voiceCharge, BigDecimal dataCharge,
                            BigDecimal smsCharge, BigDecimal subtotal, BigDecimal discount,
                            BigDecimal tax, BigDecimal total, LocalDate periodStart, LocalDate periodEnd,
                            int cdrCount, int voiceMins, int dataMb, int smsCount, String billedFlag) {}
