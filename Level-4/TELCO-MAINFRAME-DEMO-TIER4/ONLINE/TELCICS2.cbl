      *================================================================*
      * PROGRAM:  TELCICS2  (SCREEN 2 OF 3 - PAYMENT ENTRY)           *
      * PURPOSE:  ACCEPTS PAYMENT DETAILS, VALIDATES, ISSUES SYNCPOINT*
      *           CARRIES COMMAREA STATE FROM TELCICS1                *
      * CICS TRANSACTION: TPAY                                        *
      * FLOW:  TELCICS1 -> TELCICS2 -> TELCICS3 (COMMAREA CHAIN)      *
      * KEY: USES SYNCPOINT TO PROTECT VSAM + PAYMENT QUEUE UPDATE    *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TELCICS2.
       AUTHOR. MAINFRAME-BILLING-TEAM.
       DATE-WRITTEN. 2000-05-01.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
           COPY COMMAREA.
           COPY ERRCODES.

       01  WS-RESP                     PIC S9(8) COMP.
       01  WS-RESP2                    PIC S9(8) COMP.
       01  WS-PAYMENT-METHOD           PIC X(2).
       01  WS-PAYMENT-AMOUNT-STR       PIC X(12).
       01  WS-PAYMENT-AMOUNT-NUM       PIC S9(7)V99 COMP-3.
       01  WS-AUTH-CODE-GEN            PIC X(8).
       01  WS-TIMESTAMP-STR            PIC X(20).

       01  WS-MAP-PAY.
           05  WS-MAP-MSISDN           PIC X(15).
           05  WS-MAP-NAME             PIC X(45).
           05  WS-MAP-BILL-ID          PIC X(12).
           05  WS-MAP-AMT-DUE          PIC ZZZ,ZZZ.99-.
           05  WS-MAP-PAY-AMT          PIC X(12).
           05  WS-MAP-PAY-METHOD       PIC X(2).
           05  WS-MAP-PAY-REF          PIC X(16).
           05  WS-MAP-MSG              PIC X(60).

       LINKAGE SECTION.
       01  DFHCOMMAREA                 PIC X(512).

       PROCEDURE DIVISION.
       MAIN-CONTROL.
           IF EIBCALEN = ZERO
               PERFORM INVALID-ENTRY
           ELSE
               MOVE DFHCOMMAREA TO WS-COMMAREA
               IF CA-FUNCTION-CODE = 'CANC'
                   PERFORM CANCEL-TRANSACTION
               ELSE
                   IF CA-SCREEN-INQUIRY
                       PERFORM DISPLAY-PAYMENT-SCREEN
                   ELSE
                       PERFORM PROCESS-PAYMENT-INPUT
                   END-IF
               END-IF
           END-IF
           STOP RUN.

       INVALID-ENTRY.
           EXEC CICS SEND TEXT
                          FROM('INVALID ENTRY - USE TMEN MENU')
                          ERASE
           END-EXEC
           EXEC CICS RETURN END-EXEC.

       DISPLAY-PAYMENT-SCREEN.
           SET CA-SCREEN-PAYMENT TO TRUE
           MOVE CA-MSISDN          TO WS-MAP-MSISDN
           MOVE CA-SUBSCRIBER-NAME TO WS-MAP-NAME
           MOVE CA-BILL-ID         TO WS-MAP-BILL-ID
           MOVE CA-AMOUNT-DUE      TO WS-MAP-AMT-DUE
           EXEC CICS SEND MAP('TELPAY  ')
                         MAPSET('TELBMS02')
                         FROM(WS-MAP-PAY)
                         ERASE
                         RESP(WS-RESP)
           END-EXEC
           EXEC CICS RETURN TRANSID('TPAY')
                            COMMAREA(WS-COMMAREA)
                            LENGTH(512)
           END-EXEC.

       PROCESS-PAYMENT-INPUT.
           EXEC CICS RECEIVE MAP('TELPAY  ')
                             MAPSET('TELBMS02')
                             INTO(WS-MAP-PAY)
                             RESP(WS-RESP)
           END-EXEC
           MOVE WS-MAP-PAY-AMT  TO WS-PAYMENT-AMOUNT-STR
           MOVE FUNCTION NUMVAL(WS-PAYMENT-AMOUNT-STR)
                                TO WS-PAYMENT-AMOUNT-NUM
           MOVE WS-MAP-PAY-METHOD TO WS-PAYMENT-METHOD
           PERFORM VALIDATE-PAYMENT
           IF NOT CA-OK
               MOVE CA-ERROR-MESSAGE TO WS-MAP-MSG
               EXEC CICS SEND MAP('TELPAY  ')
                             MAPSET('TELBMS02')
                             FROM(WS-MAP-PAY)
                             DATAONLY
               END-EXEC
               EXEC CICS RETURN TRANSID('TPAY')
                                COMMAREA(WS-COMMAREA)
                                LENGTH(512)
               END-EXEC
           END-IF
           PERFORM WRITE-PAYMENT-RECORD
           EXEC CICS SYNCPOINT RESP(WS-RESP) END-EXEC
           IF WS-RESP NOT = DFHRESP(NORMAL)
               EXEC CICS SYNCPOINT ROLLBACK END-EXEC
               MOVE 'PAYMENT SYNC FAILED - PLEASE RETRY'
                   TO CA-ERROR-MESSAGE
               SET CA-DB-ERROR TO TRUE
               EXEC CICS RETURN TRANSID('TPAY')
                                COMMAREA(WS-COMMAREA)
                                LENGTH(512)
               END-EXEC
           END-IF
           EXEC CICS XCTL PROGRAM('TELCICS3')
                          COMMAREA(WS-COMMAREA)
                          LENGTH(512)
           END-EXEC.

       VALIDATE-PAYMENT.
           SET CA-OK TO TRUE
           IF WS-PAYMENT-AMOUNT-NUM <= ZERO
               SET CA-INVALID-DATA TO TRUE
               MOVE 'PAYMENT AMOUNT MUST BE GREATER THAN ZERO'
                   TO CA-ERROR-MESSAGE
               EXIT PARAGRAPH
           END-IF
           IF WS-PAYMENT-AMOUNT-NUM > CA-AMOUNT-DUE * 2
               SET CA-INVALID-DATA TO TRUE
               MOVE 'PAYMENT EXCEEDS TWICE AMOUNT DUE - VERIFY'
                   TO CA-ERROR-MESSAGE
               EXIT PARAGRAPH
           END-IF
           IF WS-PAYMENT-METHOD NOT = 'CC' AND
              WS-PAYMENT-METHOD NOT = 'DC' AND
              WS-PAYMENT-METHOD NOT = 'AC'
               SET CA-INVALID-DATA TO TRUE
               MOVE 'INVALID PAYMENT METHOD - USE CC DC OR AC'
                   TO CA-ERROR-MESSAGE
           END-IF.

       WRITE-PAYMENT-RECORD.
           MOVE WS-PAYMENT-AMOUNT-NUM TO CA-PAY-AMOUNT
           MOVE WS-PAYMENT-METHOD     TO CA-PAY-METHOD
           MOVE WS-MAP-PAY-REF        TO CA-PAY-REFERENCE
           EXEC CICS ASKTIME ABSTIME(WS-TIMESTAMP-STR) END-EXEC
           MOVE WS-TIMESTAMP-STR      TO CA-PAY-TIMESTAMP
           EXEC CICS GETMAIN SET(ADDRESS OF WS-AUTH-CODE-GEN)
                              FLENGTH(8)
           END-EXEC
           MOVE EIBTASKN               TO CA-PAY-AUTH-CODE
           EXEC CICS WRITE FILE('TELPAYFN')
                           FROM(CA-PAYMENT-DATA)
                           RIDFLD(CA-BILL-ID)
                           RESP(WS-RESP)
           END-EXEC.

       CANCEL-TRANSACTION.
           EXEC CICS SEND TEXT
                          FROM('PAYMENT CANCELLED.')
                          ERASE
           END-EXEC
           EXEC CICS RETURN END-EXEC.
