package com.telco.billing.model;

import jakarta.persistence.*;
import jakarta.validation.constraints.*;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;

/**
 * Bill entity - migrated from BILLREC.cpy copybook
 * Original: COBOL VSAM KSDS + DB2 table
 * Target: PostgreSQL table with JPA mapping
 * 
 * Corresponds to TELBIL01.cbl bill generation logic
 */
@Entity
@Table(name = "bills", indexes = {
    @Index(name = "idx_bill_msisdn", columnList = "msisdn"),
    @Index(name = "idx_bill_status", columnList = "statusCode"),
    @Index(name = "idx_bill_period", columnList = "periodStart,periodEnd")
})
@Data
@NoArgsConstructor
@AllArgsConstructor
public class Bill {

    @Id
    @Column(name = "bill_id", length = 12, nullable = false)
    private String billId;

    @Column(name = "msisdn", length = 15, nullable = false)
    @NotBlank
    private String msisdn;

    @Column(name = "account_num", length = 10, nullable = false)
    @NotBlank
    private String accountNum;

    @Column(name = "period_start", nullable = false)
    private LocalDate periodStart;

    @Column(name = "period_end", nullable = false)
    private LocalDate periodEnd;

    @Column(name = "issue_date", nullable = false)
    private LocalDate issueDate;

    @Column(name = "due_date", nullable = false)
    private LocalDate dueDate;

    @Column(name = "status_code", length = 2, nullable = false)
    @Pattern(regexp = "OP|PD|PT|OD|DS|WO")
    private String statusCode = "OP"; // OP=Open, PD=Paid, PT=Partial, OD=Overdue, DS=Disputed, WO=WriteOff

    // Charges breakdown (from TELRAT01.cbl rating logic)
    @Column(name = "base_charge", precision = 9, scale = 2)
    private BigDecimal baseCharge = BigDecimal.ZERO;

    @Column(name = "voice_charge", precision = 9, scale = 2)
    private BigDecimal voiceCharge = BigDecimal.ZERO;

    @Column(name = "data_charge", precision = 9, scale = 2)
    private BigDecimal dataCharge = BigDecimal.ZERO;

    @Column(name = "sms_charge", precision = 7, scale = 2)
    private BigDecimal smsCharge = BigDecimal.ZERO;

    @Column(name = "roaming_charge", precision = 9, scale = 2)
    private BigDecimal roamingCharge = BigDecimal.ZERO;

    @Column(name = "overage_charge", precision = 9, scale = 2)
    private BigDecimal overageCharge = BigDecimal.ZERO;

    // From TELDSC01.cbl discount calculation
    @Column(name = "discount_amt", precision = 9, scale = 2)
    private BigDecimal discountAmt = BigDecimal.ZERO;

    // From TELTAX01.cbl tax calculation
    @Column(name = "tax_amount", precision = 7, scale = 2)
    private BigDecimal taxAmount = BigDecimal.ZERO;

    @Column(name = "total_amount", precision = 9, scale = 2)
    private BigDecimal totalAmount = BigDecimal.ZERO;

    @Column(name = "amount_paid", precision = 9, scale = 2)
    private BigDecimal amountPaid = BigDecimal.ZERO;

    @Column(name = "amount_due", precision = 9, scale = 2)
    private BigDecimal amountDue = BigDecimal.ZERO;

    @Column(name = "cdr_count")
    private Integer cdrCount = 0;

    @Column(name = "plan_code", length = 8)
    private String planCode;

    @Column(name = "created_at")
    private LocalDateTime createdAt;

    @PrePersist
    protected void onCreate() {
        createdAt = LocalDateTime.now();
        if (issueDate == null) {
            issueDate = LocalDate.now();
        }
        if (dueDate == null) {
            dueDate = issueDate.plusDays(30);
        }
    }
}
