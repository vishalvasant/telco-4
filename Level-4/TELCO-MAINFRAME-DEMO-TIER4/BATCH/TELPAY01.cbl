      *================================================================*
      * PROGRAM:  TELPAY01                                             *
      * APPLICATION: TELAPP2 (PAYMENT PROCESSING)                     *
      * PURPOSE:  PAYMENT POSTING - READS PAYMENT FILE, UPDATES       *
      *           SUBSCRIBER BALANCE IN TELSUBFN VSAM AND BILL STATUS  *
      *                                                                *
      * CROSS-APP COUPLING: TELAPP2 DIRECTLY ACCESSES VSAM FILES      *
      *   OWNED BY TELAPP1 (BILLING APPLICATION):                     *
      *   - TELSUBFN (SUBSCRIBER MASTER) - shared VSAM KSDS          *
      *   - TELBILLN (BILL FILE)         - shared VSAM KSDS          *
      *   This is the hardest dependency to untangle in migration.    *
      *   CAST shows TELAPP2 programs as referencing TELAPP1 datasets.*
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TELPAY01.
       AUTHOR. PAYMENTS-TEAM.
       DATE-WRITTEN. 2004-07-22.

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT PAYMENT-INPUT-FILE
               ASSIGN TO PAYINPUT
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-PAY-IN-STATUS.
           SELECT SUBSCRIBER-FILE
               ASSIGN TO TELSUBFN
               ORGANIZATION IS INDEXED
               ACCESS MODE IS RANDOM
               RECORD KEY IS SUB-MSISDN OF WS-SUB-REC
               FILE STATUS IS WS-SUB-STATUS.
           SELECT BILL-FILE
               ASSIGN TO TELBILLN
               ORGANIZATION IS INDEXED
               ACCESS MODE IS RANDOM
               RECORD KEY IS BILL-ID OF WS-BILL-REC
               FILE STATUS IS WS-BILL-STATUS.
           SELECT PAYMENT-VSAM-FILE
               ASSIGN TO TELPAYFN
               ORGANIZATION IS INDEXED
               ACCESS MODE IS DYNAMIC
               RECORD KEY IS PAY-ID OF WS-PAY-REC
               FILE STATUS IS WS-PAY-STATUS.

       DATA DIVISION.
       FILE SECTION.
       FD  PAYMENT-INPUT-FILE
           RECORD CONTAINS 120 CHARACTERS.
       01  PAYMENT-INPUT-REC           PIC X(120).

       FD  SUBSCRIBER-FILE
           RECORD CONTAINS 250 CHARACTERS.
       01  SUB-VSAM-REC                PIC X(250).

       FD  BILL-FILE
           RECORD CONTAINS 250 CHARACTERS.
       01  BILL-VSAM-REC               PIC X(250).

       FD  PAYMENT-VSAM-FILE
           RECORD CONTAINS 150 CHARACTERS.
       01  PAY-VSAM-REC                PIC X(150).

       WORKING-STORAGE SECTION.
           COPY ERRCODES.
           COPY SUBRECRD.
           COPY BILLREC.

       01  WS-PAY-IN-STATUS            PIC X(2).
       01  WS-SUB-STATUS               PIC X(2).
       01  WS-BILL-STATUS              PIC X(2).
       01  WS-PAY-STATUS               PIC X(2).
       01  WS-EOF-FLAG                 PIC X VALUE 'N'.
           88  WS-EOF                  VALUE 'Y'.
       01  WS-PAY-RECORDS-READ         PIC 9(9) COMP.
       01  WS-PAY-POSTED               PIC 9(9) COMP.
       01  WS-PAY-ERRORS               PIC 9(9) COMP.

       01  WS-SUB-REC.
           COPY SUBRECRD.
       01  WS-BILL-REC.
           COPY BILLREC.
       01  WS-PAY-REC.
           05  PAY-ID                  PIC X(12).
           05  PAY-BILL-ID             PIC X(12).
           05  PAY-MSISDN              PIC X(15).
           05  PAY-AMOUNT              PIC S9(7)V99 COMP-3.
           05  PAY-METHOD              PIC X(2).
           05  PAY-DATE                PIC 9(8).
           05  PAY-TIME                PIC 9(6).
           05  PAY-REFERENCE           PIC X(16).
           05  PAY-STATUS              PIC X(2).
           05  FILLER                  PIC X(78).

       01  WS-PAYMENT-INPUT.
           05  PI-BILL-ID              PIC X(12).
           05  PI-MSISDN               PIC X(15).
           05  PI-AMOUNT               PIC S9(7)V99 COMP-3.
           05  PI-METHOD               PIC X(2).
           05  PI-REFERENCE            PIC X(16).
           05  PI-DATE                 PIC 9(8).
           05  FILLER                  PIC X(65).

       PROCEDURE DIVISION.
       MAIN-CONTROL.
           PERFORM INITIALIZE-PROGRAM
           PERFORM PROCESS-PAYMENTS UNTIL WS-EOF
           PERFORM TERMINATE-PROGRAM
           STOP RUN.

       INITIALIZE-PROGRAM.
           MOVE 'N' TO WS-EOF-FLAG
           MOVE ZERO TO WS-PAY-RECORDS-READ
                        WS-PAY-POSTED WS-PAY-ERRORS
           OPEN INPUT  PAYMENT-INPUT-FILE
           OPEN I-O    SUBSCRIBER-FILE
           OPEN I-O    BILL-FILE
           OPEN I-O    PAYMENT-VSAM-FILE
           DISPLAY 'TELPAY01: PAYMENT POSTING STARTED'.

       PROCESS-PAYMENTS.
           READ PAYMENT-INPUT-FILE INTO WS-PAYMENT-INPUT
           IF WS-PAY-IN-STATUS = '10'
               SET WS-EOF TO TRUE
           ELSE IF WS-PAY-IN-STATUS = '00'
               ADD 1 TO WS-PAY-RECORDS-READ
               PERFORM POST-PAYMENT
           END-IF.

       POST-PAYMENT.
           MOVE PI-MSISDN   TO SUB-MSISDN OF WS-SUB-REC
           READ SUBSCRIBER-FILE INTO WS-SUB-REC
               KEY IS SUB-MSISDN OF WS-SUB-REC
           IF WS-SUB-STATUS NOT = '00'
               DISPLAY 'TELPAY01: SUB NOT FOUND ' PI-MSISDN
               ADD 1 TO WS-PAY-ERRORS
               EXIT PARAGRAPH
           END-IF
           SUBTRACT PI-AMOUNT FROM
               SUB-CURRENT-BALANCE OF WS-SUB-REC
           REWRITE SUB-VSAM-REC FROM WS-SUB-REC
           MOVE PI-BILL-ID  TO BILL-ID OF WS-BILL-REC
           READ BILL-FILE INTO WS-BILL-REC
               KEY IS BILL-ID OF WS-BILL-REC
           IF WS-BILL-STATUS = '00'
               ADD PI-AMOUNT TO BILL-AMOUNT-PAID OF WS-BILL-REC
               SUBTRACT PI-AMOUNT FROM
                   BILL-AMOUNT-DUE OF WS-BILL-REC
               IF BILL-AMOUNT-DUE OF WS-BILL-REC <= ZERO
                   MOVE 'PD' TO BILL-STATUS OF WS-BILL-REC
               END-IF
               REWRITE BILL-VSAM-REC FROM WS-BILL-REC
           END-IF
           ADD 1 TO WS-PAY-POSTED.

       TERMINATE-PROGRAM.
           CLOSE PAYMENT-INPUT-FILE SUBSCRIBER-FILE
                 BILL-FILE PAYMENT-VSAM-FILE
           DISPLAY 'TELPAY01: READ='   WS-PAY-RECORDS-READ
           DISPLAY 'TELPAY01: POSTED=' WS-PAY-POSTED
           DISPLAY 'TELPAY01: ERRORS=' WS-PAY-ERRORS.
