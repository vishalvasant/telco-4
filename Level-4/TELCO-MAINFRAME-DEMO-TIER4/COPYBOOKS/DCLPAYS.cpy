      *================================================================*
      * COPYBOOK: DCLPAYS                                              *
      * PURPOSE:  DCLGEN OUTPUT FOR PAYMENTS TABLE (DB2)              *
      *================================================================*
           EXEC SQL DECLARE TELDB.PAYMENTS TABLE
           ( PAYMENT_ID      CHAR(12)        NOT NULL,
             BILL_ID         CHAR(12)        NOT NULL,
             MSISDN          CHAR(15)        NOT NULL,
             PAY_AMOUNT      DECIMAL(9,2)    NOT NULL,
             PAY_METHOD      CHAR(2)         NOT NULL,
             PAY_DATE        DATE            NOT NULL,
             PAY_REF         CHAR(16)                ,
             AUTH_CODE       CHAR(8)                 ,
             STATUS_CODE     CHAR(2)         NOT NULL WITH DEFAULT 'PD',
             CREATED_TS      TIMESTAMP       NOT NULL WITH DEFAULT CURRENT TIMESTAMP
           ) END-EXEC.

       01  DCLP-PAYMENTS.
           10  DCLP-PAYMENT-ID         PIC X(12).
           10  DCLP-BILL-ID            PIC X(12).
           10  DCLP-MSISDN             PIC X(15).
           10  DCLP-PAY-AMOUNT         PIC S9(7)V99 COMP-3.
           10  DCLP-PAY-METHOD         PIC X(2).
           10  DCLP-PAY-DATE           PIC X(10).
           10  DCLP-PAY-REF            PIC X(16).
           10  DCLP-AUTH-CODE          PIC X(8).
           10  DCLP-STATUS-CODE        PIC X(2).
           10  DCLP-CREATED-TS         PIC X(26).
