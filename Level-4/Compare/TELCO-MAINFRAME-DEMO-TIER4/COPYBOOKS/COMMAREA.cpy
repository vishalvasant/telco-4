      *================================================================*
      * COPYBOOK: COMMAREA                                             *
      * PURPOSE:  CICS COMMAREA - SHARED ACROSS 3-SCREEN DIALOG       *
      *           SCREEN 1 (INQUIRY) -> SCREEN 2 (PAYMENT) ->         *
      *           SCREEN 3 (CONFIRMATION)                              *
      * LENGTH:   512 BYTES FIXED                                      *
      *================================================================*
       01  WS-COMMAREA.
           05  CA-TRANSACTION-ID           PIC X(4).
           05  CA-RETURN-TRANS             PIC X(4).
           05  CA-SCREEN-NUM               PIC 9(2).
               88  CA-SCREEN-INQUIRY       VALUE 01.
               88  CA-SCREEN-PAYMENT       VALUE 02.
               88  CA-SCREEN-CONFIRM       VALUE 03.
           05  CA-FUNCTION-CODE            PIC X(4).
               88  CA-FUNC-NEW             VALUE 'NEW '.
               88  CA-FUNC-RETRY           VALUE 'RTRY'.
               88  CA-FUNC-CONFIRM         VALUE 'CONF'.
               88  CA-FUNC-CANCEL          VALUE 'CANC'.
           05  CA-RETURN-CODE              PIC 9(4).
               88  CA-OK                   VALUE 0000.
               88  CA-NOT-FOUND            VALUE 0004.
               88  CA-DUP-KEY              VALUE 0008.
               88  CA-INVALID-DATA         VALUE 0012.
               88  CA-DB-ERROR             VALUE 0016.
               88  CA-TIMEOUT              VALUE 0020.
           05  CA-ERROR-MESSAGE            PIC X(60).
           05  CA-SUBSCRIBER-DATA.
               10  CA-MSISDN               PIC X(15).
               10  CA-ACCOUNT-NUM          PIC X(10).
               10  CA-SUBSCRIBER-NAME      PIC X(45).
               10  CA-PLAN-CODE            PIC X(8).
               10  CA-CURRENT-BALANCE      PIC S9(7)V99 COMP-3.
               10  CA-STATUS-CODE          PIC X(2).
           05  CA-BILL-DATA.
               10  CA-BILL-ID              PIC X(12).
               10  CA-BILL-PERIOD          PIC X(17).
               10  CA-BILL-AMOUNT          PIC S9(7)V99 COMP-3.
               10  CA-AMOUNT-DUE           PIC S9(7)V99 COMP-3.
               10  CA-DUE-DATE             PIC 9(8).
               10  CA-BILL-STATUS          PIC X(2).
           05  CA-PAYMENT-DATA.
               10  CA-PAY-AMOUNT           PIC S9(7)V99 COMP-3.
               10  CA-PAY-METHOD           PIC X(2).
                   88  CA-PAY-CREDIT       VALUE 'CC'.
                   88  CA-PAY-DEBIT        VALUE 'DC'.
                   88  CA-PAY-ACH          VALUE 'AC'.
               10  CA-PAY-REFERENCE        PIC X(16).
               10  CA-PAY-AUTH-CODE        PIC X(8).
               10  CA-PAY-TIMESTAMP        PIC X(20).
           05  CA-AUDIT-TRAIL.
               10  CA-USER-ID              PIC X(8).
               10  CA-TERMINAL-ID          PIC X(4).
               10  CA-ENTRY-TIMESTAMP      PIC X(20).
           05  FILLER                      PIC X(82).
