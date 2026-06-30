package com.att.telco.payment;

import java.math.BigDecimal;

public record PaymentRequest(String billId, String msisdn, BigDecimal amount,
                             String method, String reference) {}
