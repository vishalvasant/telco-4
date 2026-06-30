//TELENV01 JOB (ACCT),'TELCO ENV CHECK',CLASS=A,MSGCLASS=X,
//             NOTIFY=HERC01
//*----------------------------------------------------------------*
//* Level-4 Telco — TK5 environment check (pre-requisite)
//* Business: prerequisite before VSAM / daily batch (TELDAY01 chain)
//*----------------------------------------------------------------*
//STEP1    EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  LISTCAT
/*
//STEP2    EXEC PGM=IEFBR14
//SYSOUT   DD SYSOUT=*
