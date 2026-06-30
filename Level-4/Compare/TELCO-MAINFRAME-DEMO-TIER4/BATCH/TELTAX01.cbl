      *================================================================*
      * PROGRAM:  TELTAX01 (TAXCALC)                                  *
      * PURPOSE:  TAX CALCULATOR - APPLIES FEDERAL, STATE, LOCAL TAX  *
      * CALLED BY: TELRAT01 (via TELDSC01)                            *
      * CALLS:     TELDSC01 (DISCALC) - LEVEL 2 OF CALL CHAIN        *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TELTAX01.
       AUTHOR. MAINFRAME-BILLING-TEAM.
       DATE-WRITTEN. 1997-06-01.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
           COPY ERRCODES.

       01  WS-TAX-FEDERAL-RATE         PIC S9(3)V9(4) COMP-3
                                       VALUE 0.0525.
       01  WS-TAX-STATE-RATE           PIC S9(3)V9(4) COMP-3
                                       VALUE 0.0400.
       01  WS-TAX-LOCAL-RATE           PIC S9(3)V9(4) COMP-3
                                       VALUE 0.0125.
       01  WS-TAX-USF-RATE             PIC S9(3)V9(4) COMP-3
                                       VALUE 0.0185.
       01  WS-TAX-E911-FLAT            PIC S9(3)V99   COMP-3
                                       VALUE 0.75.
       01  WS-TAXABLE-BASE             PIC S9(7)V99   COMP-3.

       LINKAGE SECTION.
       01  LS-RATED-OUTPUT.
           05  LR-MSISDN               PIC X(15).
           05  LR-PLAN-CODE            PIC X(8).
           05  LR-BASE-CHARGE          PIC S9(7)V99 COMP-3.
           05  LR-VOICE-CHARGE         PIC S9(7)V99 COMP-3.
           05  LR-DATA-CHARGE          PIC S9(7)V99 COMP-3.
           05  LR-SMS-CHARGE           PIC S9(5)V99 COMP-3.
           05  LR-SUBTOTAL             PIC S9(7)V99 COMP-3.
           05  LR-DISCOUNT             PIC S9(7)V99 COMP-3.
           05  LR-TAX                  PIC S9(5)V99 COMP-3.
           05  LR-TOTAL                PIC S9(7)V99 COMP-3.
           05  LR-PERIOD-START         PIC 9(6).
           05  LR-PERIOD-END           PIC 9(6).
           05  LR-CDR-COUNT            PIC 9(6) COMP.
           05  FILLER                  PIC X(70).
       01  LS-PLAN-REC.
           COPY PLANREC.

       PROCEDURE DIVISION USING LS-RATED-OUTPUT LS-PLAN-REC.
       MAIN-CONTROL.
           PERFORM APPLY-TAX-CALCULATIONS
           GOBACK.

       APPLY-TAX-CALCULATIONS.
           COMPUTE WS-TAXABLE-BASE =
               LR-SUBTOTAL - LR-DISCOUNT

           EVALUATE PLAN-TAX-CODE OF LS-PLAN-REC
               WHEN 'EXM '
                   MOVE ZEROS TO LR-TAX
               WHEN 'RED '
                   COMPUTE LR-TAX =
                       WS-TAXABLE-BASE * WS-TAX-FEDERAL-RATE * 0.5
               WHEN OTHER
                   COMPUTE LR-TAX =
                       (WS-TAXABLE-BASE * WS-TAX-FEDERAL-RATE) +
                       (WS-TAXABLE-BASE * WS-TAX-STATE-RATE)   +
                       (WS-TAXABLE-BASE * WS-TAX-LOCAL-RATE)   +
                       (WS-TAXABLE-BASE * WS-TAX-USF-RATE)     +
                       WS-TAX-E911-FLAT
           END-EVALUATE

           COMPUTE LR-TOTAL =
               LR-SUBTOTAL - LR-DISCOUNT + LR-TAX.
