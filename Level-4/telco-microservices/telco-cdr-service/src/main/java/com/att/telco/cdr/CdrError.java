package com.att.telco.cdr;

import jakarta.persistence.*;
import java.time.Instant;

@Entity
@Table(name = "cdr_errors")
public class CdrError {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    private String msisdn;
    private String typeCode;
    private String detail;
    private Instant createdAt = Instant.now();

    public Long getId() { return id; }
    public String getMsisdn() { return msisdn; }
    public void setMsisdn(String msisdn) { this.msisdn = msisdn; }
    public String getTypeCode() { return typeCode; }
    public void setTypeCode(String typeCode) { this.typeCode = typeCode; }
    public String getDetail() { return detail; }
    public void setDetail(String detail) { this.detail = detail; }
    public Instant getCreatedAt() { return createdAt; }
}
