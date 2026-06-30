      *================================================================*
      * PROGRAM:  TELRAT01 (RATEENGN)                                 *
      * PURPOSE:  RATE ENGINE - MAIN ENTRY. READS PLAN TABLE,         *
      *           APPLIES BASE RATES, CALLS TAXCALC AND DISCALC.      *
      * CALLS:    TELTAX01 (TAXCALC), TELDSC01 (DISCALC)             *
      * CALLED BY: TELRAT01.JCL STEP010; TELDSC01 (DYNAMIC - CIRCULAR)*
      *                                                                *
      * ANTI-PATTERN 1: ALTER STATEMENT                               *
      *   ALTER APPLY-RATE-PARA TO PROCEED TO SPECIAL-RATE-CALC       *
      *   This dynamically changes the GO TO target at runtime.       *
      *   The effective target is INVISIBLE to static analysis.       *
      *   CAST marks APPLY-RATE-PARA as having unknown target.        *
      *   Occurs when plan code = 'ENT-UNLT' (enterprise unlimited)   *
      *                                                                *
      * ANTI-PATTERN 2: PART OF CIRCULAR CALL CHAIN                  *
      *   TELRAT01 -> TELTAX01 -> TELDSC01 -> (DYNAMIC CALL) TELRAT01 *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TELRAT01.
       AUTHOR. MAINFRAME-BILLING-TEAM.
       DATE-WRITTEN. 1997-06-01.

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT AGG-INPUT-FILE
               ASSIGN TO AGGINPUT
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-AGG-STATUS.
           SELECT RATED-OUTPUT-FILE
               ASSIGN TO RATOUTPT
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-RAT-STATUS.
           SELECT PLAN-VSAM-FILE
               ASSIGN TO PLANFILE
               ORGANIZATION IS INDEXED
               ACCESS MODE IS RANDOM
               RECORD KEY IS PLAN-CODE OF WS-PLAN-REC
               FILE STATUS IS WS-PLAN-STATUS.

       DATA DIVISION.
       FILE SECTION.
       FD  AGG-INPUT-FILE
           RECORD CONTAINS 150 CHARACTERS.
       01  AGG-INPUT-REC               PIC X(150).

       FD  RATED-OUTPUT-FILE
           RECORD CONTAINS 180 CHARACTERS.
       01  RATED-OUTPUT-REC            PIC X(180).

       FD  PLAN-VSAM-FILE
           RECORD CONTAINS 200 CHARACTERS.
       01  PLAN-VSAM-REC.
           COPY PLANREC.

       WORKING-STORAGE SECTION.
           COPY ERRCODES.
           COPY PLANREC.

       01  WS-AGG-STATUS               PIC X(2).
       01  WS-RAT-STATUS               PIC X(2).
       01  WS-PLAN-STATUS              PIC X(2).
       01  WS-EOF-FLAG                 PIC X VALUE 'N'.
           88  WS-EOF                  VALUE 'Y'.
       01  WS-RECORDS-RATED            PIC 9(9) COMP.
       01  WS-PLAN-REC.
           COPY PLANREC.

       01  WS-AGG-INPUT.
           05  AI-MSISDN               PIC X(15).
           05  AI-PERIOD-START         PIC 9(6).
           05  AI-PERIOD-END           PIC 9(6).
           05  AI-TOTAL-CHARGE         PIC S9(7)V99 COMP-3.
           05  AI-VOICE-MINS           PIC 9(6) COMP.
           05  AI-DATA-MB              PIC 9(8) COMP.
           05  AI-SMS-COUNT            PIC 9(5) COMP.
           05  AI-CDR-COUNT            PIC 9(6) COMP.
           05  FILLER                  PIC X(39).

       01  WS-RATED-OUTPUT.
           05  RO-MSISDN               PIC X(15).
           05  RO-PLAN-CODE            PIC X(8).
           05  RO-BASE-CHARGE          PIC S9(7)V99 COMP-3.
           05  RO-VOICE-CHARGE         PIC S9(7)V99 COMP-3.
           05  RO-DATA-CHARGE          PIC S9(7)V99 COMP-3.
           05  RO-SMS-CHARGE           PIC S9(5)V99 COMP-3.
           05  RO-SUBTOTAL             PIC S9(7)V99 COMP-3.
           05  RO-DISCOUNT             PIC S9(7)V99 COMP-3.
           05  RO-TAX                  PIC S9(5)V99 COMP-3.
           05  RO-TOTAL                PIC S9(7)V99 COMP-3.
           05  RO-PERIOD-START         PIC 9(6).
           05  RO-PERIOD-END           PIC 9(6).
           05  RO-CDR-COUNT            PIC 9(6) COMP.
           05  FILLER                  PIC X(70).

       01  WS-VOICE-OVERAGE-MINS       PIC 9(6) COMP.
       01  WS-DATA-OVERAGE-MB          PIC 9(8) COMP.
       01  WS-SMS-OVERAGE              PIC 9(5) COMP.
       01  WS-CALL-TAXCALC             PIC X(8) VALUE 'TELTAX01'.
       01  WS-CALL-DISCALC             PIC X(8) VALUE 'TELDSC01'.

       PROCEDURE DIVISION.
       MAIN-CONTROL.
           PERFORM INITIALIZE-PROGRAM
           PERFORM PROCESS-AGGREGATES UNTIL WS-EOF
           PERFORM TERMINATE-PROGRAM
           STOP RUN.

       INITIALIZE-PROGRAM.
           MOVE 'N'  TO WS-EOF-FLAG
           MOVE ZERO TO WS-RECORDS-RATED
           OPEN INPUT  AGG-INPUT-FILE
           OPEN OUTPUT RATED-OUTPUT-FILE
           OPEN INPUT  PLAN-VSAM-FILE.

       PROCESS-AGGREGATES.
           READ AGG-INPUT-FILE INTO WS-AGG-INPUT
           IF WS-AGG-STATUS = '10'
               SET WS-EOF TO TRUE
           ELSE IF WS-AGG-STATUS = '00'
               PERFORM RATE-ONE-SUBSCRIBER
               ADD 1 TO WS-RECORDS-RATED
           END-IF.

       RATE-ONE-SUBSCRIBER.
           INITIALIZE WS-RATED-OUTPUT
           MOVE AI-MSISDN          TO RO-MSISDN
           MOVE AI-PERIOD-START    TO RO-PERIOD-START
           MOVE AI-PERIOD-END      TO RO-PERIOD-END
           MOVE AI-CDR-COUNT       TO RO-CDR-COUNT

      *    LOOK UP SUBSCRIBER PLAN (SIMPLIFIED - REAL VERSION JOINS DB2)
           PERFORM LOOKUP-PLAN-RECORD
           IF WS-FS-NOT-FOUND
               DISPLAY 'TELRAT01: PLAN NOT FOUND FOR ' AI-MSISDN
               MOVE 'BASIC-00' TO PLAN-CODE OF WS-PLAN-REC
               PERFORM LOOKUP-PLAN-RECORD
           END-IF
           MOVE PLAN-CODE OF WS-PLAN-REC TO RO-PLAN-CODE
           MOVE PLAN-MONTHLY-FEE         TO RO-BASE-CHARGE

      *    APPLY ALTER-BASED RATE OVERRIDE FOR ENTERPRISE PLANS        *
           IF PLAN-CODE OF WS-PLAN-REC = 'ENT-UNLT'
      *        ALTER STATEMENT - DYNAMICALLY CHANGES GO TO TARGET      *
      *        CAST CANNOT RESOLVE THIS AT ANALYSIS TIME               *
               ALTER APPLY-RATE-PARA TO PROCEED TO SPECIAL-RATE-CALC
           END-IF

      *    COMPUTE VOICE CHARGES                                        *
       APPLY-RATE-PARA.
           GO TO STANDARD-RATE-CALC.

       STANDARD-RATE-CALC.
           IF AI-VOICE-MINS > PLAN-VOICE-INCL-MINS OF WS-PLAN-REC
               SUBTRACT PLAN-VOICE-INCL-MINS OF WS-PLAN-REC
                       FROM AI-VOICE-MINS
                       GIVING WS-VOICE-OVERAGE-MINS
               COMPUTE RO-VOICE-CHARGE =
                   WS-VOICE-OVERAGE-MINS *
                   PLAN-VOICE-LOCAL-RATE OF WS-PLAN-REC
           ELSE
               MOVE ZERO TO RO-VOICE-CHARGE
           END-IF
           IF AI-DATA-MB > PLAN-DATA-INCL-MB OF WS-PLAN-REC
               SUBTRACT PLAN-DATA-INCL-MB OF WS-PLAN-REC
                       FROM AI-DATA-MB
                       GIVING WS-DATA-OVERAGE-MB
               COMPUTE RO-DATA-CHARGE =
                   WS-DATA-OVERAGE-MB *
                   PLAN-DATA-OVERAGE-RATE OF WS-PLAN-REC
           ELSE
               MOVE ZERO TO RO-DATA-CHARGE
           END-IF
           GO TO COMPUTE-SUBTOTAL.

       SPECIAL-RATE-CALC.
      *    ENTERPRISE UNLIMITED - ZERO OVERAGE CHARGES                 *
           MOVE ZERO               TO RO-VOICE-CHARGE
           MOVE ZERO               TO RO-DATA-CHARGE
           MOVE ZERO               TO RO-SMS-CHARGE.

       COMPUTE-SUBTOTAL.
           COMPUTE RO-SUBTOTAL = RO-BASE-CHARGE + RO-VOICE-CHARGE
                                + RO-DATA-CHARGE + RO-SMS-CHARGE

      *    CALL DISCOUNT CALCULATOR (WHICH CALLS TAX, WHICH CALLS BACK)*
           CALL WS-CALL-DISCALC USING WS-RATED-OUTPUT WS-PLAN-REC

           PERFORM WRITE-RATED-RECORD.

       LOOKUP-PLAN-RECORD.
           READ PLAN-VSAM-FILE INTO WS-PLAN-REC
               KEY IS PLAN-CODE OF WS-PLAN-REC
           EVALUATE WS-PLAN-STATUS
               WHEN '00'
                   CONTINUE
               WHEN '23'
                   SET WS-FS-NOT-FOUND TO TRUE
               WHEN OTHER
                   DISPLAY 'TELRAT01: PLAN VSAM ERR ' WS-PLAN-STATUS
           END-EVALUATE.

       WRITE-RATED-RECORD.
           WRITE RATED-OUTPUT-REC FROM WS-RATED-OUTPUT.

       TERMINATE-PROGRAM.
           CLOSE AGG-INPUT-FILE RATED-OUTPUT-FILE PLAN-VSAM-FILE
           DISPLAY 'TELRAT01: RECORDS RATED=' WS-RECORDS-RATED.
