package com.att.telco.cdr;

import jakarta.persistence.*;
import java.time.Instant;

@Entity
@Table(name = "cdr_archives")
public class CdrArchive {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    private int generation;
    private int recordCount;
    private Instant archivedAt = Instant.now();

    public Long getId() { return id; }
    public int getGeneration() { return generation; }
    public void setGeneration(int generation) { this.generation = generation; }
    public int getRecordCount() { return recordCount; }
    public void setRecordCount(int recordCount) { this.recordCount = recordCount; }
    public Instant getArchivedAt() { return archivedAt; }
}
