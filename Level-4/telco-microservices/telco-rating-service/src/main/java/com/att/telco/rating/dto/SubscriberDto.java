package com.att.telco.rating.dto;

import java.math.BigDecimal;
import java.time.LocalDate;

public record SubscriberDto(String msisdn, String accountNum, String lastName, String firstName,
                            String planCode, String statusCode, LocalDate activationDate,
                            BigDecimal creditLimit, BigDecimal currentBalance, int billingDay,
                            String taxExemptFlag) {}
