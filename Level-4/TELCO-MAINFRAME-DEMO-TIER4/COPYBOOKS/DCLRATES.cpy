      *================================================================*
      * COPYBOOK: DCLRATES                                             *
      * PURPOSE:  DCLGEN OUTPUT FOR RATE_PLANS TABLE (DB2)            *
      *================================================================*
           EXEC SQL DECLARE TELDB.RATE_PLANS TABLE
           ( PLAN_CODE        CHAR(8)         NOT NULL,
             PLAN_DESC        VARCHAR(40)     NOT NULL,
             MONTHLY_FEE      DECIMAL(7,2)    NOT NULL,
             VOICE_LOCAL_RATE DECIMAL(5,4)    NOT NULL WITH DEFAULT,
             VOICE_LD_RATE    DECIMAL(5,4)    NOT NULL WITH DEFAULT,
             DATA_INCL_MB     INTEGER         NOT NULL WITH DEFAULT,
             DATA_OVERAGE_RT  DECIMAL(7,5)    NOT NULL WITH DEFAULT,
             SMS_INCLUDED     INTEGER         NOT NULL WITH DEFAULT,
             DISCOUNT_PCT     DECIMAL(5,2)    NOT NULL WITH DEFAULT,
             TAX_CODE         CHAR(4)         NOT NULL WITH DEFAULT,
             EFFECTIVE_DATE   DATE            NOT NULL,
             STATUS_CODE      CHAR(2)         NOT NULL WITH DEFAULT
           ) END-EXEC.

       01  DCLR-RATE-PLANS.
           10  DCLR-PLAN-CODE          PIC X(8).
           10  DCLR-PLAN-DESC.
               49  DCLR-DESC-LEN       PIC S9(4) COMP.
               49  DCLR-DESC-TEXT      PIC X(40).
           10  DCLR-MONTHLY-FEE        PIC S9(5)V99 COMP-3.
           10  DCLR-VOICE-LOCAL-RATE   PIC S9(3)V9(4) COMP-3.
           10  DCLR-VOICE-LD-RATE      PIC S9(3)V9(4) COMP-3.
           10  DCLR-DATA-INCL-MB       PIC S9(9) COMP.
           10  DCLR-DATA-OVERAGE-RT    PIC S9(5)V9(5) COMP-3.
           10  DCLR-SMS-INCLUDED       PIC S9(9) COMP.
           10  DCLR-DISCOUNT-PCT       PIC S9(3)V99 COMP-3.
           10  DCLR-TAX-CODE           PIC X(4).
           10  DCLR-EFFECTIVE-DATE     PIC X(10).
           10  DCLR-STATUS-CODE        PIC X(2).
