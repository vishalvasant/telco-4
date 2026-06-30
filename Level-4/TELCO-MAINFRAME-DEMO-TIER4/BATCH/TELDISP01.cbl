      *================================================================*
      * PROGRAM:  TELDISP01                                            *
      * APPLICATION: TELAPP2 (PAYMENT PROCESSING)                     *
      * PURPOSE:  DISPUTE MANAGER - PROCESSES BILLING DISPUTES,       *
      *           APPLIES ADJUSTMENTS TO BILL AND SUBSCRIBER RECORDS  *
      *                                                                *
      * CROSS-APP COUPLING (2nd TELAPP2 PROGRAM):                    *
      *   Directly reads and writes TELAPP1 VSAM files:               *
      *   - TELBILLN (BILL FILE)         - for dispute adjustments    *
      *   - TELSUBFN (SUBSCRIBER MASTER) - for credit balance update  *
      *   Two unrelated TELAPP2 programs both depend on TELAPP1 data. *
      *   Migrating TELAPP2 to microservices requires either:         *
      *   (a) an API layer over TELAPP1, or                           *
      *   (b) migrating both apps simultaneously                      *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TELDISP01.
       AUTHOR. PAYMENTS-TEAM.
       DATE-WRITTEN. 2006-03-10.

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT DISPUTE-INPUT-FILE
               ASSIGN TO DISPINPT
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-DISP-STATUS.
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

       DATA DIVISION.
       FILE SECTION.
       FD  DISPUTE-INPUT-FILE
           RECORD CONTAINS 200 CHARACTERS.
       01  DISPUTE-INPUT-REC           PIC X(200).

       FD  SUBSCRIBER-FILE
           RECORD CONTAINS 250 CHARACTERS.
       01  SUB-VSAM-REC                PIC X(250).

       FD  BILL-FILE
           RECORD CONTAINS 250 CHARACTERS.
       01  BILL-VSAM-REC               PIC X(250).

       WORKING-STORAGE SECTION.
           COPY ERRCODES.
           COPY SUBRECRD.
           COPY BILLREC.

       01  WS-DISP-STATUS              PIC X(2).
       01  WS-SUB-STATUS               PIC X(2).
       01  WS-BILL-STATUS              PIC X(2).
       01  WS-EOF-FLAG                 PIC X VALUE 'N'.
           88  WS-EOF                  VALUE 'Y'.
       01  WS-DISP-READ                PIC 9(9) COMP.
       01  WS-DISP-APPLIED             PIC 9(9) COMP.
       01  WS-DISP-REJECTED            PIC 9(9) COMP.
       01  WS-TOTAL-CREDIT             PIC S9(9)V99 COMP-3.

       01  WS-SUB-REC.
           COPY SUBRECRD.
       01  WS-BILL-REC.
           COPY BILLREC.

       01  WS-DISPUTE-INPUT.
           05  DI-DISPUTE-ID           PIC X(10).
           05  DI-BILL-ID              PIC X(12).
           05  DI-MSISDN               PIC X(15).
           05  DI-REASON-CODE          PIC X(4).
               88  DI-REASON-OVERBILL  VALUE 'OVBR'.
               88  DI-REASON-SVC-ERR   VALUE 'SVCR'.
               88  DI-REASON-FRAUD     VALUE 'FRRD'.
               88  DI-REASON-GOODWILL  VALUE 'GDWL'.
           05  DI-CREDIT-AMOUNT        PIC S9(7)V99 COMP-3.
           05  DI-AGENT-ID             PIC X(8).
           05  DI-DATE                 PIC 9(8).
           05  FILLER                  PIC X(137).

       PROCEDURE DIVISION.
       MAIN-CONTROL.
           PERFORM INITIALIZE-PROGRAM
           PERFORM PROCESS-DISPUTES UNTIL WS-EOF
           PERFORM TERMINATE-PROGRAM
           STOP RUN.

       INITIALIZE-PROGRAM.
           MOVE 'N'  TO WS-EOF-FLAG
           MOVE ZERO TO WS-DISP-READ WS-DISP-APPLIED
                        WS-DISP-REJECTED WS-TOTAL-CREDIT
           OPEN INPUT  DISPUTE-INPUT-FILE
           OPEN I-O    SUBSCRIBER-FILE
           OPEN I-O    BILL-FILE
           DISPLAY 'TELDISP01: DISPUTE PROCESSING STARTED'.

       PROCESS-DISPUTES.
           READ DISPUTE-INPUT-FILE INTO WS-DISPUTE-INPUT
           IF WS-DISP-STATUS = '10'
               SET WS-EOF TO TRUE
           ELSE IF WS-DISP-STATUS = '00'
               ADD 1 TO WS-DISP-READ
               PERFORM VALIDATE-AND-APPLY-DISPUTE
           END-IF.

       VALIDATE-AND-APPLY-DISPUTE.
           IF DI-CREDIT-AMOUNT <= ZERO
               ADD 1 TO WS-DISP-REJECTED
               DISPLAY 'TELDISP01: INVALID CREDIT AMT ' DI-DISPUTE-ID
               EXIT PARAGRAPH
           END-IF
           MOVE DI-BILL-ID TO BILL-ID OF WS-BILL-REC
           READ BILL-FILE INTO WS-BILL-REC
               KEY IS BILL-ID OF WS-BILL-REC
           IF WS-BILL-STATUS NOT = '00'
               ADD 1 TO WS-DISP-REJECTED
               DISPLAY 'TELDISP01: BILL NOT FOUND ' DI-BILL-ID
               EXIT PARAGRAPH
           END-IF
           IF BILL-STATUS OF WS-BILL-REC = 'WO'
               ADD 1 TO WS-DISP-REJECTED
               EXIT PARAGRAPH
           END-IF
           ADD DI-CREDIT-AMOUNT TO
               BILL-ADJUSTMENT-AMT OF WS-BILL-REC
           SUBTRACT DI-CREDIT-AMOUNT FROM
               BILL-AMOUNT-DUE OF WS-BILL-REC
           MOVE 'DS' TO BILL-STATUS OF WS-BILL-REC
           REWRITE BILL-VSAM-REC FROM WS-BILL-REC
           MOVE DI-MSISDN TO SUB-MSISDN OF WS-SUB-REC
           READ SUBSCRIBER-FILE INTO WS-SUB-REC
               KEY IS SUB-MSISDN OF WS-SUB-REC
           IF WS-SUB-STATUS = '00'
               SUBTRACT DI-CREDIT-AMOUNT FROM
                   SUB-CURRENT-BALANCE OF WS-SUB-REC
               REWRITE SUB-VSAM-REC FROM WS-SUB-REC
           END-IF
           ADD DI-CREDIT-AMOUNT TO WS-TOTAL-CREDIT
           ADD 1 TO WS-DISP-APPLIED.

       TERMINATE-PROGRAM.
           CLOSE DISPUTE-INPUT-FILE SUBSCRIBER-FILE BILL-FILE
           DISPLAY 'TELDISP01: DISPUTES READ='     WS-DISP-READ
           DISPLAY 'TELDISP01: APPLIED='           WS-DISP-APPLIED
           DISPLAY 'TELDISP01: REJECTED='          WS-DISP-REJECTED
           DISPLAY 'TELDISP01: TOTAL CREDIT='      WS-TOTAL-CREDIT.
