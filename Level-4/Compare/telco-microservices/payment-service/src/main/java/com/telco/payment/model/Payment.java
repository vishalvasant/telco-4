package com.telco.payment.model;

import jakarta.persistence.*;
import jakarta.validation.constraints.*;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * Payment entity - migrated from TELPAY01.cbl and DCLPAYS copybook
 */
@Entity
@Table(name = "payments", indexes = {
    @Index(name = "idx_payment_msisdn", columnList = "msisdn"),
    @Index(name = "idx_payment_bill_id", columnList = "billId")
})
@Data
@NoArgsConstructor
@AllArgsConstructor
public class Payment {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long paymentId;

    @Column(name = "bill_id", length = 12, nullable = false)
    @NotBlank
    private String billId;

    @Column(name = "msisdn", length = 15, nullable = false)
    @NotBlank
    private String msisdn;

    @Column(name = "account_num", length = 10, nullable = false)
    @NotBlank
    private String accountNum;

    @Column(name = "payment_amount", precision = 9, scale = 2, nullable = false)
    @DecimalMin("0.01")
    private BigDecimal paymentAmount;

    @Column(name = "payment_method", length = 10, nullable = false)
    @Pattern(regexp = "CASH|CHECK|CC|ACH|ONLINE")
    private String paymentMethod;

    @Column(name = "payment_ref", length = 20)
    private String paymentRef;

    @Column(name = "payment_date")
    private LocalDateTime paymentDate;

    @Column(name = "status", length = 10)
    @Pattern(regexp = "PENDING|SUCCESS|FAILED|REVERSED")
    private String status = "PENDING";

    @PrePersist
    protected void onCreate() {
        paymentDate = LocalDateTime.now();
    }
}
