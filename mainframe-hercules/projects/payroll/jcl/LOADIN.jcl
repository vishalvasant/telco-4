//LOADIN   JOB (ACCT),'LOAD PAYROLL INPUT',CLASS=A,MSGCLASS=X,
//             NOTIFY=&SYSUID
//*----------------------------------------------------------------*
//* Load sample employee master records into &SYSUID..INPUT(EMPIN)
//* Submit after ALLOC.jcl
//*----------------------------------------------------------------*
//COPYIN   EXEC PGM=IEBGENER
//SYSPRINT DD SYSOUT=*
//SYSUT1   DD *
00001 John Smith          0050000  010  010
00002 Alice Johnson       0070000  015  015
00003 Robert White        0060000  005  012
00004 Mary Thomas         0080000  008  020
/*
//SYSUT2   DD DSN=&SYSUID..INPUT(EMPIN),DISP=SHR
//SYSIN    DD DUMMY
