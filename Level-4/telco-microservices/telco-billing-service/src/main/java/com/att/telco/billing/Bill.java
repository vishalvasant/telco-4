package com.att.telco.billing;

import jakarta.persistence.*;
import java.math.BigDecimal;
import java.time.LocalDate;

@Entity
@Table(name = "bills", indexes = @Index(columnList = "msisdn,status"))
public class Bill {
    @Id
    @Column(length = 12)
    private String billId;
    @Column(length = 15, nullable = false)
    private String msisdn;
    @Column(length = 10)
    private String accountNum;
    private LocalDate periodStart;
    private LocalDate periodEnd;
    private LocalDate issueDate;
    private LocalDate dueDate;
    @Column(length = 2)
    private String status = "OP";
    private BigDecimal baseCharge = BigDecimal.ZERO;
    private BigDecimal voiceCharge = BigDecimal.ZERO;
    private BigDecimal dataCharge = BigDecimal.ZERO;
    private BigDecimal smsCharge = BigDecimal.ZERO;
    private BigDecimal discount = BigDecimal.ZERO;
    private BigDecimal tax = BigDecimal.ZERO;
    private BigDecimal totalAmount = BigDecimal.ZERO;
    private BigDecimal amountPaid = BigDecimal.ZERO;
    private BigDecimal amountDue = BigDecimal.ZERO;
    @Column(length = 8)
    private String planCode;
    private int cdrCount;
    private Long ratedUsageId;

    public String getBillId() { return billId; }
    public void setBillId(String billId) { this.billId = billId; }
    public String getMsisdn() { return msisdn; }
    public void setMsisdn(String msisdn) { this.msisdn = msisdn; }
    public String getAccountNum() { return accountNum; }
    public void setAccountNum(String accountNum) { this.accountNum = accountNum; }
    public LocalDate getPeriodStart() { return periodStart; }
    public void setPeriodStart(LocalDate periodStart) { this.periodStart = periodStart; }
    public LocalDate getPeriodEnd() { return periodEnd; }
    public void setPeriodEnd(LocalDate periodEnd) { this.periodEnd = periodEnd; }
    public LocalDate getIssueDate() { return issueDate; }
    public void setIssueDate(LocalDate issueDate) { this.issueDate = issueDate; }
    public LocalDate getDueDate() { return dueDate; }
    public void setDueDate(LocalDate dueDate) { this.dueDate = dueDate; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public BigDecimal getBaseCharge() { return baseCharge; }
    public void setBaseCharge(BigDecimal baseCharge) { this.baseCharge = baseCharge; }
    public BigDecimal getVoiceCharge() { return voiceCharge; }
    public void setVoiceCharge(BigDecimal voiceCharge) { this.voiceCharge = voiceCharge; }
    public BigDecimal getDataCharge() { return dataCharge; }
    public void setDataCharge(BigDecimal dataCharge) { this.dataCharge = dataCharge; }
    public BigDecimal getSmsCharge() { return smsCharge; }
    public void setSmsCharge(BigDecimal smsCharge) { this.smsCharge = smsCharge; }
    public BigDecimal getDiscount() { return discount; }
    public void setDiscount(BigDecimal discount) { this.discount = discount; }
    public BigDecimal getTax() { return tax; }
    public void setTax(BigDecimal tax) { this.tax = tax; }
    public BigDecimal getTotalAmount() { return totalAmount; }
    public void setTotalAmount(BigDecimal totalAmount) { this.totalAmount = totalAmount; }
    public BigDecimal getAmountPaid() { return amountPaid; }
    public void setAmountPaid(BigDecimal amountPaid) { this.amountPaid = amountPaid; }
    public BigDecimal getAmountDue() { return amountDue; }
    public void setAmountDue(BigDecimal amountDue) { this.amountDue = amountDue; }
    public String getPlanCode() { return planCode; }
    public void setPlanCode(String planCode) { this.planCode = planCode; }
    public int getCdrCount() { return cdrCount; }
    public void setCdrCount(int cdrCount) { this.cdrCount = cdrCount; }
    public Long getRatedUsageId() { return ratedUsageId; }
    public void setRatedUsageId(Long ratedUsageId) { this.ratedUsageId = ratedUsageId; }
}
