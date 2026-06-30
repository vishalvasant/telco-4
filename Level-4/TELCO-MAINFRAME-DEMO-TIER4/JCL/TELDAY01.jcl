//TELDAY01 JOB (TELCO,BILLING),'DAILY CDR PROCESS',
//             CLASS=A,MSGCLASS=X,MSGLEVEL=(1,1),
//             NOTIFY=&SYSUID,
//             REGION=0M
//*
//* JOB:     TELDAY01
//* PURPOSE: DAILY CDR PROCESSING PIPELINE
//*          STEP010 - LOAD RAW CDRs INTO VSAM (TELCDR01)
//*          STEP020 - SORT CDRs BY MSISDN FOR AGGREGATION
//*          STEP030 - AGGREGATE USAGE BY SUBSCRIBER (TELAGG01)
//*          STEP040 - ARCHIVE CDRs TO GDG GENERATION
//*          CONDITIONAL: STEP040 ONLY RUNS IF STEP010 RC=0
//*
//JOBLIB   DD DSN=TELCO.PROD.LOADLIB,DISP=SHR
//*
//*=================================================================*
//* STEP010 - CDR LOADER                                            *
//*=================================================================*
//STEP010  EXEC PGM=TELCDR01,
//             PARM='BATCH_ID=&BATCH_DATE'
//STEPLIB  DD DSN=TELCO.PROD.LOADLIB,DISP=SHR
//CDRINPUT DD DSN=TELCO.CDR.INPUT.D&DATE,
//            DISP=(OLD,KEEP,KEEP),
//            UNIT=SYSDA
//CDROUTPT DD DSN=TELCO.CDR.RATED.KSDS,
//            DISP=SHR
//CDRERROR DD DSN=TELCO.CDR.ERRORS.D&DATE,
//            DISP=(NEW,CATLG,DELETE),
//            UNIT=SYSDA,
//            SPACE=(CYL,(5,2)),
//            DCB=(RECFM=FB,LRECL=250,BLKSIZE=25000)
//SYSOUT   DD SYSOUT=*
//SYSPRINT DD SYSOUT=*
//*
//*=================================================================*
//* CONDITIONAL: SKIP STEPS 020-040 IF STEP010 FAILED              *
//*=================================================================*
//         IF (STEP010.RC = 0) THEN
//*
//*=================================================================*
//* STEP020 - DFSORT: SORT CDRs BY MSISDN,DATE FOR AGGREGATION     *
//*=================================================================*
//STEP020  EXEC PGM=SORT
//SORTIN   DD DSN=TELCO.CDR.RATED.KSDS,
//            DISP=SHR
//SORTOUT  DD DSN=&&CDRSORTED,
//            DISP=(NEW,PASS,DELETE),
//            UNIT=SYSDA,
//            SPACE=(CYL,(50,10))
//SYSIN    DD *
  SORT FIELDS=(2,15,CH,A,    COL  2-16  MSISDN
               26,8,CH,A,    COL 26-33  START-DATE
               34,6,CH,A)   COL 34-39  START-TIME
  INCLUDE COND=(154,1,CH,EQ,C'N')   CDR-RATED-FLAG = 'N' (UNRATED)
//*
//SYSOUT   DD SYSOUT=*
//SYSPRINT DD SYSOUT=*
//*
//*=================================================================*
//* STEP030 - USAGE AGGREGATOR                                      *
//*=================================================================*
//STEP030  EXEC PGM=TELAGG01
//AGGINPUT DD DSN=&&CDRSORTED,
//            DISP=(OLD,DELETE,DELETE)
//AGGOUTPT DD DSN=TELCO.USAGE.AGG.D&DATE,
//            DISP=(NEW,CATLG,DELETE),
//            UNIT=SYSDA,
//            SPACE=(CYL,(20,5)),
//            DCB=(RECFM=FB,LRECL=150,BLKSIZE=15000)
//SYSOUT   DD SYSOUT=*
//*
//*=================================================================*
//* STEP040 - ARCHIVE DAILY CDRs TO GDG                            *
//*=================================================================*
//STEP040  EXEC PGM=SORT
//SORTIN   DD DSN=TELCO.CDR.RATED.KSDS,
//            DISP=SHR
//* GDG +1 = WRITE NEW GENERATION                                  *
//SORTOUT  DD DSN=TELARCHV.CDRS(+1),
//            DISP=(NEW,CATLG,DELETE),
//            UNIT=TAPE,
//            LABEL=(1,SL)
//SYSIN    DD *
  SORT FIELDS=(1,12,CH,A)    SORT BY CDR-SEQ-NUM
//*
//         ENDIF
//*
//STEP099  EXEC PGM=IEFBR14,COND=(0,LT)
//SYSOUT   DD SYSOUT=*
