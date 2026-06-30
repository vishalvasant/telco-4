package com.att.telco.cdr;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.util.*;

@Service
public class CdrService {
    private static final Set<String> VALID_TYPES = Set.of("VO", "DA", "SM", "RV", "RD", "IV");

    private final CdrRecordRepository records;
    private final CdrErrorRepository errors;
    private final CdrArchiveRepository archives;

    public CdrService(CdrRecordRepository records, CdrErrorRepository errors, CdrArchiveRepository archives) {
        this.records = records;
        this.errors = errors;
        this.archives = archives;
    }

    @Transactional
    public Map<String, Object> ingest(CdrIngestRequest req) {
        String batchId = req.batchId() != null ? req.batchId() : "DEFBATCH";
        if (batchId.length() > 20) {
            batchId = batchId.substring(0, 20);
        }
        int read = 0, written = 0, errored = 0, skipped = 0;
        for (CdrIngestRequest.CdrInput in : req.records()) {
            read++;
            String err = validate(in);
            if (err != null) {
                errored++;
                CdrError e = new CdrError();
                e.setMsisdn(in.msisdn());
                e.setTypeCode(in.typeCode());
                e.setDetail(err);
                errors.save(e);
                continue; // FIXED: mainframe fall-through bug — invalid CDRs NOT written to KSDS
            }
            if (in.seqNum() != null && records.findBySeqNum(in.seqNum()).isPresent()) {
                skipped++;
                continue;
            }
            CdrRecord r = new CdrRecord();
            r.setSeqNum(in.seqNum() != null ? in.seqNum() : System.nanoTime());
            r.setMsisdn(in.msisdn().trim());
            r.setTypeCode(in.typeCode());
            r.setStartDate(in.startDate());
            r.setRatedFlag("N");
            r.setBatchId(batchId);
            if (in.durationSecs() != null) r.setDurationSecs(in.durationSecs());
            if (in.dataVolumeKb() != null) r.setDataVolumeKb(in.dataVolumeKb());
            if (in.smsCount() != null) r.setSmsCount(in.smsCount());
            if ("SM".equals(in.typeCode()) && in.smsCount() == null) r.setSmsCount(1);
            records.save(r);
            written++;
        }
        return Map.of("read", read, "written", written, "errored", errored, "skipped", skipped, "batchId", batchId);
    }

    private String validate(CdrIngestRequest.CdrInput in) {
        if (in.msisdn() == null || in.msisdn().isBlank()) return "MSISDN blank";
        if (in.typeCode() == null || !VALID_TYPES.contains(in.typeCode())) return "Invalid CDR type";
        if (in.startDate() == null) return "Start date required";
        return null;
    }

    public List<CdrRecord> unrated() {
        return records.findByRatedFlagOrderByMsisdnAscStartDateAsc("N");
    }

    @Transactional
    public Map<String, Object> archive() {
        List<CdrRecord> all = records.findAll();
        int gen = (int) archives.count() + 1;
        CdrArchive a = new CdrArchive();
        a.setGeneration(gen);
        a.setRecordCount(all.size());
        archives.save(a);
        return Map.of("generation", gen, "recordCount", all.size(), "gdgBase", "TELARCHV.CDRS(+" + gen + ")");
    }

    public List<CdrError> listErrors() {
        return errors.findAll();
    }

    public Map<String, Object> stats() {
        return Map.of(
                "unrated", records.countByRatedFlag("N"),
                "rated", records.countByRatedFlag("Y"),
                "errors", errors.count(),
                "archives", archives.count());
    }

    @Transactional
    public Map<String, Object> markRated(List<Long> ids) {
        if (ids == null || ids.isEmpty()) {
            return Map.of("updated", 0);
        }
        int updated = 0;
        for (Long id : ids) {
            Optional<CdrRecord> rec = records.findById(id);
            if (rec.isPresent()) {
                CdrRecord r = rec.get();
                r.setRatedFlag("Y");
                records.save(r);
                updated++;
            }
        }
        return Map.of("updated", updated, "ids", ids);
    }
}
