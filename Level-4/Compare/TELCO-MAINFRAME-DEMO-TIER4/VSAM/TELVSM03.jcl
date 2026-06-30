//TELVSM03 JOB (TELCO,VSAM),'DEFINE BILL + PAYMENT VSAM',
//             CLASS=A,MSGCLASS=X,MSGLEVEL=(1,1)
//*
//* JOB:     TELVSM03
//* PURPOSE: DEFINE BILL MASTER KSDS AND PAYMENT MASTER KSDS
//*
//STEP010  EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  DELETE TELCO.BILL.MASTER.KSDS CLUSTER PURGE
  SET MAXCC = 0

  DEFINE CLUSTER -
    (NAME(TELCO.BILL.MASTER.KSDS)  -
     INDEXED                        -
     KEYS(12 0)                     -  /* BILL-ID 12 BYTES AT OFFSET 0 */
     RECORDSIZE(250 250)            -
     CYLINDERS(300 60)              -
     FREESPACE(10 5)                -
     SHAREOPTIONS(2 3)              -
     OWNER(TELCO)                   -
     CATALOG(TELCO.UCAT))           -
   DATA -
    (NAME(TELCO.BILL.MASTER.KSDS.DATA)) -
   INDEX -
    (NAME(TELCO.BILL.MASTER.KSDS.INDEX) -
     CYLINDERS(10 2))

  DELETE TELCO.PAYMENT.MASTER.KSDS CLUSTER PURGE
  SET MAXCC = 0

  DEFINE CLUSTER -
    (NAME(TELCO.PAYMENT.MASTER.KSDS) -
     INDEXED                          -
     KEYS(12 0)                       -  /* PAY-ID 12 BYTES AT OFFSET 0 */
     RECORDSIZE(150 150)              -
     CYLINDERS(100 20)                -
     FREESPACE(10 5)                  -
     SHAREOPTIONS(2 3)                -
     OWNER(TELCO)                     -
     CATALOG(TELCO.UCAT))             -
   DATA -
    (NAME(TELCO.PAYMENT.MASTER.KSDS.DATA)) -
   INDEX -
    (NAME(TELCO.PAYMENT.MASTER.KSDS.INDEX) -
     CYLINDERS(5 1))
