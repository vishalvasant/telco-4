package com.example.telcoservice.service;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

@Service
public class AnalysisService {
    private final Path dataDir;
    private final ObjectMapper mapper = new ObjectMapper();

    public AnalysisService(@Value("${cast.data.dir:/data/cast-results}") String dir) {
        this.dataDir = Paths.get(dir);
    }

    public List<Map<String, String>> listAnalyses() throws IOException {
        if (!Files.exists(dataDir)) return new ArrayList<>();

        try (var stream = Files.walk(dataDir, 4)) {
            return stream
                    .filter(p -> p.getFileName().toString().equalsIgnoreCase("metadata.json"))
                    .map(p -> Map.of(
                            "name", p.getParent().getFileName().toString(),
                            "path", dataDir.relativize(p).toString()))
                    .collect(Collectors.toList());
        }
    }

    public JsonNode readMetadataByName(String name) throws IOException {
        if (!Files.exists(dataDir)) return null;
        try (var stream = Files.walk(dataDir, 6)) {
            var opt = stream
                    .filter(p -> p.getFileName().toString().equalsIgnoreCase("metadata.json"))
                    .filter(p -> p.getParent().getFileName().toString().equalsIgnoreCase(name))
                    .findFirst();
            if (opt.isPresent()) {
                return mapper.readTree(opt.get().toFile());
            }
        }
        return null;
    }
}
