package com.att.telco.payment.dto;

import java.math.BigDecimal;

public record BillDto(String billId, String msisdn, String status,
                      BigDecimal totalAmount, BigDecimal amountDue, BigDecimal amountPaid) {}
