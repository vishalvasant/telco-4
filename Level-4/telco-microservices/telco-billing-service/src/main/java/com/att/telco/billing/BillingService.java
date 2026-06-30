package com.att.telco.billing;

import com.att.telco.billing.client.RatingClient;
import com.att.telco.billing.dto.RatedUsageDto;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.*;
import java.util.concurrent.atomic.AtomicLong;

@Service
public class BillingService {
    private final BillRepository bills;
    private final RatingClient ratingClient;
    private final AtomicLong billSeq = new AtomicLong(System.currentTimeMillis() % 1_000_000_000_000L);

    public BillingService(BillRepository bills, RatingClient ratingClient) {
        this.bills = bills;
        this.ratingClient = ratingClient;
    }

    @Transactional
    public Map<String, Object> finalizeBills() {
        List<RatedUsageDto> unbilled = ratingClient.fetchUnbilled();
        if (unbilled == null || unbilled.isEmpty()) {
            return Map.of("created", 0, "message", "No unbilled rated usage");
        }

        List<Bill> created = new ArrayList<>();
        List<Long> ratedIds = new ArrayList<>();
        LocalDate today = LocalDate.now();

        for (RatedUsageDto rated : unbilled) {
            if (bills.findByRatedUsageId(rated.id()).isPresent()) {
                continue;
            }
            Bill bill = new Bill();
            bill.setBillId(nextBillId());
            bill.setMsisdn(rated.msisdn());
            bill.setPlanCode(rated.planCode());
            bill.setPeriodStart(rated.periodStart());
            bill.setPeriodEnd(rated.periodEnd());
            bill.setIssueDate(today);
            bill.setDueDate(today.plusDays(30));
            bill.setStatus("OP");
            bill.setBaseCharge(rated.baseCharge());
            bill.setVoiceCharge(rated.voiceCharge());
            bill.setDataCharge(rated.dataCharge());
            bill.setSmsCharge(rated.smsCharge());
            bill.setDiscount(rated.discount());
            bill.setTax(rated.tax());
            bill.setTotalAmount(rated.total());
            bill.setAmountPaid(BigDecimal.ZERO);
            bill.setAmountDue(rated.total());
            bill.setCdrCount(rated.cdrCount());
            bill.setRatedUsageId(rated.id());
            bills.save(bill);
            created.add(bill);
            ratedIds.add(rated.id());
        }

        if (!ratedIds.isEmpty()) {
            ratingClient.markBilled(ratedIds);
        }

        return Map.of(
                "created", created.size(),
                "billIds", created.stream().map(Bill::getBillId).toList());
    }

    public List<Bill> listBills() {
        return bills.findAllByOrderByIssueDateDesc();
    }

    public List<Map<String, Object>> extract() {
        return bills.findAllByOrderByIssueDateDesc().stream()
                .map(this::toExtractRow)
                .toList();
    }

    @Transactional
    public Map<String, Object> monthEnd() {
        LocalDate today = LocalDate.now();
        List<Bill> open = bills.findByStatus("OP");
        int overdue = 0;
        for (Bill bill : open) {
            if (bill.getDueDate() != null && bill.getDueDate().isBefore(today)) {
                bill.setStatus("OD");
                bills.save(bill);
                overdue++;
            }
        }
        return Map.of(
                "processedDate", today,
                "openBills", open.size(),
                "markedOverdue", overdue,
                "totalBills", bills.count());
    }

    public Optional<Bill> findById(String billId) {
        return bills.findById(billId);
    }

    @Transactional
    public Bill applyPayment(String billId, BigDecimal amount) {
        Bill bill = bills.findById(billId)
                .orElseThrow(() -> new IllegalArgumentException("Bill not found: " + billId));
        BigDecimal paid = bill.getAmountPaid().add(amount);
        BigDecimal due = bill.getAmountDue().subtract(amount);
        if (due.compareTo(BigDecimal.ZERO) < 0) due = BigDecimal.ZERO;
        bill.setAmountPaid(paid);
        bill.setAmountDue(due);
        if (due.compareTo(BigDecimal.ZERO) == 0) {
            bill.setStatus("PD");
        } else if (paid.compareTo(BigDecimal.ZERO) > 0) {
            bill.setStatus("PT");
        }
        return bills.save(bill);
    }

    private String nextBillId() {
        return String.format("%012d", billSeq.incrementAndGet());
    }

    private Map<String, Object> toExtractRow(Bill b) {
        Map<String, Object> row = new LinkedHashMap<>();
        row.put("billId", b.getBillId());
        row.put("msisdn", b.getMsisdn());
        row.put("status", b.getStatus());
        row.put("totalAmount", b.getTotalAmount());
        row.put("amountDue", b.getAmountDue());
        row.put("issueDate", b.getIssueDate());
        row.put("dueDate", b.getDueDate());
        row.put("planCode", b.getPlanCode());
        return row;
    }
}
