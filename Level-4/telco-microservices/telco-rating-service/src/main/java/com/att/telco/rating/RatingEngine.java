package com.att.telco.rating;

import com.att.telco.rating.dto.RatePlanDto;
import com.att.telco.rating.dto.SubscriberDto;
import org.springframework.stereotype.Component;
import java.math.BigDecimal;
import java.math.RoundingMode;

/**
 * Port of TELRAT01 (rate engine), TELDSC01 (discount), TELTAX01 (tax) logic.
 */
@Component
public class RatingEngine {
    private static final BigDecimal FEDERAL_RATE = new BigDecimal("0.0525");
    private static final BigDecimal STATE_RATE = new BigDecimal("0.0400");
    private static final BigDecimal LOCAL_RATE = new BigDecimal("0.0125");
    private static final BigDecimal USF_RATE = new BigDecimal("0.0185");
    private static final BigDecimal E911_FLAT = new BigDecimal("0.75");
    private static final BigDecimal SMS_RATE = new BigDecimal("0.05");
    private static final BigDecimal BUNDLE_BONUS_PCT = new BigDecimal("5.00");
    private static final String ENT_UNLT = "ENT-UNLT";
    private static final String BASIC_PLAN = "BASIC-00";

    public RatedUsage rate(String msisdn, UsageAggregate agg, SubscriberDto subscriber, RatePlanDto plan) {
        if (plan == null) {
            plan = fallbackPlan();
        }
        RatedUsage rated = new RatedUsage();
        rated.setMsisdn(msisdn);
        rated.setPlanCode(plan.planCode());
        rated.setPeriodStart(agg.periodStart());
        rated.setPeriodEnd(agg.periodEnd());
        rated.setCdrCount(agg.cdrCount());
        rated.setVoiceMins(agg.voiceMins());
        rated.setDataMb(agg.dataMb());
        rated.setSmsCount(agg.smsCount());
        rated.setBaseCharge(scale(plan.monthlyFee()));

        if (ENT_UNLT.equals(plan.planCode())) {
            rated.setVoiceCharge(BigDecimal.ZERO);
            rated.setDataCharge(BigDecimal.ZERO);
            rated.setSmsCharge(BigDecimal.ZERO);
        } else {
            rated.setVoiceCharge(calcVoiceOverage(agg.voiceMins(), plan));
            rated.setDataCharge(calcDataOverage(agg.dataMb(), plan));
            rated.setSmsCharge(calcSmsOverage(agg.smsCount(), plan));
        }

        BigDecimal subtotal = rated.getBaseCharge()
                .add(rated.getVoiceCharge())
                .add(rated.getDataCharge())
                .add(rated.getSmsCharge());
        rated.setSubtotal(scale(subtotal));

        applyDiscount(rated, plan);
        applyTax(rated, plan, subscriber);
        return rated;
    }

    private void applyDiscount(RatedUsage rated, RatePlanDto plan) {
        BigDecimal discPct = plan.discountPct() != null ? plan.discountPct() : BigDecimal.ZERO;
        if (rated.getVoiceCharge().compareTo(BigDecimal.ZERO) > 0
                && rated.getDataCharge().compareTo(BigDecimal.ZERO) > 0
                && rated.getSmsCharge().compareTo(BigDecimal.ZERO) > 0) {
            discPct = discPct.add(BUNDLE_BONUS_PCT);
        }
        BigDecimal discount = rated.getSubtotal()
                .multiply(discPct)
                .divide(new BigDecimal("100"), 4, RoundingMode.HALF_UP);
        rated.setDiscount(scale(discount));
    }

    private void applyTax(RatedUsage rated, RatePlanDto plan, SubscriberDto subscriber) {
        BigDecimal taxable = rated.getSubtotal().subtract(rated.getDiscount());
        String taxCode = resolveTaxCode(plan, subscriber);

        BigDecimal tax = switch (taxCode) {
            case "EXM" -> BigDecimal.ZERO;
            case "RED" -> scale(taxable.multiply(FEDERAL_RATE).multiply(new BigDecimal("0.5")));
            default -> scale(taxable.multiply(FEDERAL_RATE)
                    .add(taxable.multiply(STATE_RATE))
                    .add(taxable.multiply(LOCAL_RATE))
                    .add(taxable.multiply(USF_RATE))
                    .add(E911_FLAT));
        };
        rated.setTax(tax);
        rated.setTotal(scale(taxable.add(tax)));
    }

    private String resolveTaxCode(RatePlanDto plan, SubscriberDto subscriber) {
        if (subscriber != null && "Y".equalsIgnoreCase(subscriber.taxExemptFlag())) {
            return "EXM";
        }
        String code = plan.taxCode() != null ? plan.taxCode().trim() : "STD";
        if (code.startsWith("EXM")) return "EXM";
        if (code.startsWith("RED")) return "RED";
        return "STD";
    }

    private BigDecimal calcVoiceOverage(int voiceMins, RatePlanDto plan) {
        int overage = Math.max(0, voiceMins - plan.voiceInclMins());
        if (overage == 0) return BigDecimal.ZERO;
        return scale(plan.voiceLocalRate().multiply(BigDecimal.valueOf(overage)));
    }

    private BigDecimal calcDataOverage(int dataMb, RatePlanDto plan) {
        int overage = Math.max(0, dataMb - plan.dataInclMb());
        if (overage == 0) return BigDecimal.ZERO;
        return scale(plan.dataOverageRate().multiply(BigDecimal.valueOf(overage)));
    }

    private BigDecimal calcSmsOverage(int smsCount, RatePlanDto plan) {
        int overage = Math.max(0, smsCount - plan.smsIncluded());
        if (overage == 0) return BigDecimal.ZERO;
        return scale(SMS_RATE.multiply(BigDecimal.valueOf(overage)));
    }

    private RatePlanDto fallbackPlan() {
        return new RatePlanDto(BASIC_PLAN, "Basic Plan", new BigDecimal("9.99"),
                new BigDecimal("0.0500"), 0, 0, new BigDecimal("0.01000"), 50,
                BigDecimal.ZERO, "STD ", "AC", null);
    }

    private BigDecimal scale(BigDecimal value) {
        return value.setScale(2, RoundingMode.HALF_UP);
    }

    public record UsageAggregate(int voiceMins, int dataMb, int smsCount, int cdrCount,
                                 java.time.LocalDate periodStart, java.time.LocalDate periodEnd) {}
}
