      *================================================================*
      * PROGRAM:  TELBIL01 (BILLFIN)                                  *
      * PURPOSE:  BILL FINALIZATION - READS RATED RECORDS, FETCHES    *
      *           SUBSCRIBER FROM DB2, WRITES BILL TO VSAM AND DB2    *
      * CALLED BY: TELBIL01.JCL STEP010                               *
      * CALLS:     TELPKDEC (HLASM ROUTINE - DYNAMIC CALL)           *
      *                                                                *
      * ANTI-PATTERN 1: DYNAMIC CALL WITH VARIABLE PROGRAM NAME       *
      *   WS-PACK-PGMNAME is set from JCL PARM or defaulted.         *
      *   CAST cannot resolve at analysis time. Target shows as '?'   *
      *                                                                *
      * COMPLEXITY: ACCESSES BOTH VSAM AND DB2 IN SAME EXECUTION      *
      *   VSAM read for existing bill, DB2 cursor for subscriber data *
      *   DB2 INSERT for new bill record                              *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TELBIL01.
       AUTHOR. MAINFRAME-BILLING-TEAM.
       DATE-WRITTEN. 2001-08-12.

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT RATED-INPUT-FILE
               ASSIGN TO RATINPUT
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-RAT-STATUS.
           SELECT BILL-VSAM-FILE
               ASSIGN TO BILLFILE
               ORGANIZATION IS INDEXED
               ACCESS MODE IS DYNAMIC
               RECORD KEY IS BILL-ID OF WS-BILL-REC
               FILE STATUS IS WS-BILL-STATUS.

       DATA DIVISION.
       FILE SECTION.
       FD  RATED-INPUT-FILE
           RECORD CONTAINS 180 CHARACTERS.
       01  RATED-INPUT-REC             PIC X(180).

       FD  BILL-VSAM-FILE
           RECORD CONTAINS 250 CHARACTERS.
       01  BILL-VSAM-REC               PIC X(250).

       WORKING-STORAGE SECTION.
           EXEC SQL
               INCLUDE SQLCA
           END-EXEC.
           COPY ERRCODES.
           COPY DCLSUBS.
           COPY DCLBILLS.
           COPY BILLREC.

       01  WS-RAT-STATUS               PIC X(2).
       01  WS-BILL-STATUS              PIC X(2).
       01  WS-EOF-FLAG                 PIC X VALUE 'N'.
           88  WS-EOF                  VALUE 'Y'.
       01  WS-BILLS-CREATED            PIC 9(9) COMP.
       01  WS-BILLS-UPDATED            PIC 9(9) COMP.
       01  WS-ERRORS                   PIC 9(9) COMP.

       01  WS-BILL-REC.
           COPY BILLREC.

       01  WS-RATED-INPUT.
           05  RI-MSISDN               PIC X(15).
           05  RI-PLAN-CODE            PIC X(8).
           05  RI-BASE-CHARGE          PIC S9(7)V99 COMP-3.
           05  RI-VOICE-CHARGE         PIC S9(7)V99 COMP-3.
           05  RI-DATA-CHARGE          PIC S9(7)V99 COMP-3.
           05  RI-SMS-CHARGE           PIC S9(5)V99 COMP-3.
           05  RI-SUBTOTAL             PIC S9(7)V99 COMP-3.
           05  RI-DISCOUNT             PIC S9(7)V99 COMP-3.
           05  RI-TAX                  PIC S9(5)V99 COMP-3.
           05  RI-TOTAL                PIC S9(7)V99 COMP-3.
           05  RI-PERIOD-START         PIC 9(6).
           05  RI-PERIOD-END           PIC 9(6).
           05  RI-CDR-COUNT            PIC 9(6) COMP.
           05  FILLER                  PIC X(70).

       01  WS-BILL-ID-SEED             PIC 9(12) COMP.
       01  WS-BILL-ID-STR              PIC X(12).
       01  WS-PACK-INPUT               PIC S9(15) COMP-3.
       01  WS-PACK-OUTPUT              PIC X(8).
       01  WS-PACK-PGMNAME             PIC X(8).
       01  WS-JCL-PARM                 PIC X(8).

       EXEC SQL
           DECLARE CSR-SUBSCRIBER CURSOR FOR
               SELECT MSISDN, ACCOUNT_NUM, LAST_NAME, FIRST_NAME,
                      PLAN_CODE, STATUS_CODE, BILLING_DAY,
                      CREDIT_LIMIT, CURRENT_BALANCE
               FROM   TELDB.SUBSCRIBERS
               WHERE  STATUS_CODE = 'AC'
               ORDER BY MSISDN
           FOR READ ONLY
       END-EXEC.

       PROCEDURE DIVISION.
       MAIN-CONTROL.
           PERFORM INITIALIZE-PROGRAM
           PERFORM OPEN-DB2-CURSOR
           PERFORM PROCESS-BILLING UNTIL WS-EOF
           PERFORM CLOSE-DB2-CURSOR
           PERFORM TERMINATE-PROGRAM
           STOP RUN.

       INITIALIZE-PROGRAM.
           MOVE 'N'     TO WS-EOF-FLAG
           MOVE ZERO    TO WS-BILLS-CREATED WS-BILLS-UPDATED WS-ERRORS
           MOVE 1       TO WS-BILL-ID-SEED
           OPEN INPUT  RATED-INPUT-FILE
           OPEN I-O    BILL-VSAM-FILE

      *    GET PARM FOR PACK ROUTINE NAME (ANTI-PATTERN: DYNAMIC CALL) *
           ACCEPT WS-JCL-PARM FROM ENVIRONMENT 'PACK_ROUTINE'
           IF WS-JCL-PARM = SPACES
               MOVE 'TELPKDEC' TO WS-PACK-PGMNAME
           ELSE
               MOVE WS-JCL-PARM TO WS-PACK-PGMNAME
           END-IF
           DISPLAY 'TELBIL01: USING PACK ROUTINE ' WS-PACK-PGMNAME.

       OPEN-DB2-CURSOR.
           EXEC SQL
               OPEN CSR-SUBSCRIBER
           END-EXEC
           IF SQLCODE NOT = 0
               DISPLAY 'TELBIL01: CURSOR OPEN FAILED SQLCODE='
                       SQLCODE
               MOVE 12 TO RETURN-CODE
               STOP RUN
           END-IF.

       PROCESS-BILLING.
           EXEC SQL
               FETCH CSR-SUBSCRIBER
               INTO :DCLE-MSISDN, :DCLE-ACCOUNT-NUM,
                    :DCLE-LNAME-LEN :DCLE-LNAME-TEXT,
                    :DCLE-FNAME-LEN :DCLE-FNAME-TEXT,
                    :DCLE-PLAN-CODE, :DCLE-STATUS-CODE,
                    :DCLE-BILLING-DAY,
                    :DCLE-CREDIT-LIMIT, :DCLE-CURRENT-BALANCE
           END-EXEC

           EVALUATE SQLCODE
               WHEN 0
                   PERFORM FINALIZE-SUBSCRIBER-BILL
               WHEN 100
                   SET WS-EOF TO TRUE
               WHEN OTHER
                   DISPLAY 'TELBIL01: FETCH ERROR SQLCODE=' SQLCODE
                   ADD 1 TO WS-ERRORS
                   MOVE 8 TO RETURN-CODE
           END-EVALUATE.

       FINALIZE-SUBSCRIBER-BILL.
      *    GENERATE BILL ID USING HLASM PACK ROUTINE (DYNAMIC CALL)   *
           MOVE WS-BILL-ID-SEED TO WS-PACK-INPUT

      *    ANTI-PATTERN: DYNAMIC CALL - CAST CANNOT RESOLVE TARGET    *
           CALL WS-PACK-PGMNAME
               USING WS-PACK-INPUT WS-PACK-OUTPUT
               ON EXCEPTION
                   MOVE ALL '*' TO WS-PACK-OUTPUT
           END-CALL

           MOVE WS-PACK-OUTPUT TO WS-BILL-ID-STR
           ADD 1 TO WS-BILL-ID-SEED

      *    BUILD BILL VSAM RECORD                                      *
           INITIALIZE WS-BILL-REC
           MOVE WS-BILL-ID-STR     TO BILL-ID OF WS-BILL-REC
           MOVE DCLE-MSISDN        TO BILL-MSISDN OF WS-BILL-REC
           MOVE DCLE-ACCOUNT-NUM   TO BILL-ACCOUNT-NUM OF WS-BILL-REC
           MOVE 'OP'               TO BILL-STATUS OF WS-BILL-REC
           MOVE DCLE-PLAN-CODE     TO BILL-PLAN-CODE OF WS-BILL-REC

      *    WRITE BILL TO VSAM                                          *
           WRITE BILL-VSAM-REC FROM WS-BILL-REC
           EVALUATE WS-BILL-STATUS
               WHEN '00'
                   ADD 1 TO WS-BILLS-CREATED
               WHEN '22'
                   PERFORM UPDATE-EXISTING-BILL
               WHEN OTHER
                   DISPLAY 'TELBIL01: VSAM WRITE ERR ' WS-BILL-STATUS
                   ADD 1 TO WS-ERRORS
           END-EVALUATE

      *    INSERT BILL RECORD INTO DB2                                 *
           EXEC SQL
               INSERT INTO TELDB.BILLS
                   (BILL_ID, MSISDN, ACCOUNT_NUM, STATUS_CODE,
                    BASE_CHARGE, TOTAL_AMOUNT, AMOUNT_DUE, CDR_COUNT)
               VALUES
                   (:DCLB-BILL-ID, :DCLB-MSISDN, :DCLB-ACCOUNT-NUM,
                    'OP', :DCLB-BASE-CHARGE,
                    :DCLB-TOTAL-AMOUNT, :DCLB-AMOUNT-DUE,
                    :DCLB-CDR-COUNT)
           END-EXEC
           IF SQLCODE NOT = 0 AND SQLCODE NOT = -803
               DISPLAY 'TELBIL01: DB2 INSERT ERR SQLCODE=' SQLCODE
               ADD 1 TO WS-ERRORS
           END-IF.

       UPDATE-EXISTING-BILL.
           ADD 1 TO WS-BILLS-UPDATED.

       CLOSE-DB2-CURSOR.
           EXEC SQL
               CLOSE CSR-SUBSCRIBER
           END-EXEC.

       TERMINATE-PROGRAM.
           CLOSE RATED-INPUT-FILE BILL-VSAM-FILE
           DISPLAY 'TELBIL01: BILLS CREATED=' WS-BILLS-CREATED
           DISPLAY 'TELBIL01: BILLS UPDATED=' WS-BILLS-UPDATED
           DISPLAY 'TELBIL01: ERRORS='        WS-ERRORS.
