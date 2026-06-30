//TELRAT01 JOB (TELCO,BILLING),'RATING RUN',
//             CLASS=B,MSGCLASS=X,MSGLEVEL=(1,1),
//             NOTIFY=&SYSUID,
//             REGION=0M
//*
//* JOB:     TELRAT01
//* PURPOSE: USAGE RATING PIPELINE
//*          STEP010 - RATE ENGINE MAIN    (TELRAT01 / RATEENGN)
//*          STEP011 - TAX CALCULATOR      (TELTAX01 - called via chain)
//*          STEP012 - DISCOUNT CALCULATOR (TELDSC01 - called via chain)
//*          STEP020 - VALIDATE OUTPUT COUNT
//*          STEP030 - DFSORT JOIN: MERGE RATED OUTPUT WITH SUBSCRIBER
//* NOTE:    TELRAT01->TELTAX01->TELDSC01 are a 3-level CALL chain
//*          executed within STEP010. Separate steps shown for clarity.
//*
//JOBLIB   DD DSN=TELCO.PROD.LOADLIB,DISP=SHR
//*
//* PROC INVOCATION - USES TELRATPR PROC FROM PROC LIBRARY          *
//STEP010  EXEC PROC=TELRATPR,
//             INDSN='TELCO.USAGE.AGG.D&DATE',
//             OUTDSN='TELCO.RATED.OUTPUT.D&DATE'
//*
//*=================================================================*
//* STEP020 - VALIDATE RATED RECORD COUNT                           *
//*=================================================================*
//STEP020  EXEC PGM=SORT,COND=(4,LT,STEP010.RATE)
//SORTIN   DD DSN=TELCO.RATED.OUTPUT.D&DATE,
//            DISP=SHR
//SORTOUT  DD DUMMY
//SYSOUT   DD SYSOUT=*
//SYSIN    DD *
  SORT FIELDS=COPY
  OUTREC FIELDS=(1,180)
//*
//*=================================================================*
//* STEP030 - DFSORT JOIN: RATED + SUBSCRIBER EXTRACT               *
//*=================================================================*
//STEP030  EXEC PGM=SORT,COND=(0,NE,STEP020)
//SORTIN01 DD DSN=TELCO.RATED.OUTPUT.D&DATE,DISP=SHR
//SORTIN02 DD DSN=TELCO.SUBEXTRACT.D&DATE,DISP=SHR
//SORTOUT  DD DSN=TELCO.RATED.ENRICHED.D&DATE,
//            DISP=(NEW,CATLG,DELETE),
//            UNIT=SYSDA,
//            SPACE=(CYL,(30,10)),
//            DCB=(RECFM=FB,LRECL=330,BLKSIZE=33000)
//SYSOUT   DD SYSOUT=*
//SYSIN    DD *
  JOINKEYS F1=SORTIN01,FIELDS=(1,15,A)     KEY=MSISDN
  JOINKEYS F2=SORTIN02,FIELDS=(11,15,A)    KEY=MSISDN
  REFORMAT FIELDS=(F1:1,180,F2:1,150)
  SORT FIELDS=COPY
//*
//SYSPRINT DD SYSOUT=*
