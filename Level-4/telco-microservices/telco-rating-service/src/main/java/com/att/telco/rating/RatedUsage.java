package com.att.telco.rating;

import jakarta.persistence.*;
import java.math.BigDecimal;
import java.time.LocalDate;

@Entity
@Table(name = "rated_usage", indexes = @Index(columnList = "msisdn,billedFlag"))
public class RatedUsage {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    @Column(length = 15, nullable = false)
    private String msisdn;
    @Column(length = 8)
    private String planCode;
    private BigDecimal baseCharge = BigDecimal.ZERO;
    private BigDecimal voiceCharge = BigDecimal.ZERO;
    private BigDecimal dataCharge = BigDecimal.ZERO;
    private BigDecimal smsCharge = BigDecimal.ZERO;
    private BigDecimal subtotal = BigDecimal.ZERO;
    private BigDecimal discount = BigDecimal.ZERO;
    private BigDecimal tax = BigDecimal.ZERO;
    private BigDecimal total = BigDecimal.ZERO;
    private LocalDate periodStart;
    private LocalDate periodEnd;
    private int cdrCount;
    private int voiceMins;
    private int dataMb;
    private int smsCount;
    @Column(length = 1)
    private String billedFlag = "N";

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }
    public String getMsisdn() { return msisdn; }
    public void setMsisdn(String msisdn) { this.msisdn = msisdn; }
    public String getPlanCode() { return planCode; }
    public void setPlanCode(String planCode) { this.planCode = planCode; }
    public BigDecimal getBaseCharge() { return baseCharge; }
    public void setBaseCharge(BigDecimal baseCharge) { this.baseCharge = baseCharge; }
    public BigDecimal getVoiceCharge() { return voiceCharge; }
    public void setVoiceCharge(BigDecimal voiceCharge) { this.voiceCharge = voiceCharge; }
    public BigDecimal getDataCharge() { return dataCharge; }
    public void setDataCharge(BigDecimal dataCharge) { this.dataCharge = dataCharge; }
    public BigDecimal getSmsCharge() { return smsCharge; }
    public void setSmsCharge(BigDecimal smsCharge) { this.smsCharge = smsCharge; }
    public BigDecimal getSubtotal() { return subtotal; }
    public void setSubtotal(BigDecimal subtotal) { this.subtotal = subtotal; }
    public BigDecimal getDiscount() { return discount; }
    public void setDiscount(BigDecimal discount) { this.discount = discount; }
    public BigDecimal getTax() { return tax; }
    public void setTax(BigDecimal tax) { this.tax = tax; }
    public BigDecimal getTotal() { return total; }
    public void setTotal(BigDecimal total) { this.total = total; }
    public LocalDate getPeriodStart() { return periodStart; }
    public void setPeriodStart(LocalDate periodStart) { this.periodStart = periodStart; }
    public LocalDate getPeriodEnd() { return periodEnd; }
    public void setPeriodEnd(LocalDate periodEnd) { this.periodEnd = periodEnd; }
    public int getCdrCount() { return cdrCount; }
    public void setCdrCount(int cdrCount) { this.cdrCount = cdrCount; }
    public int getVoiceMins() { return voiceMins; }
    public void setVoiceMins(int voiceMins) { this.voiceMins = voiceMins; }
    public int getDataMb() { return dataMb; }
    public void setDataMb(int dataMb) { this.dataMb = dataMb; }
    public int getSmsCount() { return smsCount; }
    public void setSmsCount(int smsCount) { this.smsCount = smsCount; }
    public String getBilledFlag() { return billedFlag; }
    public void setBilledFlag(String billedFlag) { this.billedFlag = billedFlag; }
}
