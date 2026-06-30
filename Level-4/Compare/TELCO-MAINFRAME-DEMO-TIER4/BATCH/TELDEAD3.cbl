      *================================================================*
      * PROGRAM:  TELDEAD3                                             *
      * PURPOSE:  SMS PREMIUM CONTENT BILLER - RATED PREMIUM SMS      *
      *           CHARGES FOR THIRD-PARTY CONTENT PROVIDERS           *
      * DEAD CODE: PREMIUM SMS SERVICE DISCONTINUED IN 2018           *
      *   The PREMIUM-CONTENT paragraph contains 60+ lines of         *
      *   dead logic - service discontinued, flag hardcoded to 'N',   *
      *   but program kept in prod library "just in case".            *
      *   Additionally, the REVERSE-CHARGE-CALC paragraph is called   *
      *   from PREMIUM-CONTENT (also dead) making it doubly dead.     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TELDEAD3.
       AUTHOR. VAS-TEAM.
       DATE-WRITTEN. 2010-08-01.

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT SMS-CDR-FILE
               ASSIGN TO SMSCDR
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-SMS-STATUS.
           SELECT SMS-CHARGE-FILE
               ASSIGN TO SMSCHARGE
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-CHG-STATUS.

       DATA DIVISION.
       FILE SECTION.
       FD  SMS-CDR-FILE
           RECORD CONTAINS 200 CHARACTERS.
       01  SMS-CDR-REC                 PIC X(200).

       FD  SMS-CHARGE-FILE
           RECORD CONTAINS 100 CHARACTERS.
       01  SMS-CHARGE-REC              PIC X(100).

       WORKING-STORAGE SECTION.
           COPY ERRCODES.
           COPY CDRRECRD.

       01  WS-SMS-STATUS               PIC X(2).
       01  WS-CHG-STATUS               PIC X(2).
       01  WS-EOF-FLAG                 PIC X VALUE 'N'.
           88  WS-EOF                  VALUE 'Y'.
      *    HARDCODED 'N' - SERVICE DISCONTINUED - PREMIUM CODE = DEAD *
       01  WS-PREMIUM-ENABLED          PIC X VALUE 'N'.
           88  WS-PREMIUM-ON           VALUE 'Y'.
           88  WS-PREMIUM-OFF          VALUE 'N'.
       01  WS-RECORDS-READ             PIC 9(9) COMP.
       01  WS-RECORDS-WRITTEN          PIC 9(9) COMP.

       01  WS-CHARGE-RECORD.
           05  CHG-MSISDN              PIC X(15).
           05  CHG-PROVIDER-CODE       PIC X(6).
           05  CHG-AMOUNT              PIC S9(5)V99 COMP-3.
           05  CHG-REVERSAL-AMOUNT     PIC S9(5)V99 COMP-3.
           05  CHG-TYPE                PIC X(2).
           05  FILLER                  PIC X(68).

       01  WS-PREMIUM-RATE-TABLE.
           05  WS-PREM-ENTRY OCCURS 10 TIMES.
               10  WS-PREM-CODE        PIC X(6).
               10  WS-PREM-RATE        PIC S9(3)V99 COMP-3.

       01  WS-PROVIDER-CODE            PIC X(6).
       01  WS-LOOKUP-IDX               PIC 9(2).
       01  WS-MATCHED-RATE             PIC S9(3)V99 COMP-3.
       01  WS-REVERSAL-PCT             PIC S9(3)V99 COMP-3.

       PROCEDURE DIVISION.
       MAIN-CONTROL.
           PERFORM INITIALIZE-PROGRAM
           PERFORM PROCESS-SMS-CDRS UNTIL WS-EOF
           PERFORM TERMINATE-PROGRAM
           STOP RUN.

       INITIALIZE-PROGRAM.
           MOVE 'N' TO WS-EOF-FLAG
           MOVE ZERO TO WS-RECORDS-READ WS-RECORDS-WRITTEN
           OPEN INPUT  SMS-CDR-FILE
           OPEN OUTPUT SMS-CHARGE-FILE.

       PROCESS-SMS-CDRS.
           READ SMS-CDR-FILE INTO WS-CDR-RECORD
           IF WS-SMS-STATUS = '10'
               SET WS-EOF TO TRUE
           ELSE IF WS-SMS-STATUS = '00'
               ADD 1 TO WS-RECORDS-READ
               IF CDR-TYPE-SMS OF WS-CDR-RECORD
                   PERFORM STANDARD-SMS-CHARGE
      *            DEAD CODE: WS-PREMIUM-ON IS NEVER TRUE             *
                   IF WS-PREMIUM-ON
                       PERFORM PREMIUM-CONTENT-CHARGE
                   END-IF
               END-IF
           END-IF.

       STANDARD-SMS-CHARGE.
           INITIALIZE WS-CHARGE-RECORD
           MOVE CDR-MSISDN OF WS-CDR-RECORD TO CHG-MSISDN
           MOVE 'STDMS'    TO CHG-PROVIDER-CODE
           MOVE 0.05       TO CHG-AMOUNT
           MOVE 'ST'       TO CHG-TYPE
           WRITE SMS-CHARGE-REC FROM WS-CHARGE-RECORD
           ADD 1 TO WS-RECORDS-WRITTEN.

      *================================================================*
      * PREMIUM-CONTENT-CHARGE - DEAD CODE                            *
      * Never reached: WS-PREMIUM-ON is always FALSE                  *
      *================================================================*
       PREMIUM-CONTENT-CHARGE.
           MOVE CDR-DEST-MSISDN OF WS-CDR-RECORD TO WS-PROVIDER-CODE
           MOVE ZERO TO WS-MATCHED-RATE
           PERFORM VARYING WS-LOOKUP-IDX FROM 1 BY 1
                   UNTIL WS-LOOKUP-IDX > 10
               IF WS-PREM-CODE(WS-LOOKUP-IDX) = WS-PROVIDER-CODE
                   MOVE WS-PREM-RATE(WS-LOOKUP-IDX)
                       TO WS-MATCHED-RATE
                   STOP PERFORM
               END-IF
           END-PERFORM
           IF WS-MATCHED-RATE > ZERO
               MOVE WS-MATCHED-RATE TO CHG-AMOUNT
               MOVE 'PR' TO CHG-TYPE
               PERFORM REVERSE-CHARGE-CALC
               WRITE SMS-CHARGE-REC FROM WS-CHARGE-RECORD
           END-IF.

      *================================================================*
      * REVERSE-CHARGE-CALC - DOUBLY DEAD (called from dead paragraph)*
      *================================================================*
       REVERSE-CHARGE-CALC.
           COMPUTE WS-REVERSAL-PCT = WS-MATCHED-RATE * 0.30
           COMPUTE CHG-REVERSAL-AMOUNT =
               CHG-AMOUNT * (WS-REVERSAL-PCT / 100).

       TERMINATE-PROGRAM.
           CLOSE SMS-CDR-FILE SMS-CHARGE-FILE
           DISPLAY 'TELDEAD3: READ='    WS-RECORDS-READ
           DISPLAY 'TELDEAD3: WRITTEN=' WS-RECORDS-WRITTEN.
