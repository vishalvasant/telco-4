package com.att.telco.payment;

import jakarta.persistence.*;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalTime;

@Entity
@Table(name = "payments")
public class Payment {
    @Id
    @Column(length = 12)
    private String payId;
    @Column(length = 12, nullable = false)
    private String billId;
    @Column(length = 15, nullable = false)
    private String msisdn;
    private BigDecimal amount;
    @Column(length = 2)
    private String method = "CC";
    private LocalDate payDate;
    private LocalTime payTime;
    @Column(length = 16)
    private String reference;
    @Column(length = 2)
    private String status = "OK";

    public String getPayId() { return payId; }
    public void setPayId(String payId) { this.payId = payId; }
    public String getBillId() { return billId; }
    public void setBillId(String billId) { this.billId = billId; }
    public String getMsisdn() { return msisdn; }
    public void setMsisdn(String msisdn) { this.msisdn = msisdn; }
    public BigDecimal getAmount() { return amount; }
    public void setAmount(BigDecimal amount) { this.amount = amount; }
    public String getMethod() { return method; }
    public void setMethod(String method) { this.method = method; }
    public LocalDate getPayDate() { return payDate; }
    public void setPayDate(LocalDate payDate) { this.payDate = payDate; }
    public LocalTime getPayTime() { return payTime; }
    public void setPayTime(LocalTime payTime) { this.payTime = payTime; }
    public String getReference() { return reference; }
    public void setReference(String reference) { this.reference = reference; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
}
