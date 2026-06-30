//TELVSM01 JOB (ACCT),'VSAM CATALOG LAB',CLASS=A,MSGCLASS=X,
//             NOTIFY=HERC01
//*----------------------------------------------------------------*
//* Level-4 — TK5 lab for VSAM/TELVSM01 (maps to VSAM/TELVSM01.jcl)
//* Business: CDR Ingestion / VSAM file prep (TELCDR01 ESDS on z/OS)
//* TK5: read-only IDCAMS — RACF blocks ALLOC via socket reader
//*----------------------------------------------------------------*
//STEP010  EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  LISTCAT ENTRIES(HERC01.*)
/*
//STEP020  EXEC PGM=IEFBR14
//SYSOUT   DD SYSOUT=*
