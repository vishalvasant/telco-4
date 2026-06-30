package com.att.telco.subscriber;

import jakarta.persistence.*;
import java.math.BigDecimal;
import java.time.LocalDate;

@Entity
@Table(name = "subscribers")
public class Subscriber {
    @Id
    @Column(length = 15)
    private String msisdn;
    @Column(length = 10, nullable = false)
    private String accountNum;
    @Column(length = 25, nullable = false)
    private String lastName;
    @Column(length = 20, nullable = false)
    private String firstName;
    @Column(length = 8, nullable = false)
    private String planCode;
    @Column(length = 2, nullable = false)
    private String statusCode = "AC";
    private LocalDate activationDate;
    private BigDecimal creditLimit = BigDecimal.ZERO;
    private BigDecimal currentBalance = BigDecimal.ZERO;
    private int billingDay = 1;
    @Column(length = 1)
    private String taxExemptFlag = "N";

    public String getMsisdn() { return msisdn; }
    public void setMsisdn(String msisdn) { this.msisdn = msisdn; }
    public String getAccountNum() { return accountNum; }
    public void setAccountNum(String accountNum) { this.accountNum = accountNum; }
    public String getLastName() { return lastName; }
    public void setLastName(String lastName) { this.lastName = lastName; }
    public String getFirstName() { return firstName; }
    public void setFirstName(String firstName) { this.firstName = firstName; }
    public String getPlanCode() { return planCode; }
    public void setPlanCode(String planCode) { this.planCode = planCode; }
    public String getStatusCode() { return statusCode; }
    public void setStatusCode(String statusCode) { this.statusCode = statusCode; }
    public LocalDate getActivationDate() { return activationDate; }
    public void setActivationDate(LocalDate activationDate) { this.activationDate = activationDate; }
    public BigDecimal getCreditLimit() { return creditLimit; }
    public void setCreditLimit(BigDecimal creditLimit) { this.creditLimit = creditLimit; }
    public BigDecimal getCurrentBalance() { return currentBalance; }
    public void setCurrentBalance(BigDecimal currentBalance) { this.currentBalance = currentBalance; }
    public int getBillingDay() { return billingDay; }
    public void setBillingDay(int billingDay) { this.billingDay = billingDay; }
    public String getTaxExemptFlag() { return taxExemptFlag; }
    public void setTaxExemptFlag(String taxExemptFlag) { this.taxExemptFlag = taxExemptFlag; }
}
