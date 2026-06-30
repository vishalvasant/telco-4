      *================================================================*
      * PROGRAM:  TELDEAD2                                             *
      * PURPOSE:  CREDIT SCORING MODULE - ORIGINALLY COMPUTED CREDIT  *
      *           SCORES FOR NEW SUBSCRIBERS AT ACTIVATION            *
      * DEAD CODE: ENTIRE PROGRAM IS DEAD                             *
      *   TELDEAD2 is listed in JES2 JOBLIB but never referenced in   *
      *   any current JCL job stream. It appears in CAST's call graph  *
      *   as a disconnected node - no callers, no job references.     *
      *   Credit scoring was moved to an external service in 2012 but *
      *   this program was never decommissioned. Still compiles,      *
      *   still deployed to production load library.                  *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TELDEAD2.
       AUTHOR. CREDIT-TEAM.
       DATE-WRITTEN. 2008-04-15.
       DATE-COMPILED.

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT APPLICANT-FILE
               ASSIGN TO APPLICNT
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-APP-STATUS.
           SELECT SCORE-OUTPUT-FILE
               ASSIGN TO SCOREOUT
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-SCR-STATUS.

       DATA DIVISION.
       FILE SECTION.
       FD  APPLICANT-FILE
           RECORD CONTAINS 300 CHARACTERS.
       01  APPLICANT-REC               PIC X(300).

       FD  SCORE-OUTPUT-FILE
           RECORD CONTAINS 50 CHARACTERS.
       01  SCORE-OUTPUT-REC            PIC X(50).

       WORKING-STORAGE SECTION.
           COPY ERRCODES.

       01  WS-APP-STATUS               PIC X(2).
       01  WS-SCR-STATUS               PIC X(2).
       01  WS-EOF-FLAG                 PIC X VALUE 'N'.
           88  WS-EOF                  VALUE 'Y'.

       01  WS-APPLICANT.
           05  APP-MSISDN              PIC X(15).
           05  APP-SSN                 PIC X(9).
           05  APP-ANNUAL-INCOME       PIC 9(9) COMP.
           05  APP-EXISTING-DEBT       PIC 9(9) COMP.
           05  APP-YEARS-EMPLOYED      PIC 9(2).
           05  APP-PRIOR-DEFAULTS      PIC 9(2).
           05  FILLER                  PIC X(258).

       01  WS-CREDIT-SCORE             PIC 9(3).
       01  WS-INCOME-SCORE             PIC 9(3).
       01  WS-DEBT-RATIO               PIC S9(3)V99 COMP-3.
       01  WS-RISK-BAND                PIC X(1).
           88  WS-LOW-RISK             VALUE 'L'.
           88  WS-MED-RISK             VALUE 'M'.
           88  WS-HIGH-RISK            VALUE 'H'.

       01  WS-SCORE-RECORD.
           05  SR-MSISDN               PIC X(15).
           05  SR-CREDIT-SCORE         PIC 9(3).
           05  SR-RISK-BAND            PIC X(1).
           05  SR-CREDIT-LIMIT         PIC 9(7).
           05  SR-APPROVED-FLAG        PIC X(1).
           05  FILLER                  PIC X(23).

       PROCEDURE DIVISION.
       MAIN-CONTROL.
           PERFORM INITIALIZE-PROGRAM
           PERFORM PROCESS-APPLICANTS UNTIL WS-EOF
           PERFORM TERMINATE-PROGRAM
           STOP RUN.

       INITIALIZE-PROGRAM.
           MOVE 'N' TO WS-EOF-FLAG
           OPEN INPUT  APPLICANT-FILE
           OPEN OUTPUT SCORE-OUTPUT-FILE.

       PROCESS-APPLICANTS.
           READ APPLICANT-FILE INTO WS-APPLICANT
           IF WS-APP-STATUS = '10'
               SET WS-EOF TO TRUE
           ELSE IF WS-APP-STATUS = '00'
               PERFORM COMPUTE-CREDIT-SCORE
               PERFORM WRITE-SCORE-RECORD
           END-IF.

       COMPUTE-CREDIT-SCORE.
           IF APP-ANNUAL-INCOME > ZERO
               COMPUTE WS-DEBT-RATIO =
                   APP-EXISTING-DEBT / APP-ANNUAL-INCOME
           ELSE
               MOVE 1.00 TO WS-DEBT-RATIO
           END-IF
           COMPUTE WS-INCOME-SCORE =
               FUNCTION MIN(APP-ANNUAL-INCOME / 1000, 300)
           COMPUTE WS-CREDIT-SCORE =
               WS-INCOME-SCORE +
               (APP-YEARS-EMPLOYED * 5) -
               (APP-PRIOR-DEFAULTS * 50) -
               (WS-DEBT-RATIO * 100)
           IF WS-CREDIT-SCORE < 0
               MOVE 0 TO WS-CREDIT-SCORE
           ELSE IF WS-CREDIT-SCORE > 850
               MOVE 850 TO WS-CREDIT-SCORE
           END-IF
           EVALUATE TRUE
               WHEN WS-CREDIT-SCORE >= 700
                   SET WS-LOW-RISK TO TRUE
                   MOVE 'Y'  TO SR-APPROVED-FLAG
                   COMPUTE SR-CREDIT-LIMIT = WS-CREDIT-SCORE * 50
               WHEN WS-CREDIT-SCORE >= 550
                   SET WS-MED-RISK TO TRUE
                   MOVE 'Y'  TO SR-APPROVED-FLAG
                   COMPUTE SR-CREDIT-LIMIT = WS-CREDIT-SCORE * 20
               WHEN OTHER
                   SET WS-HIGH-RISK TO TRUE
                   MOVE 'N'  TO SR-APPROVED-FLAG
                   MOVE ZERO TO SR-CREDIT-LIMIT
           END-EVALUATE
           MOVE WS-RISK-BAND TO SR-RISK-BAND
           MOVE WS-CREDIT-SCORE TO SR-CREDIT-SCORE.

       WRITE-SCORE-RECORD.
           MOVE APP-MSISDN TO SR-MSISDN
           WRITE SCORE-OUTPUT-REC FROM WS-SCORE-RECORD.

       TERMINATE-PROGRAM.
           CLOSE APPLICANT-FILE SCORE-OUTPUT-FILE
           DISPLAY 'TELDEAD2: COMPLETE (NO ACTIVE JCL CALLS THIS PGM)'.
