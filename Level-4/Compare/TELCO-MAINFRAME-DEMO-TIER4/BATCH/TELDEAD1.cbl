      *================================================================*
      * PROGRAM:  TELDEAD1                                             *
      * PURPOSE:  INTERNATIONAL ROAMING RATER - PROCESSES ROAMING     *
      *           CDRs FOR INTERNATIONAL SETTLEMENTS                   *
      *                                                                *
      * DEAD CODE: LARGE SECTIONS OF THIS PROGRAM ARE UNREACHABLE     *
      *   PERFORM-SETTLEMENT-CALC is called only when                 *
      *   WS-SETTLEMENT-FLAG = 'Y', but this flag is never set 'Y'    *
      *   in any code path - WS-SETTLEMENT-FLAG is initialized to 'N' *
      *   and only READ-ONLY code exists after that.                  *
      *   The INTER-CARRIER-SETTLEMENT paragraph (100+ lines) has     *
      *   never executed in production. CAST flags as dead code.      *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TELDEAD1.
       AUTHOR. MAINFRAME-ROAMING-TEAM.
       DATE-WRITTEN. 2005-11-30.

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT ROAMING-CDR-FILE
               ASSIGN TO ROAMCDR
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-ROAM-STATUS.
           SELECT ROAM-OUTPUT-FILE
               ASSIGN TO ROAMOUT
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-OUT-STATUS.

       DATA DIVISION.
       FILE SECTION.
       FD  ROAMING-CDR-FILE
           RECORD CONTAINS 200 CHARACTERS.
       01  ROAM-CDR-REC                PIC X(200).

       FD  ROAM-OUTPUT-FILE
           RECORD CONTAINS 200 CHARACTERS.
       01  ROAM-OUT-REC                PIC X(200).

       WORKING-STORAGE SECTION.
           COPY ERRCODES.
           COPY CDRRECRD.

       01  WS-ROAM-STATUS              PIC X(2).
       01  WS-OUT-STATUS               PIC X(2).
       01  WS-EOF-FLAG                 PIC X VALUE 'N'.
           88  WS-EOF                  VALUE 'Y'.
       01  WS-SETTLEMENT-FLAG          PIC X VALUE 'N'.
           88  WS-DO-SETTLEMENT        VALUE 'Y'.
           88  WS-SKIP-SETTLEMENT      VALUE 'N'.

      *    THESE RATES ARE DEFINED BUT NEVER USED WHEN FLAG = 'N'    *
       01  WS-CARRIER-CODE             PIC X(5).
       01  WS-CLEARING-HOUSE-RATE      PIC S9(5)V9(6) COMP-3.
       01  WS-INTER-CARRIER-AMOUNT     PIC S9(7)V99 COMP-3.
       01  WS-TAP-RECORD-TYPE          PIC X(3).
       01  WS-RECORDS-READ             PIC 9(9) COMP.
       01  WS-RECORDS-WRITTEN          PIC 9(9) COMP.

       PROCEDURE DIVISION.
       MAIN-CONTROL.
           PERFORM INITIALIZE-PROGRAM
           PERFORM PROCESS-ROAMING-RECORDS UNTIL WS-EOF
           PERFORM TERMINATE-PROGRAM
           STOP RUN.

       INITIALIZE-PROGRAM.
           MOVE 'N'  TO WS-EOF-FLAG
      *    FLAG SET TO 'N' AND NEVER CHANGED - DEAD CODE FOLLOWS     *
           MOVE 'N'  TO WS-SETTLEMENT-FLAG
           MOVE ZERO TO WS-RECORDS-READ WS-RECORDS-WRITTEN
           OPEN INPUT  ROAMING-CDR-FILE
           OPEN OUTPUT ROAM-OUTPUT-FILE.

       PROCESS-ROAMING-RECORDS.
           READ ROAMING-CDR-FILE INTO WS-CDR-RECORD
           IF WS-ROAM-STATUS = '10'
               SET WS-EOF TO TRUE
           ELSE IF WS-ROAM-STATUS = '00'
               ADD 1 TO WS-RECORDS-READ
               PERFORM APPLY-ROAMING-RATE
      *        THIS PERFORM WILL NEVER EXECUTE - WS-SETTLEMENT-FLAG = 'N'
               IF WS-DO-SETTLEMENT
                   PERFORM INTER-CARRIER-SETTLEMENT
               END-IF
               WRITE ROAM-OUT-REC FROM WS-CDR-RECORD
               ADD 1 TO WS-RECORDS-WRITTEN
           END-IF.

       APPLY-ROAMING-RATE.
           EVALUATE CDR-TECH-TYPE OF WS-CDR-RECORD
               WHEN '4G  '
                   COMPUTE CDR-CHARGE-AMOUNT OF WS-CDR-RECORD =
                       CDR-DATA-VOLUME-DN-KB OF WS-CDR-RECORD
                       * 0.0025
               WHEN '5G  '
                   COMPUTE CDR-CHARGE-AMOUNT OF WS-CDR-RECORD =
                       CDR-DATA-VOLUME-DN-KB OF WS-CDR-RECORD
                       * 0.0015
               WHEN OTHER
                   COMPUTE CDR-CHARGE-AMOUNT OF WS-CDR-RECORD =
                       CDR-DATA-VOLUME-DN-KB OF WS-CDR-RECORD
                       * 0.0050
           END-EVALUATE.

      *================================================================*
      * INTER-CARRIER-SETTLEMENT - DEAD CODE (NEVER REACHED)          *
      * WS-SETTLEMENT-FLAG is always 'N'. This paragraph has never    *
      * executed in 19 years of production.                            *
      *================================================================*
       INTER-CARRIER-SETTLEMENT.
           MOVE CDR-NETWORK-ID OF WS-CDR-RECORD TO WS-CARRIER-CODE
           EVALUATE WS-CARRIER-CODE
               WHEN 'DTAG1'
                   MOVE 0.0012 TO WS-CLEARING-HOUSE-RATE
               WHEN 'ORANGE'
                   MOVE 0.0015 TO WS-CLEARING-HOUSE-RATE
               WHEN 'VODA1'
                   MOVE 0.0010 TO WS-CLEARING-HOUSE-RATE
               WHEN OTHER
                   MOVE 0.0020 TO WS-CLEARING-HOUSE-RATE
           END-EVALUATE
           COMPUTE WS-INTER-CARRIER-AMOUNT =
               CDR-DATA-VOLUME-DN-KB OF WS-CDR-RECORD
               * WS-CLEARING-HOUSE-RATE
           DISPLAY 'SETTLEMENT: CARRIER=' WS-CARRIER-CODE
                   ' AMOUNT=' WS-INTER-CARRIER-AMOUNT.

       TERMINATE-PROGRAM.
           CLOSE ROAMING-CDR-FILE ROAM-OUTPUT-FILE
           DISPLAY 'TELDEAD1: READ='    WS-RECORDS-READ
           DISPLAY 'TELDEAD1: WRITTEN=' WS-RECORDS-WRITTEN.
