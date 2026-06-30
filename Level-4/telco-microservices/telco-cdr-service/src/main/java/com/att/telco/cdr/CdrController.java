package com.att.telco.cdr;

import org.springframework.web.bind.annotation.*;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/cdr")
public class CdrController {
    private final CdrService service;

    public CdrController(CdrService service) {
        this.service = service;
    }

    @PostMapping("/ingest")
    public Map<String, Object> ingest(@RequestBody CdrIngestRequest req) {
        return service.ingest(req);
    }

    @GetMapping("/unrated")
    public List<CdrRecord> unrated() {
        return service.unrated();
    }

    @PostMapping("/archive")
    public Map<String, Object> archive() {
        return service.archive();
    }

    @GetMapping("/stats")
    public Map<String, Object> stats() {
        return service.stats();
    }

    @GetMapping("/errors")
    public List<CdrError> errors() {
        return service.listErrors();
    }

    @PatchMapping("/mark-rated")
    public Map<String, Object> markRated(@RequestBody MarkRatedRequest req) {
        return service.markRated(req.ids());
    }
}
