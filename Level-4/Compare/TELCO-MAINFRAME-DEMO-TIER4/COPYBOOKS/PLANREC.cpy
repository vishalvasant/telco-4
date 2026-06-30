      *================================================================*
      * COPYBOOK: PLANREC                                              *
      * PURPOSE:  RATE PLAN / TARIFF RECORD                           *
      * SHARED BY: TELRAT01, TELTAX01, TELDSC01, TELBIL01            *
      *================================================================*
       01  WS-PLAN-RECORD.
           05  PLAN-CODE                   PIC X(8).
           05  PLAN-DESCRIPTION            PIC X(40).
           05  PLAN-MONTHLY-FEE            PIC S9(5)V99 COMP-3.
           05  PLAN-VOICE-RATE.
               10  PLAN-VOICE-LOCAL-RATE   PIC S9(3)V9(4) COMP-3.
               10  PLAN-VOICE-LD-RATE      PIC S9(3)V9(4) COMP-3.
               10  PLAN-VOICE-INTL-RATE    PIC S9(3)V9(4) COMP-3.
               10  PLAN-VOICE-INCL-MINS    PIC 9(5) COMP.
           05  PLAN-DATA-RATE.
               10  PLAN-DATA-INCL-MB       PIC 9(8) COMP.
               10  PLAN-DATA-OVERAGE-RATE  PIC S9(3)V9(5) COMP-3.
               10  PLAN-DATA-THROTTLE-MB   PIC 9(8) COMP.
           05  PLAN-SMS-RATE.
               10  PLAN-SMS-INCLUDED       PIC 9(5) COMP.
               10  PLAN-SMS-OVERAGE-RATE   PIC S9(3)V9(4) COMP-3.
           05  PLAN-ROAMING-RATE.
               10  PLAN-ROAM-VOICE-RATE    PIC S9(3)V9(4) COMP-3.
               10  PLAN-ROAM-DATA-RATE     PIC S9(3)V9(4) COMP-3.
           05  PLAN-DISCOUNT-PCT           PIC S9(3)V99 COMP-3.
           05  PLAN-TAX-CODE               PIC X(4).
               88  PLAN-TAX-STANDARD       VALUE 'STD '.
               88  PLAN-TAX-REDUCED        VALUE 'RED '.
               88  PLAN-TAX-EXEMPT         VALUE 'EXM '.
           05  PLAN-EFFECTIVE-DATE         PIC 9(8).
           05  PLAN-EXPIRY-DATE            PIC 9(8).
           05  PLAN-STATUS                 PIC X(2).
               88  PLAN-ACTIVE             VALUE 'AC'.
               88  PLAN-DISCONTINUED       VALUE 'DC'.
           05  FILLER                      PIC X(14).
