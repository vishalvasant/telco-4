      *================================================================*
      * PROGRAM:  TELDSC01 (DISCALC)                                  *
      * PURPOSE:  DISCOUNT CALCULATOR - APPLIES PLAN DISCOUNTS        *
      *           THEN CALLS TELTAX01 FOR TAX COMPUTATION             *
      * CALLED BY: TELRAT01 (RATEENGN)                                *
      * CALLS:     TELTAX01 (TAXCALC) - LEVEL 3 OF CALL CHAIN        *
      *                                                                *
      * ANTI-PATTERN: CIRCULAR DYNAMIC CALL                           *
      *   This program DYNAMICALLY calls TELRAT01 when a promotional   *
      *   plan override is detected. Creates cycle:                    *
      *   TELRAT01 -> TELDSC01 -> (dynamic) TELRAT01                  *
      *   CAST shows this as a cyclic dependency in the call graph.   *
      *   The dynamic variable WS-PROMO-PGMNAME makes it unresolvable *
      *   by static analysis - CAST shows the call target as "?"      *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TELDSC01.
       AUTHOR. MAINFRAME-BILLING-TEAM.
       DATE-WRITTEN. 1999-02-15.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
           COPY ERRCODES.

       01  WS-PROMO-PGMNAME            PIC X(8).
       01  WS-PROMO-ACTIVE-FLAG        PIC X VALUE 'N'.
           88  WS-PROMO-ACTIVE         VALUE 'Y'.
       01  WS-PROMO-DISCOUNT           PIC S9(3)V99 COMP-3 VALUE ZERO.
       01  WS-LOYALTY-YEARS            PIC 9(3) COMP.
       01  WS-BUNDLE-DISCOUNT          PIC S9(3)V99 COMP-3 VALUE ZERO.
       01  WS-TOTAL-DISC-PCT           PIC S9(3)V99 COMP-3.

       LINKAGE SECTION.
       01  LS-RATED-OUTPUT.
           05  LD-MSISDN               PIC X(15).
           05  LD-PLAN-CODE            PIC X(8).
           05  LD-BASE-CHARGE          PIC S9(7)V99 COMP-3.
           05  LD-VOICE-CHARGE         PIC S9(7)V99 COMP-3.
           05  LD-DATA-CHARGE          PIC S9(7)V99 COMP-3.
           05  LD-SMS-CHARGE           PIC S9(5)V99 COMP-3.
           05  LD-SUBTOTAL             PIC S9(7)V99 COMP-3.
           05  LD-DISCOUNT             PIC S9(7)V99 COMP-3.
           05  LD-TAX                  PIC S9(5)V99 COMP-3.
           05  LD-TOTAL                PIC S9(7)V99 COMP-3.
           05  LD-PERIOD-START         PIC 9(6).
           05  LD-PERIOD-END           PIC 9(6).
           05  LD-CDR-COUNT            PIC 9(6) COMP.
           05  FILLER                  PIC X(70).
       01  LS-PLAN-REC.
           COPY PLANREC.

       PROCEDURE DIVISION USING LS-RATED-OUTPUT LS-PLAN-REC.
       MAIN-CONTROL.
           PERFORM APPLY-STANDARD-DISCOUNT
           PERFORM CHECK-PROMOTIONAL-OVERRIDE
           CALL 'TELTAX01' USING LS-RATED-OUTPUT LS-PLAN-REC
           GOBACK.

       APPLY-STANDARD-DISCOUNT.
           MOVE PLAN-DISCOUNT-PCT OF LS-PLAN-REC TO WS-TOTAL-DISC-PCT

      *    BUNDLE DISCOUNT: 3+ SERVICES = EXTRA 5%                    *
           IF LD-VOICE-CHARGE > 0 AND LD-DATA-CHARGE > 0
                                  AND LD-SMS-CHARGE > 0
               ADD 5.00 TO WS-TOTAL-DISC-PCT
           END-IF

           COMPUTE LD-DISCOUNT =
               LD-SUBTOTAL * (WS-TOTAL-DISC-PCT / 100).

      *----------------------------------------------------------------*
      * CHECK-PROMOTIONAL-OVERRIDE                                     *
      * ANTI-PATTERN: DYNAMIC CALL CREATES CIRCULAR DEPENDENCY        *
      *   WS-PROMO-PGMNAME is built from plan code at runtime.        *
      *   For GOLD and PLAT plans, it becomes 'TELRAT01'.             *
      *   CAST cannot resolve this target - shows as unknown dep.     *
      *   This IS a circular call: TELRAT01->TELDSC01->TELRAT01       *
      *----------------------------------------------------------------*
       CHECK-PROMOTIONAL-OVERRIDE.
           IF LD-PLAN-CODE(1:4) = 'GOLD'
              OR LD-PLAN-CODE(1:4) = 'PLAT'
               MOVE 'Y' TO WS-PROMO-ACTIVE-FLAG

      *        BUILD PROGRAM NAME DYNAMICALLY FROM PLAN               *
               STRING 'TELR' DELIMITED SIZE
                      'AT01' DELIMITED SIZE
                   INTO WS-PROMO-PGMNAME

      *        DYNAMIC CALL - TARGET IS VARIABLE, CAST MARKS AS '?'  *
               CALL WS-PROMO-PGMNAME
                   USING LS-RATED-OUTPUT LS-PLAN-REC
                   ON EXCEPTION
                       DISPLAY 'TELDSC01: PROMO CALL FAILED '
                               WS-PROMO-PGMNAME
               END-CALL
           END-IF.
