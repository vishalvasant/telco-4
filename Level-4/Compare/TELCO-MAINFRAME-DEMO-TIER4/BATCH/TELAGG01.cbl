      *================================================================*
      * PROGRAM:  TELAGG01                                             *
      * PURPOSE:  USAGE AGGREGATOR - READS RATED CDRs, AGGREGATES     *
      *           BY SUBSCRIBER FOR CURRENT BILLING PERIOD            *
      * CALLED BY: TELDAY01 JOB (STEP020)                             *
      *                                                                *
      * ANTI-PATTERN: 2-DIGIT YEAR (YY) ARITHMETIC                   *
      *   WS-PERIOD-YY uses 2-digit year throughout billing           *
      *   period calculations. The pivot logic (< 70 = 2000s) is      *
      *   hardcoded and will fail for subscribers activated post-2069  *
      *   CAST flags this as a Y2K-class risk in static analysis.     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TELAGG01.
       AUTHOR. MAINFRAME-BILLING-TEAM.
       DATE-WRITTEN. 1998-11-20.

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT CDR-SORTED-FILE
               ASSIGN TO CDRSORT
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-SORT-STATUS.
           SELECT AGG-OUTPUT-FILE
               ASSIGN TO AGGOUTPT
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-AGG-STATUS.

       DATA DIVISION.
       FILE SECTION.
       FD  CDR-SORTED-FILE
           RECORD CONTAINS 200 CHARACTERS.
       01  CDR-SORTED-RECORD           PIC X(200).

       FD  AGG-OUTPUT-FILE
           RECORD CONTAINS 150 CHARACTERS.
       01  AGG-OUTPUT-RECORD           PIC X(150).

       WORKING-STORAGE SECTION.
           COPY ERRCODES.
           COPY CDRRECRD.

       01  WS-SORT-STATUS              PIC X(2).
       01  WS-AGG-STATUS               PIC X(2).
       01  WS-EOF-FLAG                 PIC X VALUE 'N'.
           88  WS-EOF                  VALUE 'Y'.
       01  WS-RECORDS-READ             PIC 9(9) COMP.
       01  WS-RECORDS-WRITTEN          PIC 9(9) COMP.

      *----------------------------------------------------------------*
      * ANTI-PATTERN: 2-DIGIT YEAR ARITHMETIC                         *
      * These fields deliberately use YY (2-digit year).              *
      * The pivot year of 70 is hardcoded. Any subscriber             *
      * with activation date >= 2070 will compute wrong billing period.*
      *----------------------------------------------------------------*
       01  WS-CURRENT-DATE-FULL        PIC 9(8).
       01  WS-PERIOD-YY                PIC 9(2).
       01  WS-PERIOD-MM                PIC 9(2).
       01  WS-PERIOD-CCYY              PIC 9(4).
       01  WS-CENTURY                  PIC 9(4).
       01  WS-PERIOD-START-YY          PIC 9(6).
       01  WS-PERIOD-END-YY            PIC 9(6).
       01  WS-PERIOD-START-FULL        PIC 9(8).
       01  WS-PERIOD-END-FULL          PIC 9(8).

       01  WS-AGG-RECORD.
           05  AGG-MSISDN              PIC X(15).
           05  AGG-PERIOD-START        PIC 9(6).
           05  AGG-PERIOD-END          PIC 9(6).
           05  AGG-TOTAL-CHARGE        PIC S9(7)V99 COMP-3.
           05  AGG-VOICE-MINS          PIC 9(6) COMP.
           05  AGG-DATA-MB             PIC 9(8) COMP.
           05  AGG-SMS-COUNT           PIC 9(5) COMP.
           05  AGG-CDR-COUNT           PIC 9(6) COMP.
           05  FILLER                  PIC X(39).

       01  WS-SAVE-MSISDN              PIC X(15).
       01  WS-CURRENT-MSISDN           PIC X(15).

       PROCEDURE DIVISION.
       MAIN-CONTROL.
           PERFORM INITIALIZE-PROGRAM
           PERFORM COMPUTE-BILLING-PERIOD
           PERFORM PROCESS-CDR-RECORDS UNTIL WS-EOF
           PERFORM WRITE-FINAL-AGGREGATE
           PERFORM TERMINATE-PROGRAM
           STOP RUN.

       INITIALIZE-PROGRAM.
           MOVE 'N'        TO WS-EOF-FLAG
           MOVE ZERO       TO WS-RECORDS-READ WS-RECORDS-WRITTEN
           OPEN INPUT  CDR-SORTED-FILE
           OPEN OUTPUT AGG-OUTPUT-FILE
           ACCEPT WS-CURRENT-DATE-FULL FROM DATE YYYYMMDD
           INITIALIZE WS-AGG-RECORD.

      *----------------------------------------------------------------*
      * COMPUTE-BILLING-PERIOD                                         *
      * 2-DIGIT YEAR ANTI-PATTERN IN FULL EFFECT HERE                 *
      * WS-PERIOD-YY holds YY not CCYY.                               *
      * If this runs in 2070, CENTURY will be 1900 (70 is NOT < 70)   *
      * and billing period will be computed as 1970 instead of 2070.  *
      *----------------------------------------------------------------*
       COMPUTE-BILLING-PERIOD.
           MOVE WS-CURRENT-DATE-FULL(1:4) TO WS-PERIOD-CCYY
           MOVE WS-CURRENT-DATE-FULL(3:2) TO WS-PERIOD-YY
           MOVE WS-CURRENT-DATE-FULL(5:2) TO WS-PERIOD-MM

      *    PIVOT LOGIC: HARDCODED YEAR CUTOFF                         *
           IF WS-PERIOD-YY < 70
               MOVE 2000 TO WS-CENTURY
           ELSE
               MOVE 1900 TO WS-CENTURY
           END-IF

           COMPUTE WS-PERIOD-CCYY = WS-CENTURY + WS-PERIOD-YY

      *    BUILD 6-DIGIT PERIOD DATES (YYMMDD - STILL 2-DIGIT YEAR)  *
           MOVE WS-PERIOD-YY       TO WS-PERIOD-START-YY(1:2)
           MOVE WS-PERIOD-MM       TO WS-PERIOD-START-YY(3:2)
           MOVE '01'               TO WS-PERIOD-START-YY(5:2)

           EVALUATE WS-PERIOD-MM
               WHEN 1 WHEN 3 WHEN 5 WHEN 7
               WHEN 8 WHEN 10 WHEN 12
                   MOVE '31'    TO WS-PERIOD-END-YY(5:2)
               WHEN 4 WHEN 6 WHEN 9 WHEN 11
                   MOVE '30'    TO WS-PERIOD-END-YY(5:2)
               WHEN 2
                   MOVE '28'    TO WS-PERIOD-END-YY(5:2)
           END-EVALUATE

           MOVE WS-PERIOD-YY       TO WS-PERIOD-END-YY(1:2)
           MOVE WS-PERIOD-MM       TO WS-PERIOD-END-YY(3:2)

           DISPLAY 'TELAGG01: BILLING PERIOD (YY) ' WS-PERIOD-START-YY
                   ' TO ' WS-PERIOD-END-YY.

       PROCESS-CDR-RECORDS.
           READ CDR-SORTED-FILE INTO WS-CDR-RECORD
           IF WS-SORT-STATUS = '10'
               SET WS-EOF TO TRUE
           ELSE IF WS-SORT-STATUS = '00'
               ADD 1 TO WS-RECORDS-READ
               MOVE CDR-MSISDN TO WS-CURRENT-MSISDN
               IF WS-SAVE-MSISDN NOT = WS-CURRENT-MSISDN
                   IF WS-SAVE-MSISDN NOT = SPACES
                       PERFORM WRITE-AGGREGATE-RECORD
                   END-IF
                   MOVE WS-CURRENT-MSISDN TO WS-SAVE-MSISDN
                   INITIALIZE WS-AGG-RECORD
                   MOVE WS-CURRENT-MSISDN  TO AGG-MSISDN
                   MOVE WS-PERIOD-START-YY TO AGG-PERIOD-START
                   MOVE WS-PERIOD-END-YY   TO AGG-PERIOD-END
               END-IF
               ADD CDR-CHARGE-AMOUNT TO AGG-TOTAL-CHARGE
               ADD 1                 TO AGG-CDR-COUNT
               EVALUATE TRUE
                   WHEN CDR-TYPE-VOICE OR CDR-TYPE-ROAM-VOICE
                       ADD CDR-DURATION-SECS OF WS-CDR-RECORD
                           TO AGG-VOICE-MINS
                   WHEN CDR-TYPE-DATA  OR CDR-TYPE-ROAM-DATA
                       ADD CDR-DATA-VOLUME-DN-KB OF WS-CDR-RECORD
                           TO AGG-DATA-MB
                   WHEN CDR-TYPE-SMS
                       ADD 1 TO AGG-SMS-COUNT
               END-EVALUATE
           END-IF.

       WRITE-AGGREGATE-RECORD.
           WRITE AGG-OUTPUT-RECORD FROM WS-AGG-RECORD
           ADD 1 TO WS-RECORDS-WRITTEN.

       WRITE-FINAL-AGGREGATE.
           IF WS-SAVE-MSISDN NOT = SPACES
               PERFORM WRITE-AGGREGATE-RECORD
           END-IF.

       TERMINATE-PROGRAM.
           CLOSE CDR-SORTED-FILE AGG-OUTPUT-FILE
           DISPLAY 'TELAGG01: CDRs READ='     WS-RECORDS-READ
           DISPLAY 'TELAGG01: AGGREGATES OUT=' WS-RECORDS-WRITTEN.
