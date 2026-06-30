package com.telco.subscriber.model;

import jakarta.persistence.*;
import jakarta.validation.constraints.*;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;

/**
 * Subscriber entity - migrated from SUBRECRD.cpy copybook
 * Original: COBOL VSAM KSDS with MSISDN as key
 * Target: PostgreSQL table with JPA mapping
 */
@Entity
@Table(name = "subscribers", indexes = {
    @Index(name = "idx_account_num", columnList = "accountNum"),
    @Index(name = "idx_status", columnList = "statusCode"),
    @Index(name = "idx_plan_code", columnList = "planCode")
})
@Data
@NoArgsConstructor
@AllArgsConstructor
public class Subscriber {

    @Id
    @Column(name = "msisdn", length = 15, nullable = false)
    @Pattern(regexp = "^[1-9][0-9]{10,14}$")
    private String msisdn;

    @Column(name = "account_num", length = 10, nullable = false)
    @NotBlank
    private String accountNum;

    @Column(name = "last_name", length = 25, nullable = false)
    @NotBlank
    private String lastName;

    @Column(name = "first_name", length = 20, nullable = false)
    @NotBlank
    private String firstName;

    @Column(name = "street", length = 40)
    private String street;

    @Column(name = "city", length = 20)
    private String city;

    @Column(name = "state", length = 2)
    private String state;

    @Column(name = "zip", length = 10)
    private String zip;

    @Column(name = "plan_code", length = 8, nullable = false)
    @NotBlank
    private String planCode;

    @Column(name = "status_code", length = 2, nullable = false)
    @Pattern(regexp = "AC|SU|TR|PE")
    private String statusCode = "PE"; // AC=Active, SU=Suspended, TR=Terminated, PE=Pending

    @Column(name = "activation_date", nullable = false)
    private LocalDate activationDate;

    @Column(name = "expiry_date")
    private LocalDate expiryDate;

    @Column(name = "credit_limit", precision = 9, scale = 2)
    @DecimalMin("0.0")
    private BigDecimal creditLimit = BigDecimal.ZERO;

    @Column(name = "current_balance", precision = 9, scale = 2)
    private BigDecimal currentBalance = BigDecimal.ZERO;

    @Column(name = "billing_day")
    @Min(1) @Max(28)
    private Integer billingDay = 1;

    @Column(name = "tax_exempt_flag", length = 1)
    private String taxExemptFlag = "N"; // Y/N

    @Column(name = "roaming_enabled", length = 1)
    private String roamingEnabled = "Y"; // Y/N

    @Column(name = "data_allowance_mb")
    @Min(0)
    private Integer dataAllowanceMb = 0;

    @Column(name = "data_used_mb")
    @Min(0)
    private Integer dataUsedMb = 0;

    @Column(name = "voice_minutes_allow")
    @Min(0)
    private Integer voiceMinutesAllow = 0;

    @Column(name = "voice_minutes_used")
    @Min(0)
    private Integer voiceMinutesUsed = 0;

    @Column(name = "sms_allowance")
    @Min(0)
    private Integer smsAllowance = 0;

    @Column(name = "sms_used")
    @Min(0)
    private Integer smsUsed = 0;

    @Column(name = "last_updated")
    private LocalDateTime lastUpdated;

    @Column(name = "record_version")
    private Integer recordVersion = 1;

    @PrePersist
    @PreUpdate
    protected void onUpdate() {
        lastUpdated = LocalDateTime.now();
    }
}
