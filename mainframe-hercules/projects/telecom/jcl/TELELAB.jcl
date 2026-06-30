//TELELAB  JOB (ACCT),'TELECOM TK5 LAB',CLASS=A,MSGCLASS=X,
//             NOTIFY=&SYSUID
//*----------------------------------------------------------------*
//* Telecom Billing Demo — TK5 starter lab (Hercules)
//* Full BILLCYCL chain needs VSAM + DB2 setup — this job verifies
//* JES2 submit and IDCAMS on MVS 3.8j.
//*----------------------------------------------------------------*
//STEP1    EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  LISTCAT
/*
//STEP2    EXEC PGM=IEFBR14
//SYSOUT   DD SYSOUT=*
