      *================================================================*
      * PROGRAM:  TELCICS3  (SCREEN 3 OF 3 - CONFIRMATION)            *
      * PURPOSE:  DISPLAYS PAYMENT CONFIRMATION, PRINTS RECEIPT,      *
      *           ENDS THE 3-SCREEN DIALOG COMMAREA CHAIN             *
      * CICS TRANSACTION: TCNF (FINAL STEP - NO RETURN TRANSID)       *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TELCICS3.
       AUTHOR. MAINFRAME-BILLING-TEAM.
       DATE-WRITTEN. 2000-05-01.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
           COPY COMMAREA.
           COPY ERRCODES.

       01  WS-RESP                     PIC S9(8) COMP.
       01  WS-RESP2                    PIC S9(8) COMP.
       01  WS-CONF-DATA.
           05  WS-CONF-MSISDN          PIC X(15).
           05  WS-CONF-NAME            PIC X(45).
           05  WS-CONF-BILL-ID         PIC X(12).
           05  WS-CONF-AMT-PAID        PIC ZZZ,ZZZ.99-.
           05  WS-CONF-REMAINING       PIC ZZZ,ZZZ.99-.
           05  WS-CONF-AUTH-CODE       PIC X(8).
           05  WS-CONF-TIMESTAMP       PIC X(20).
           05  WS-CONF-MSG             PIC X(60).

       LINKAGE SECTION.
       01  DFHCOMMAREA                 PIC X(512).

       PROCEDURE DIVISION.
       MAIN-CONTROL.
           IF EIBCALEN = ZERO
               EXEC CICS RETURN END-EXEC
           END-IF
           MOVE DFHCOMMAREA TO WS-COMMAREA
           PERFORM BUILD-CONFIRMATION
           PERFORM DISPLAY-CONFIRMATION
           PERFORM WRITE-AUDIT-LOG
           EXEC CICS RETURN END-EXEC.

       BUILD-CONFIRMATION.
           MOVE CA-MSISDN          TO WS-CONF-MSISDN
           MOVE CA-SUBSCRIBER-NAME TO WS-CONF-NAME
           MOVE CA-BILL-ID         TO WS-CONF-BILL-ID
           MOVE CA-PAY-AMOUNT      TO WS-CONF-AMT-PAID
           COMPUTE WS-CONF-REMAINING NUMERIC =
               CA-AMOUNT-DUE - CA-PAY-AMOUNT
           MOVE CA-PAY-AUTH-CODE   TO WS-CONF-AUTH-CODE
           MOVE CA-PAY-TIMESTAMP   TO WS-CONF-TIMESTAMP
           MOVE 'PAYMENT PROCESSED SUCCESSFULLY'
                                   TO WS-CONF-MSG.

       DISPLAY-CONFIRMATION.
           EXEC CICS SEND MAP('TELCNF  ')
                         MAPSET('TELBMS03')
                         FROM(WS-CONF-DATA)
                         ERASE
                         RESP(WS-RESP)
           END-EXEC.

       WRITE-AUDIT-LOG.
           EXEC CICS WRITEQ TD QUEUE('TELAUDT ')
                              FROM(WS-COMMAREA)
                              LENGTH(512)
                              RESP(WS-RESP)
           END-EXEC
           IF WS-RESP NOT = DFHRESP(NORMAL)
               DISPLAY 'TELCICS3: AUDIT LOG WRITE FAILED RESP=' WS-RESP
           END-IF.
