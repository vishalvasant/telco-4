package com.telco.rateplan.model;

import jakarta.persistence.*;
import jakarta.validation.constraints.*;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDate;

/**
 * Rate Plan entity - migrated from PLANREC copybook and DB2 RATE_PLANS table
 */
@Entity
@Table(name = "rate_plans")
@Data
@NoArgsConstructor
@AllArgsConstructor
public class RatePlan {

    @Id
    @Column(name = "plan_code", length = 8, nullable = false)
    private String planCode;

    @Column(name = "plan_desc", length = 40, nullable = false)
    @NotBlank
    private String planDesc;

    @Column(name = "monthly_fee", precision = 7, scale = 2, nullable = false)
    @DecimalMin("0.0")
    private BigDecimal monthlyFee;

    @Column(name = "voice_local_rate", precision = 5, scale = 4)
    private BigDecimal voiceLocalRate;

    @Column(name = "voice_ld_rate", precision = 5, scale = 4)
    private BigDecimal voiceLdRate;

    @Column(name = "voice_intl_rate", precision = 5, scale = 4)
    private BigDecimal voiceIntlRate;

    @Column(name = "voice_incl_mins")
    private Integer voiceInclMins = 0;

    @Column(name = "data_incl_mb")
    private Integer dataInclMb = 0;

    @Column(name = "data_overage_rate", precision = 7, scale = 5)
    private BigDecimal dataOverageRate;

    @Column(name = "sms_included")
    private Integer smsIncluded = 0;

    @Column(name = "discount_pct", precision = 5, scale = 2)
    private BigDecimal discountPct = BigDecimal.ZERO;

    @Column(name = "effective_date")
    private LocalDate effectiveDate;

    @Column(name = "status_code", length = 2)
    @Pattern(regexp = "AC|IN")
    private String statusCode = "AC"; // AC=Active, IN=Inactive
}
