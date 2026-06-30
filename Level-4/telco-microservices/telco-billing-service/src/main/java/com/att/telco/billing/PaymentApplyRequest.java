package com.att.telco.billing;

import java.math.BigDecimal;

public record PaymentApplyRequest(BigDecimal amount) {}
