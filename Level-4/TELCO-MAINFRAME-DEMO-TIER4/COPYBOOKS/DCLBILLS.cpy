      *================================================================*
      * COPYBOOK: DCLBILLS                                             *
      * PURPOSE:  DCLGEN OUTPUT FOR BILLS TABLE (DB2)                 *
      *================================================================*
           EXEC SQL DECLARE TELDB.BILLS TABLE
           ( BILL_ID          CHAR(12)        NOT NULL,
             MSISDN           CHAR(15)        NOT NULL,
             ACCOUNT_NUM      CHAR(10)        NOT NULL,
             PERIOD_START     DATE            NOT NULL,
             PERIOD_END       DATE            NOT NULL,
             ISSUE_DATE       DATE            NOT NULL,
             DUE_DATE         DATE            NOT NULL,
             STATUS_CODE      CHAR(2)         NOT NULL WITH DEFAULT,
             BASE_CHARGE      DECIMAL(9,2)    NOT NULL WITH DEFAULT,
             VOICE_CHARGE     DECIMAL(9,2)    NOT NULL WITH DEFAULT,
             DATA_CHARGE      DECIMAL(9,2)    NOT NULL WITH DEFAULT,
             TOTAL_AMOUNT     DECIMAL(9,2)    NOT NULL WITH DEFAULT,
             AMOUNT_PAID      DECIMAL(9,2)    NOT NULL WITH DEFAULT,
             AMOUNT_DUE       DECIMAL(9,2)    NOT NULL WITH DEFAULT,
             CDR_COUNT        INTEGER         NOT NULL WITH DEFAULT,
             CREATED_TS       TIMESTAMP       NOT NULL WITH DEFAULT
           ) END-EXEC.

       01  DCLB-BILLS.
           10  DCLB-BILL-ID            PIC X(12).
           10  DCLB-MSISDN             PIC X(15).
           10  DCLB-ACCOUNT-NUM        PIC X(10).
           10  DCLB-PERIOD-START       PIC X(10).
           10  DCLB-PERIOD-END         PIC X(10).
           10  DCLB-ISSUE-DATE         PIC X(10).
           10  DCLB-DUE-DATE           PIC X(10).
           10  DCLB-STATUS-CODE        PIC X(2).
           10  DCLB-BASE-CHARGE        PIC S9(7)V99 COMP-3.
           10  DCLB-VOICE-CHARGE       PIC S9(7)V99 COMP-3.
           10  DCLB-DATA-CHARGE        PIC S9(7)V99 COMP-3.
           10  DCLB-TOTAL-AMOUNT       PIC S9(7)V99 COMP-3.
           10  DCLB-AMOUNT-PAID        PIC S9(7)V99 COMP-3.
           10  DCLB-AMOUNT-DUE         PIC S9(7)V99 COMP-3.
           10  DCLB-CDR-COUNT          PIC S9(9) COMP.
           10  DCLB-CREATED-TS         PIC X(26).
