//TELMTH01 JOB (TELCO,BILLING),'MONTH-END CLOSE',
//             CLASS=C,MSGCLASS=X,MSGLEVEL=(1,1),
//             NOTIFY=&SYSUID,
//             TIME=(1440),
//             REGION=0M
//*
//* JOB:     TELMTH01
//* PURPOSE: MONTH-END CLOSE PROCESSING
//*          STEP005 - PRE-CHECK: VERIFY DAILY JOBS COMPLETE
//*          STEP010 - MONTH-END CLOSE DRIVER (TELMTH01)
//*          STEP020 - GDG ARCHIVE (5-GENERATION GDG FAMILY)
//*          STEP030 - MONTHLY REPORT GENERATION (DFSORT)
//*          STEP040 - DB2 STATISTICS UPDATE (DSNUTILB)
//*          STEP050 - SEND COMPLETION NOTIFICATION
//*
//JOBLIB   DD DSN=TELCO.PROD.LOADLIB,DISP=SHR
//*
//*=================================================================*
//* STEP005 - VERIFY CONTROL FILE EXISTS (PRE-CHECK)               *
//*=================================================================*
//STEP005  EXEC PGM=IEFBR14
//CHECK01  DD DSN=TELCO.MONTH.CONTROL.FILE,
//            DISP=SHR
//*
//*=================================================================*
//* STEP010 - MONTH-END CLOSE DRIVER                               *
//*=================================================================*
//STEP010  EXEC PGM=TELMTH01,
//             COND=(4,LT,STEP005)
//SYSOUT   DD SYSOUT=*
//*
//*=================================================================*
//* STEP020 - GDG ARCHIVE: WRITE NEW GENERATION, ROLL OLD GENS     *
//*           GDG FAMILY: TELARCHV.CDRS (LIMIT(5) SCRATCH LIFO)    *
//*           +1 = NEW GENERATION                                   *
//*           (0) = CURRENT, (-1) = PREV-1, (-2) = PREV-2          *
//*           (-3) = PREV-3, (-4) = PREV-4 (OLDEST - SCRATCHED)   *
//*=================================================================*
//STEP020  EXEC PGM=SORT,COND=(0,NE,STEP010)
//SORTIN01 DD DSN=TELARCHV.CDRS(0),DISP=SHR
//SORTIN02 DD DSN=TELARCHV.CDRS(-1),DISP=SHR
//SORTOUT  DD DSN=TELCO.MONTHLY.SUMMARY.D&DATE,
//            DISP=(NEW,CATLG,DELETE),
//            UNIT=SYSDA,
//            SPACE=(CYL,(20,5)),
//            DCB=(RECFM=VB,LRECL=504,BLKSIZE=27998)
//SYSOUT   DD SYSOUT=*
//SYSIN    DD *
  MERGE FIELDS=(1,12,CH,A)
  OUTFIL REMOVECC
//*
//*=================================================================*
//* STEP030 - MONTHLY REVENUE REPORT                               *
//*=================================================================*
//STEP030  EXEC PGM=SORT,COND=(0,NE,STEP020)
//SORTIN   DD DSN=TELCO.MONTHLY.SUMMARY.D&DATE,DISP=SHR
//SORTOUT  DD DSN=TELCO.MONTHLY.REPORT.D&DATE,
//            DISP=(NEW,CATLG,DELETE),
//            UNIT=SYSDA,
//            SPACE=(CYL,(5,1)),
//            DCB=(RECFM=FB,LRECL=132,BLKSIZE=13200)
//SYSOUT   DD SYSOUT=*
//SYSIN    DD *
  SORT FIELDS=(26,4,CH,A,     PERIOD YEAR
               24,2,CH,A,     PERIOD MONTH
               1,15,CH,A)     MSISDN
  OUTREC FIELDS=(1,15,          MSISDN
                 24,4,           PERIOD
                 C' ',
                 50,8,ZD,        TOTAL CHARGE
                 EDIT=(TTTTTTT.TT))
  OUTFIL HEADER2=('MSISDN         PERIOD  CHARGE      ')
//*
//*=================================================================*
//* STEP040 - DB2 RUNSTATS AFTER MONTH-END LOAD                    *
//*=================================================================*
//STEP040  EXEC PGM=DSNUTILB,
//             COND=(4,LT,STEP030),
//             PARM='UTILID=TELRUNST,RESTART=PHASE'
//DSNUTEXT DD DSN=TELCO.DB2.UTILITY.STMTS(RUNSTATS),
//            DISP=SHR
//SYSPRINT DD SYSOUT=*
//SYSOUT   DD SYSOUT=*
//SYSIN    DD *
  RUNSTATS TABLESPACE TELDB.BILLTS
           INDEX ALL
           SHRLEVEL REFERENCE
