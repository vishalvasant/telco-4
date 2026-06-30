//TELGDG01 JOB (ACCT),'GDG CATALOG LAB',CLASS=A,MSGCLASS=X,
//             NOTIFY=HERC01
//*----------------------------------------------------------------*
//* Level-4 — TK5 lab for JCL/TELGDG01.jcl (month-end archival)
//* Business: Month-End Close — GDG archive rotation
//* TK5: LISTCAT GDG (full DEFINE GDG = reference on z/OS)
//*----------------------------------------------------------------*
//STEP010  EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  LISTCAT GDG
/*
//STEP020  EXEC PGM=IEFBR14
//SYSOUT   DD SYSOUT=*
