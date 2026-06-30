package com.att.telco.rating;

import org.springframework.web.bind.annotation.*;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/rating")
public class RatingController {
    private final RatingService service;

    public RatingController(RatingService service) {
        this.service = service;
    }

    @PostMapping("/run")
    public Map<String, Object> run() {
        return service.runRating();
    }

    @GetMapping("/rated")
    public List<RatedUsage> rated() {
        return service.listRated();
    }

    @GetMapping("/unbilled")
    public List<RatedUsage> unbilled() {
        return service.listUnbilled();
    }

    @PostMapping("/mark-billed")
    public Map<String, Object> markBilled(@RequestBody MarkBilledRequest req) {
        return service.markBilled(req.ids());
    }
}
