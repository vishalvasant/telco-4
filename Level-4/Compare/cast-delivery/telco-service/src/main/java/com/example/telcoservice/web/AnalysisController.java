package com.example.telcoservice.web;

import com.example.telcoservice.service.AnalysisService;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.io.IOException;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api")
public class AnalysisController {

    private final AnalysisService analysisService;

    public AnalysisController(AnalysisService analysisService) {
        this.analysisService = analysisService;
    }

    @GetMapping("/analyses")
    public ResponseEntity<List<Map<String, String>>> list() throws IOException {
        return ResponseEntity.ok(analysisService.listAnalyses());
    }

    @GetMapping("/analysis/{name}")
    public ResponseEntity<JsonNode> get(@PathVariable String name) throws IOException {
        var node = analysisService.readMetadataByName(name);
        if (node == null) return ResponseEntity.notFound().build();
        return ResponseEntity.ok(node);
    }
}
