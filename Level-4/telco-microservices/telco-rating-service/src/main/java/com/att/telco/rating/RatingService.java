package com.att.telco.rating;

import com.att.telco.rating.client.CdrClient;
import com.att.telco.rating.client.SubscriberClient;
import com.att.telco.rating.dto.CdrRecordDto;
import com.att.telco.rating.dto.RatePlanDto;
import com.att.telco.rating.dto.SubscriberDto;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.client.RestClientException;
import java.time.LocalDate;
import java.util.*;
import java.util.stream.Collectors;

@Service
public class RatingService {
    private static final Set<String> VOICE_TYPES = Set.of("VO", "RV", "IV");
    private static final Set<String> DATA_TYPES = Set.of("DA", "RD");

    private final CdrClient cdrClient;
    private final SubscriberClient subscriberClient;
    private final RatingEngine engine;
    private final RatedUsageRepository ratedUsage;

    public RatingService(CdrClient cdrClient, SubscriberClient subscriberClient,
                         RatingEngine engine, RatedUsageRepository ratedUsage) {
        this.cdrClient = cdrClient;
        this.subscriberClient = subscriberClient;
        this.engine = engine;
        this.ratedUsage = ratedUsage;
    }

    @Transactional
    public Map<String, Object> runRating() {
        List<CdrRecordDto> unrated = cdrClient.fetchUnrated();
        if (unrated.isEmpty()) {
            return Map.of("rated", 0, "cdrsProcessed", 0, "message", "No unrated CDRs");
        }

        Map<String, List<CdrRecordDto>> byMsisdn = unrated.stream()
                .collect(Collectors.groupingBy(CdrRecordDto::msisdn));

        List<RatedUsage> created = new ArrayList<>();
        List<Long> markedIds = new ArrayList<>();

        for (Map.Entry<String, List<CdrRecordDto>> entry : byMsisdn.entrySet()) {
            String msisdn = entry.getKey();
            List<CdrRecordDto> cdrs = entry.getValue();
            RatingEngine.UsageAggregate agg = aggregate(cdrs);

            SubscriberDto subscriber = fetchSubscriber(msisdn);
            String planCode = subscriber != null ? subscriber.planCode() : "BASIC-00";
            RatePlanDto plan = fetchPlan(planCode);

            RatedUsage rated = engine.rate(msisdn, agg, subscriber, plan);
            ratedUsage.save(rated);
            created.add(rated);

            cdrs.stream().map(CdrRecordDto::id).forEach(markedIds::add);
        }

        if (!markedIds.isEmpty()) {
            cdrClient.markRated(markedIds);
        }

        return Map.of(
                "rated", created.size(),
                "cdrsProcessed", markedIds.size(),
                "msisdns", created.stream().map(RatedUsage::getMsisdn).toList());
    }

    public List<RatedUsage> listRated() {
        return ratedUsage.findAllByOrderByMsisdnAscPeriodStartAsc();
    }

    public List<RatedUsage> listUnbilled() {
        return ratedUsage.findByBilledFlagOrderByMsisdnAsc("N");
    }

    @Transactional
    public Map<String, Object> markBilled(List<Long> ids) {
        if (ids == null || ids.isEmpty()) {
            return Map.of("updated", 0);
        }
        int updated = 0;
        for (Long id : ids) {
            if (ratedUsage.findById(id).map(r -> {
                r.setBilledFlag("Y");
                ratedUsage.save(r);
                return true;
            }).orElse(false)) {
                updated++;
            }
        }
        return Map.of("updated", updated);
    }

    private RatingEngine.UsageAggregate aggregate(List<CdrRecordDto> cdrs) {
        int voiceSecs = 0, dataKb = 0, sms = 0;
        LocalDate start = null, end = null;
        for (CdrRecordDto c : cdrs) {
            if (VOICE_TYPES.contains(c.typeCode())) voiceSecs += c.durationSecs();
            if (DATA_TYPES.contains(c.typeCode())) dataKb += c.dataVolumeKb();
            if ("SM".equals(c.typeCode())) sms += c.smsCount() > 0 ? c.smsCount() : 1;
            if (c.startDate() != null) {
                if (start == null || c.startDate().isBefore(start)) start = c.startDate();
                if (end == null || c.startDate().isAfter(end)) end = c.startDate();
            }
        }
        int voiceMins = (voiceSecs + 59) / 60;
        int dataMb = dataKb / 1024;
        return new RatingEngine.UsageAggregate(voiceMins, dataMb, sms, cdrs.size(), start, end);
    }

    private SubscriberDto fetchSubscriber(String msisdn) {
        try {
            return subscriberClient.getSubscriber(msisdn);
        } catch (RestClientException e) {
            return null;
        }
    }

    private RatePlanDto fetchPlan(String planCode) {
        try {
            return subscriberClient.getPlan(planCode);
        } catch (RestClientException e) {
            return null;
        }
    }
}
