//TELBND01 JOB (TELCO,DB2DBA),'DB2 BIND PACKAGES',
//             CLASS=A,MSGCLASS=X,MSGLEVEL=(1,1),
//             NOTIFY=&SYSUID
//*
//* JOB:     TELBND01
//* PURPOSE: BIND DB2 PLANS AND PACKAGES FOR TELCO BILLING PROGRAMS
//*          STEP010 - BIND PACKAGES (DBRM MEMBERS)
//*          STEP020 - BIND PLAN (COLLECTION OF PACKAGES)
//*          STEP030 - GRANT EXECUTE ON PLAN TO TELCO GROUP
//*
//DBRMLIB  DD DSN=TELCO.PROD.DBRMLIB,DISP=SHR
//*
//*=================================================================*
//* STEP010 - BIND PACKAGES FOR EACH COBOL/DB2 PROGRAM             *
//*=================================================================*
//STEP010  EXEC PGM=IKJEFT01,DYNAMNBR=20
//SYSPRINT DD SYSOUT=*
//SYSTSPRT DD SYSOUT=*
//SYSOUT   DD SYSOUT=*
//SYSTSIN  DD *
  DSN SYSTEM(DB2PROD)
  BIND PACKAGE(TELCOLLX)  -
       MEMBER(TELBIL01)   -
       LIBRARY('TELCO.PROD.DBRMLIB') -
       ISOLATION(CS)      -
       VALIDATE(BIND)     -
       ACQUIRE(USE)       -
       RELEASE(COMMIT)    -
       EXPLAIN(YES)       -
       CURRENTDATA(YES)   -
       OWNER(TELCO)       -
       ACTION(REPLACE)
  BIND PACKAGE(TELCOLLX)  -
       MEMBER(TELRAT01)   -
       LIBRARY('TELCO.PROD.DBRMLIB') -
       ISOLATION(UR)      -
       VALIDATE(BIND)     -
       ACQUIRE(USE)       -
       RELEASE(COMMIT)    -
       EXPLAIN(YES)       -
       ACTION(REPLACE)
  BIND PACKAGE(TELCOLLX)  -
       MEMBER(TELCICS1)   -
       LIBRARY('TELCO.PROD.DBRMLIB') -
       ISOLATION(CS)      -
       VALIDATE(BIND)     -
       ACQUIRE(USE)       -
       RELEASE(COMMIT)    -
       EXPLAIN(YES)       -
       ACTION(REPLACE)
  END
//*
//*=================================================================*
//* STEP020 - BIND PLAN                                            *
//*=================================================================*
//STEP020  EXEC PGM=IKJEFT01,DYNAMNBR=20,COND=(4,LT,STEP010)
//SYSPRINT DD SYSOUT=*
//SYSTSPRT DD SYSOUT=*
//SYSTSIN  DD *
  DSN SYSTEM(DB2PROD)
  BIND PLAN(TELPLAN)  -
       PKLIST(TELCOLLX.*)  -
       ISOLATION(CS)       -
       ACQUIRE(USE)        -
       RELEASE(COMMIT)     -
       VALIDATE(BIND)      -
       ACTION(REPLACE)     -
       OWNER(TELCO)
  END
//*
//STEP030  EXEC PGM=IKJEFT01,DYNAMNBR=20,COND=(4,LT,STEP020)
//SYSPRINT DD SYSOUT=*
//SYSTSPRT DD SYSOUT=*
//SYSTSIN  DD *
  DSN SYSTEM(DB2PROD)
  GRANT EXECUTE ON PLAN TELPLAN TO GROUP TELCOUSR
  END
