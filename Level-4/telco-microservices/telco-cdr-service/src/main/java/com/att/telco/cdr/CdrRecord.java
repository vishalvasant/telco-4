package com.att.telco.cdr;

import jakarta.persistence.*;
import java.time.LocalDate;

@Entity
@Table(name = "cdr_records", indexes = @Index(columnList = "msisdn,startDate"))
public class CdrRecord {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    private Long seqNum;
    @Column(length = 15, nullable = false)
    private String msisdn;
    @Column(length = 2, nullable = false)
    private String typeCode;
    private LocalDate startDate;
    @Column(length = 1)
    private String ratedFlag = "N";
    @Column(length = 20)
    private String batchId;
    private int durationSecs;
    private int dataVolumeKb;
    private int smsCount;

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }
    public Long getSeqNum() { return seqNum; }
    public void setSeqNum(Long seqNum) { this.seqNum = seqNum; }
    public String getMsisdn() { return msisdn; }
    public void setMsisdn(String msisdn) { this.msisdn = msisdn; }
    public String getTypeCode() { return typeCode; }
    public void setTypeCode(String typeCode) { this.typeCode = typeCode; }
    public LocalDate getStartDate() { return startDate; }
    public void setStartDate(LocalDate startDate) { this.startDate = startDate; }
    public String getRatedFlag() { return ratedFlag; }
    public void setRatedFlag(String ratedFlag) { this.ratedFlag = ratedFlag; }
    public String getBatchId() { return batchId; }
    public void setBatchId(String batchId) { this.batchId = batchId; }
    public int getDurationSecs() { return durationSecs; }
    public void setDurationSecs(int durationSecs) { this.durationSecs = durationSecs; }
    public int getDataVolumeKb() { return dataVolumeKb; }
    public void setDataVolumeKb(int dataVolumeKb) { this.dataVolumeKb = dataVolumeKb; }
    public int getSmsCount() { return smsCount; }
    public void setSmsCount(int smsCount) { this.smsCount = smsCount; }
}
