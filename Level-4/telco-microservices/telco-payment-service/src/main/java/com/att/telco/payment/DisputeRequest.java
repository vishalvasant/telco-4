package com.att.telco.payment;

import java.math.BigDecimal;

public record DisputeRequest(String billId, String msisdn, String reason, BigDecimal disputedAmount) {}
