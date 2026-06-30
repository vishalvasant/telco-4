      *================================================================*
      * PROGRAM:  TELGDG01                                             *
      * PURPOSE:  GDG ARCHIVE PROCESSOR - READS CURRENT GEN OF CDR    *
      *           ARCHIVE GDG AND PRODUCES SUMMARY FOR MONTH-END      *
      *           GDG FAMILY: TELARCHV.CDRS (5 GENERATIONS)           *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TELGDG01.
       AUTHOR. MAINFRAME-BILLING-TEAM.
       DATE-WRITTEN. 2002-09-01.

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
      *    CURRENT GEN = G0000V00 (0 = LATEST GENERATION)            *
           SELECT GDG-CURRENT-FILE
               ASSIGN TO GDGCURRN
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-GDG-STATUS.
           SELECT GDG-SUMMARY-FILE
               ASSIGN TO GDGOUTPT
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-SUM-STATUS.

       DATA DIVISION.
       FILE SECTION.
       FD  GDG-CURRENT-FILE
           RECORDING MODE IS V
           RECORD CONTAINS 100 TO 500 CHARACTERS.
       01  GDG-INPUT-REC               PIC X(500).

       FD  GDG-SUMMARY-FILE
           RECORDING MODE IS F
           RECORD CONTAINS 200 CHARACTERS.
       01  GDG-SUMMARY-REC             PIC X(200).

       WORKING-STORAGE SECTION.
           COPY ERRCODES.
           COPY CDRRECRD.

       01  WS-GDG-STATUS               PIC X(2).
       01  WS-SUM-STATUS               PIC X(2).
       01  WS-EOF-FLAG                 PIC X VALUE 'N'.
           88  WS-EOF                  VALUE 'Y'.
       01  WS-RECORDS-READ             PIC 9(9) COMP.
       01  WS-TOTAL-CHARGE             PIC S9(11)V99 COMP-3.
       01  WS-VOICE-CDR-COUNT          PIC 9(9) COMP.
       01  WS-DATA-CDR-COUNT           PIC 9(9) COMP.
       01  WS-SMS-CDR-COUNT            PIC 9(9) COMP.

       01  WS-SUMMARY-RECORD.
           05  SMRY-DATE               PIC 9(8).
           05  SMRY-TOTAL-CDRS         PIC 9(9).
           05  SMRY-VOICE-CDRS         PIC 9(9).
           05  SMRY-DATA-CDRS          PIC 9(9).
           05  SMRY-SMS-CDRS           PIC 9(9).
           05  SMRY-TOTAL-CHARGE       PIC S9(11)V99 COMP-3.
           05  FILLER                  PIC X(130).

       PROCEDURE DIVISION.
       MAIN-CONTROL.
           PERFORM INITIALIZE-PROGRAM
           PERFORM PROCESS-GDG-RECORDS UNTIL WS-EOF
           PERFORM WRITE-SUMMARY
           PERFORM TERMINATE-PROGRAM
           STOP RUN.

       INITIALIZE-PROGRAM.
           MOVE 'N'  TO WS-EOF-FLAG
           MOVE ZERO TO WS-RECORDS-READ WS-TOTAL-CHARGE
                        WS-VOICE-CDR-COUNT WS-DATA-CDR-COUNT
                        WS-SMS-CDR-COUNT
           OPEN INPUT  GDG-CURRENT-FILE
           OPEN OUTPUT GDG-SUMMARY-FILE
           DISPLAY 'TELGDG01: PROCESSING GDG CURRENT GENERATION'.

       PROCESS-GDG-RECORDS.
           READ GDG-CURRENT-FILE INTO WS-CDR-RECORD
           IF WS-GDG-STATUS = '10'
               SET WS-EOF TO TRUE
           ELSE IF WS-GDG-STATUS = '00'
               ADD 1 TO WS-RECORDS-READ
               ADD CDR-CHARGE-AMOUNT TO WS-TOTAL-CHARGE
               EVALUATE TRUE
                   WHEN CDR-TYPE-VOICE OR CDR-TYPE-ROAM-VOICE
                       ADD 1 TO WS-VOICE-CDR-COUNT
                   WHEN CDR-TYPE-DATA  OR CDR-TYPE-ROAM-DATA
                       ADD 1 TO WS-DATA-CDR-COUNT
                   WHEN CDR-TYPE-SMS
                       ADD 1 TO WS-SMS-CDR-COUNT
               END-EVALUATE
           END-IF.

       WRITE-SUMMARY.
           ACCEPT SMRY-DATE FROM DATE YYYYMMDD
           MOVE WS-RECORDS-READ    TO SMRY-TOTAL-CDRS
           MOVE WS-VOICE-CDR-COUNT TO SMRY-VOICE-CDRS
           MOVE WS-DATA-CDR-COUNT  TO SMRY-DATA-CDRS
           MOVE WS-SMS-CDR-COUNT   TO SMRY-SMS-CDRS
           MOVE WS-TOTAL-CHARGE    TO SMRY-TOTAL-CHARGE
           WRITE GDG-SUMMARY-REC FROM WS-SUMMARY-RECORD.

       TERMINATE-PROGRAM.
           CLOSE GDG-CURRENT-FILE GDG-SUMMARY-FILE
           DISPLAY 'TELGDG01: CDRs READ=' WS-RECORDS-READ
           DISPLAY 'TELGDG01: TOTAL CHG=' WS-TOTAL-CHARGE.
