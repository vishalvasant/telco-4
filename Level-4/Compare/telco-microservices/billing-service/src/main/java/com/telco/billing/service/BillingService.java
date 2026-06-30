package com.telco.billing.service;

import com.telco.billing.model.Bill;
import com.telco.billing.repository.BillRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

/**
 * Billing Service - Business logic migrated from:
 * - TELBIL01.cbl (Bill generation)
 * - TELRAT01.cbl (Rating engine)
 * - TELTAX01.cbl (Tax calculation)
 * - TELDSC01.cbl (Discount calculation)
 */
@Service
@RequiredArgsConstructor
public class BillingService {

    private final BillRepository repository;

    @Transactional(readOnly = true)
    public List<Bill> getAllBills() {
        return repository.findAll();
    }

    @Transactional(readOnly = true)
    public Optional<Bill> getBillById(String billId) {
        return repository.findById(billId);
    }

    @Transactional(readOnly = true)
    public List<Bill> getBillsByMsisdn(String msisdn) {
        return repository.findByMsisdn(msisdn);
    }

    @Transactional(readOnly = true)
    public List<Bill> getOverdueBills() {
        return repository.findByDueDateBeforeAndStatusCode(LocalDate.now(), "OP");
    }

    /**
     * Generate a new bill - migrated from TELBIL01.cbl main logic
     */
    @Transactional
    public Bill generateBill(String msisdn, String accountNum, String planCode,
                             LocalDate periodStart, LocalDate periodEnd,
                             BigDecimal baseCharge, BigDecimal voiceCharge,
                             BigDecimal dataCharge, BigDecimal smsCharge,
                             Integer cdrCount) {
        
        Bill bill = new Bill();
        bill.setBillId(generateBillId(msisdn));
        bill.setMsisdn(msisdn);
        bill.setAccountNum(accountNum);
        bill.setPlanCode(planCode);
        bill.setPeriodStart(periodStart);
        bill.setPeriodEnd(periodEnd);
        bill.setIssueDate(LocalDate.now());
        bill.setDueDate(LocalDate.now().plusDays(30));
        bill.setStatusCode("OP");

        // Charges (from TELRAT01.cbl rating logic)
        bill.setBaseCharge(baseCharge);
        bill.setVoiceCharge(voiceCharge);
        bill.setDataCharge(dataCharge);
        bill.setSmsCharge(smsCharge);
        bill.setCdrCount(cdrCount);

        // Calculate discount (from TELDSC01.cbl)
        BigDecimal subtotal = baseCharge.add(voiceCharge).add(dataCharge).add(smsCharge);
        BigDecimal discount = calculateDiscount(subtotal, planCode);
        bill.setDiscountAmt(discount);

        // Calculate tax (from TELTAX01.cbl)
        BigDecimal taxableAmount = subtotal.subtract(discount);
        BigDecimal tax = calculateTax(taxableAmount);
        bill.setTaxAmount(tax);

        // Total
        BigDecimal total = taxableAmount.add(tax);
        bill.setTotalAmount(total);
        bill.setAmountDue(total);
        bill.setAmountPaid(BigDecimal.ZERO);

        return repository.save(bill);
    }

    /**
     * Migrated from TELDSC01.cbl - Discount calculation logic
     */
    private BigDecimal calculateDiscount(BigDecimal subtotal, String planCode) {
        BigDecimal discountPct = BigDecimal.ZERO;
        
        // Simplified logic from original COBOL discount rules
        if (planCode.startsWith("SILV")) {
            discountPct = new BigDecimal("0.05"); // 5%
        } else if (planCode.startsWith("GOLD")) {
            discountPct = new BigDecimal("0.10"); // 10%
        } else if (planCode.startsWith("PLAT")) {
            discountPct = new BigDecimal("0.15"); // 15%
        } else if (planCode.startsWith("ENT")) {
            discountPct = new BigDecimal("0.20"); // 20%
        }
        
        return subtotal.multiply(discountPct).setScale(2, BigDecimal.ROUND_HALF_UP);
    }

    /**
     * Migrated from TELTAX01.cbl - Tax calculation logic
     */
    private BigDecimal calculateTax(BigDecimal taxableAmount) {
        // Federal + State + Local tax rates (simplified from TELTAX01.cbl)
        BigDecimal federalTaxRate = new BigDecimal("0.05"); // 5%
        BigDecimal stateTaxRate = new BigDecimal("0.04");   // 4%
        BigDecimal localTaxRate = new BigDecimal("0.02");   // 2%
        
        BigDecimal totalTaxRate = federalTaxRate.add(stateTaxRate).add(localTaxRate);
        return taxableAmount.multiply(totalTaxRate).setScale(2, BigDecimal.ROUND_HALF_UP);
    }

    /**
     * Generate bill ID - mimics COBOL logic from TELBIL01.cbl
     */
    private String generateBillId(String msisdn) {
        String date = LocalDate.now().format(DateTimeFormatter.ofPattern("yyMMdd"));
        String suffix = UUID.randomUUID().toString().substring(0, 6).toUpperCase();
        return date + suffix;
    }

    @Transactional
    public void markBillAsPaid(String billId, BigDecimal amountPaid) {
        repository.findById(billId).ifPresent(bill -> {
            BigDecimal totalPaid = bill.getAmountPaid().add(amountPaid);
            bill.setAmountPaid(totalPaid);
            
            BigDecimal remaining = bill.getTotalAmount().subtract(totalPaid);
            bill.setAmountDue(remaining);
            
            if (remaining.compareTo(BigDecimal.ZERO) <= 0) {
                bill.setStatusCode("PD"); // Paid
            } else {
                bill.setStatusCode("PT"); // Partial payment
            }
            
            repository.save(bill);
        });
    }
}
