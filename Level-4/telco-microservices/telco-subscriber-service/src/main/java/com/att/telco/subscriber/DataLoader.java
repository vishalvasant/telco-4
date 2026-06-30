package com.att.telco.subscriber;

import org.springframework.boot.CommandLineRunner;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import java.math.BigDecimal;
import java.time.LocalDate;

@Configuration
public class DataLoader {
    @Bean
    CommandLineRunner seed(SubscriberRepository subs, RatePlanRepository plans) {
        return args -> {
            if (plans.count() > 0) return;
            seedPlans(plans);
            seedSubscribers(subs);
        };
    }

    private void seedPlans(RatePlanRepository plans) {
        plans.save(plan("BASIC-00", "Basic Plan", "9.99", "0.0500", 0, 0, "0.01000", 50, "0.00", "STD "));
        plans.save(plan("SILV-100", "Silver Plan", "29.99", "0.0300", 100, 1024, "0.00500", 200, "5.00", "STD "));
        plans.save(plan("GOLD-200", "Gold Plan", "49.99", "0.0200", 200, 5120, "0.00300", 500, "10.00", "STD "));
        plans.save(plan("PLAT-500", "Platinum Plan", "89.99", "0.0100", 500, 20480, "0.00200", 2000, "15.00", "RED "));
        plans.save(plan("ENT-UNLT", "Enterprise Unlimited", "149.99", "0.0000", 99999, 999999, "0.00000", 99999, "20.00", "RED "));
    }

    private RatePlan plan(String code, String desc, String fee, String voiceRate, int voiceIncl,
                          int dataIncl, String dataOver, int sms, String disc, String tax) {
        RatePlan p = new RatePlan();
        p.setPlanCode(code);
        p.setPlanDesc(desc);
        p.setMonthlyFee(new BigDecimal(fee));
        p.setVoiceLocalRate(new BigDecimal(voiceRate));
        p.setVoiceInclMins(voiceIncl);
        p.setDataInclMb(dataIncl);
        p.setDataOverageRate(new BigDecimal(dataOver));
        p.setSmsIncluded(sms);
        p.setDiscountPct(new BigDecimal(disc));
        p.setTaxCode(tax);
        p.setEffectiveDate(LocalDate.of(2010, 1, 1));
        return p;
    }

    private void seedSubscribers(SubscriberRepository subs) {
        subs.save(sub("15551234001", "ACC1000001", "Smith", "John", "GOLD-200", "125.50"));
        subs.save(sub("15551234002", "ACC1000002", "Jones", "Mary", "SILV-100", "45.00"));
        subs.save(sub("15551234003", "ACC1000003", "Lee", "Alex", "ENT-UNLT", "0.00"));
        subs.save(sub("15551234004", "ACC1000004", "Brown", "Sam", "BASIC-00", "89.99"));
    }

    private Subscriber sub(String msisdn, String acct, String last, String first, String plan, String bal) {
        Subscriber s = new Subscriber();
        s.setMsisdn(msisdn);
        s.setAccountNum(acct);
        s.setLastName(last);
        s.setFirstName(first);
        s.setPlanCode(plan);
        s.setStatusCode("AC");
        s.setActivationDate(LocalDate.of(2020, 3, 15));
        s.setCurrentBalance(new BigDecimal(bal));
        s.setCreditLimit(new BigDecimal("500.00"));
        s.setBillingDay(15);
        return s;
    }
}
