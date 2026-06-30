      *================================================================*
      * COPYBOOK: SUBRECRD                                             *
      * PURPOSE:  SUBSCRIBER MASTER RECORD - VSAM KSDS KEY ON MSISDN  *
      * SHARED BY: TELCDR01, TELAGG01, TELRAT01, TELBIL01, TELEXT01   *
      *            TELCICS1, TELCICS2, TELPAY01, TELDISP01            *
      *================================================================*
       01  WS-SUBSCRIBER-RECORD.
           05  SUB-MSISDN                  PIC X(15).
               88  SUB-MSISDN-VALID        VALUE '1' THRU '9'.
           05  SUB-ACCOUNT-NUM             PIC X(10).
           05  SUB-LAST-NAME               PIC X(25).
           05  SUB-FIRST-NAME              PIC X(20).
           05  SUB-ADDRESS.
               10  SUB-STREET              PIC X(40).
               10  SUB-CITY                PIC X(20).
               10  SUB-STATE               PIC X(2).
               10  SUB-ZIP                 PIC X(10).
           05  SUB-PLAN-CODE               PIC X(8).
               88  SUB-PLAN-BASIC          VALUE 'BASIC-00'.
               88  SUB-PLAN-SILVER         VALUE 'SILV-100'.
               88  SUB-PLAN-GOLD           VALUE 'GOLD-200'.
               88  SUB-PLAN-PLAT           VALUE 'PLAT-500'.
               88  SUB-PLAN-ENT            VALUE 'ENT-UNLT'.
           05  SUB-STATUS-CODE             PIC X(2).
               88  SUB-ACTIVE              VALUE 'AC'.
               88  SUB-SUSPENDED           VALUE 'SU'.
               88  SUB-TERMINATED          VALUE 'TR'.
               88  SUB-PENDING             VALUE 'PE'.
           05  SUB-ACTIVATION-DATE         PIC 9(8).
           05  SUB-EXPIRY-DATE             PIC 9(8).
           05  SUB-CREDIT-LIMIT            PIC S9(7)V99 COMP-3.
           05  SUB-CURRENT-BALANCE         PIC S9(7)V99 COMP-3.
           05  SUB-BILLING-DAY             PIC 9(2).
               88  SUB-BILL-DAY-VALID      VALUES 1 THRU 28.
           05  SUB-TAX-EXEMPT-FLAG         PIC X(1).
               88  SUB-TAX-EXEMPT          VALUE 'Y'.
               88  SUB-TAX-LIABLE          VALUE 'N'.
           05  SUB-ROAMING-ENABLED         PIC X(1).
               88  SUB-ROAMING-YES         VALUE 'Y'.
               88  SUB-ROAMING-NO          VALUE 'N'.
           05  SUB-DATA-ALLOWANCE-MB       PIC 9(8) COMP.
           05  SUB-DATA-USED-MB            PIC 9(8) COMP.
           05  SUB-VOICE-MINUTES-ALLOW     PIC 9(6) COMP.
           05  SUB-VOICE-MINUTES-USED      PIC 9(6) COMP.
           05  SUB-SMS-ALLOWANCE           PIC 9(5) COMP.
           05  SUB-SMS-USED                PIC 9(5) COMP.
           05  SUB-LAST-UPDATED            PIC 9(8).
           05  SUB-LAST-UPDATED-TIME       PIC 9(6).
           05  SUB-RECORD-VERSION          PIC 9(4) COMP.
           05  FILLER                      PIC X(20).
