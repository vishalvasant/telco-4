      *================================================================*
      * COPYBOOK: BILLREC                                              *
      * PURPOSE:  BILL / INVOICE RECORD - VSAM KSDS KEY ON BILL-ID    *
      * SHARED BY: TELBIL01, TELEXT01, TELCICS2, TELCICS3, TELDISP01  *
      *================================================================*
       01  WS-BILL-RECORD.
           05  BILL-ID                     PIC X(12).
           05  BILL-MSISDN                 PIC X(15).
           05  BILL-ACCOUNT-NUM            PIC X(10).
           05  BILL-PERIOD-START           PIC 9(8).
           05  BILL-PERIOD-END             PIC 9(8).
           05  BILL-ISSUE-DATE             PIC 9(8).
           05  BILL-DUE-DATE               PIC 9(8).
           05  BILL-STATUS                 PIC X(2).
               88  BILL-OPEN               VALUE 'OP'.
               88  BILL-PAID               VALUE 'PD'.
               88  BILL-PARTIAL            VALUE 'PT'.
               88  BILL-OVERDUE            VALUE 'OD'.
               88  BILL-DISPUTED           VALUE 'DS'.
               88  BILL-WRITTEN-OFF        VALUE 'WO'.
           05  BILL-CHARGES.
               10  BILL-BASE-CHARGE        PIC S9(7)V99 COMP-3.
               10  BILL-VOICE-CHARGE       PIC S9(7)V99 COMP-3.
               10  BILL-DATA-CHARGE        PIC S9(7)V99 COMP-3.
               10  BILL-SMS-CHARGE         PIC S9(5)V99 COMP-3.
               10  BILL-ROAMING-CHARGE     PIC S9(7)V99 COMP-3.
               10  BILL-INTL-CHARGE        PIC S9(7)V99 COMP-3.
               10  BILL-OVERAGE-CHARGE     PIC S9(7)V99 COMP-3.
               10  BILL-ADJUSTMENT-AMT     PIC S9(7)V99 COMP-3.
               10  BILL-DISCOUNT-AMT       PIC S9(7)V99 COMP-3.
               10  BILL-TAX-FEDERAL        PIC S9(5)V99 COMP-3.
               10  BILL-TAX-STATE          PIC S9(5)V99 COMP-3.
               10  BILL-TAX-LOCAL          PIC S9(5)V99 COMP-3.
               10  BILL-SURCHARGE          PIC S9(5)V99 COMP-3.
           05  BILL-TOTAL-AMOUNT           PIC S9(7)V99 COMP-3.
           05  BILL-AMOUNT-PAID            PIC S9(7)V99 COMP-3.
           05  BILL-AMOUNT-DUE             PIC S9(7)V99 COMP-3.
           05  BILL-PAYMENT-DATE           PIC 9(8).
           05  BILL-PAYMENT-REF            PIC X(12).
           05  BILL-CDR-COUNT              PIC 9(6) COMP.
           05  BILL-VOICE-MINS-BILLED      PIC 9(6) COMP.
           05  BILL-DATA-MB-BILLED         PIC 9(8) COMP.
           05  BILL-SMS-COUNT-BILLED       PIC 9(5) COMP.
           05  BILL-PLAN-CODE              PIC X(8).
           05  BILL-GENERATED-BY           PIC X(8).
           05  BILL-GENERATED-DATE         PIC 9(8).
           05  BILL-GENERATED-TIME         PIC 9(6).
           05  FILLER                      PIC X(10).
