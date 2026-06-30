package com.att.telco.subscriber;

import org.springframework.web.bind.annotation.*;
import java.util.List;

@RestController
@RequestMapping("/api/plans")
public class PlanController {
    private final RatePlanRepository plans;

    public PlanController(RatePlanRepository plans) {
        this.plans = plans;
    }

    @GetMapping
    public List<RatePlan> list() {
        return plans.findAll();
    }

    @GetMapping("/{code}")
    public RatePlan get(@PathVariable String code) {
        return plans.findById(code).orElseThrow();
    }
}
