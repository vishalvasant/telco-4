package com.att.telco.subscriber;

import jakarta.persistence.*;
import java.math.BigDecimal;
import java.time.LocalDate;

@Entity
@Table(name = "rate_plans")
public class RatePlan {
    @Id
    @Column(length = 8)
    private String planCode;
    @Column(length = 40, nullable = false)
    private String planDesc;
    private BigDecimal monthlyFee;
    private BigDecimal voiceLocalRate;
    private int voiceInclMins;
    private int dataInclMb;
    private BigDecimal dataOverageRate;
    private int smsIncluded;
    private BigDecimal discountPct;
    @Column(length = 4)
    private String taxCode = "STD ";
    private LocalDate effectiveDate;
    @Column(length = 2)
    private String statusCode = "AC";

    public String getPlanCode() { return planCode; }
    public void setPlanCode(String planCode) { this.planCode = planCode; }
    public String getPlanDesc() { return planDesc; }
    public void setPlanDesc(String planDesc) { this.planDesc = planDesc; }
    public BigDecimal getMonthlyFee() { return monthlyFee; }
    public void setMonthlyFee(BigDecimal monthlyFee) { this.monthlyFee = monthlyFee; }
    public BigDecimal getVoiceLocalRate() { return voiceLocalRate; }
    public void setVoiceLocalRate(BigDecimal voiceLocalRate) { this.voiceLocalRate = voiceLocalRate; }
    public int getVoiceInclMins() { return voiceInclMins; }
    public void setVoiceInclMins(int voiceInclMins) { this.voiceInclMins = voiceInclMins; }
    public int getDataInclMb() { return dataInclMb; }
    public void setDataInclMb(int dataInclMb) { this.dataInclMb = dataInclMb; }
    public BigDecimal getDataOverageRate() { return dataOverageRate; }
    public void setDataOverageRate(BigDecimal dataOverageRate) { this.dataOverageRate = dataOverageRate; }
    public int getSmsIncluded() { return smsIncluded; }
    public void setSmsIncluded(int smsIncluded) { this.smsIncluded = smsIncluded; }
    public BigDecimal getDiscountPct() { return discountPct; }
    public void setDiscountPct(BigDecimal discountPct) { this.discountPct = discountPct; }
    public String getTaxCode() { return taxCode; }
    public void setTaxCode(String taxCode) { this.taxCode = taxCode; }
    public String getStatusCode() { return statusCode; }
    public void setStatusCode(String statusCode) { this.statusCode = statusCode; }
    public LocalDate getEffectiveDate() { return effectiveDate; }
    public void setEffectiveDate(LocalDate effectiveDate) { this.effectiveDate = effectiveDate; }
}
