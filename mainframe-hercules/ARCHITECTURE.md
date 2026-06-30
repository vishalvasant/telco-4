# Hercules Emulator Architecture

## Two mainframe paths in this workspace

```mermaid
flowchart TB
    subgraph migration["Migration path — mfemu.sh"]
        GNU[GnuCOBOL compile on Linux]
        MOCK[Flask CICS mock HTTP]
        JAVA[Spring Boot migrated apps]
        GNU --> MOCK
        MOCK -.-> JAVA
    end

    subgraph hercules["Mainframe path — mfherc.sh"]
        HERC[SDL Hercules 390]
        MVS[MVS 3.8j TK5]
        TSO[TSO / TN3270]
        JCL[JES2 JCL submit]
        HERC --> MVS
        MVS --> TSO
        MVS --> JCL
    end

    REPO[Project source repos] --> migration
    REPO --> hercules
```

## Dynamic project switching

```mermaid
sequenceDiagram
    participant User
    participant mfherc
    participant Docker
    participant MVS as MVS TK5

    User->>mfherc: start payroll
    mfherc->>mfherc: stop mfemu + other containers
    mfherc->>Docker: compose up tk5, mount projects/payroll
    Docker->>MVS: IPL Turnkey TK5
    MVS-->>User: TN3270 :3270

    User->>mfherc: start carddemo
    mfherc->>Docker: down + up, mount projects/carddemo
    Note over MVS: Same DASD volume, new /project JCL set
```

## What Hercules provides that GnuCOBOL does not

| Capability | Hercules + TK5 | GnuCOBOL mfemu |
|------------|----------------|----------------|
| Real MVS JES2 | Yes | Shell scripts |
| TSO / ISPF | Yes | No |
| TN3270 green screens | Yes | Web HTML |
| EBCDIC datasets / catalog | Yes | ASCII files |
| z/OS CICS TS | No | Mock only |
| Fast migration parity | Slow boot | Fast |

## Image

- **Image:** `mhardingdk/mvs:tk5` ([docker-mvs38j](https://github.com/MortenHarding/docker-mvs38j))
- **Engine:** SDL Hercules 390
- **OS:** MVS Turnkey 5 (MVS 3.8j)

## Future extensions

| Extension | Description |
|-----------|-------------|
| `mfherc start payroll --flavor vm370` | KICKS pseudo-CICS |
| Auto-upload pipeline | REXX/shell to FTP COBOL from `context` path on start |
| z/OS lane | AWS M2 or licensed LPAR — separate registry tier |
| JCL submit API | Listen on 3505 ASCII JES2 (MVS/CE image pattern) |
