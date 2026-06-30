      *================================================================*
      * PROGRAM:  TELCICS1  (SCREEN 1 OF 3 - SUBSCRIBER INQUIRY)      *
      * PURPOSE:  ACCEPTS MSISDN INPUT, READS SUBSCRIBER + BILL DATA  *
      *           FROM VSAM, DISPLAYS ACCOUNT SUMMARY                 *
      * CICS TRANSACTION: TINQ                                        *
      * FLOW:  TELCMEN -> TELCICS1 -> TELCICS2 (COMMAREA CHAIN)       *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TELCICS1.
       AUTHOR. MAINFRAME-BILLING-TEAM.
       DATE-WRITTEN. 2000-05-01.

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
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
       FD  SUBSCRIBER-FILE
           RECORD CONTAINS 250 CHARACTERS.
       01  SUB-VSAM-REC                PIC X(250).

       FD  BILL-FILE
           RECORD CONTAINS 250 CHARACTERS.
       01  BILL-VSAM-REC               PIC X(250).

       WORKING-STORAGE SECTION.
           COPY COMMAREA.
           COPY ERRCODES.
           COPY SUBRECRD.
           COPY BILLREC.

       01  WS-SUB-STATUS               PIC X(2).
       01  WS-BILL-STATUS              PIC X(2).
       01  WS-RESP                     PIC S9(8) COMP.
       01  WS-RESP2                    PIC S9(8) COMP.
       01  WS-SUB-REC.
           COPY SUBRECRD.
       01  WS-BILL-REC.
           COPY BILLREC.

       01  WS-MAP-DATA.
           05  WS-MAP-MSISDN           PIC X(15).
           05  WS-MAP-NAME             PIC X(45).
           05  WS-MAP-PLAN             PIC X(8).
           05  WS-MAP-STATUS           PIC X(2).
           05  WS-MAP-BALANCE          PIC ZZZ,ZZZ.99-.
           05  WS-MAP-BILL-ID          PIC X(12).
           05  WS-MAP-DUE-AMT          PIC ZZZ,ZZZ.99-.
           05  WS-MAP-DUE-DATE         PIC X(10).
           05  WS-MAP-MSG              PIC X(60).

       LINKAGE SECTION.
       01  DFHCOMMAREA                 PIC X(512).

       PROCEDURE DIVISION.
       MAIN-CONTROL.
           IF EIBCALEN = ZERO
               PERFORM FIRST-TIME-DISPLAY
           ELSE
               MOVE DFHCOMMAREA TO WS-COMMAREA
               PERFORM PROCESS-INQUIRY-INPUT
           END-IF
           STOP RUN.

       FIRST-TIME-DISPLAY.
           INITIALIZE WS-COMMAREA WS-MAP-DATA
           MOVE 'TINQ' TO CA-TRANSACTION-ID
           SET  CA-SCREEN-INQUIRY TO TRUE
           EXEC CICS SEND MAP('TELINQ  ')
                         MAPSET('TELBMS01')
                         MAPONLY
                         ERASE
                         RESP(WS-RESP)
           END-EXEC
           EXEC CICS RETURN TRANSID('TINQ')
                            COMMAREA(WS-COMMAREA)
                            LENGTH(512)
           END-EXEC.

       PROCESS-INQUIRY-INPUT.
           EXEC CICS RECEIVE MAP('TELINQ  ')
                             MAPSET('TELBMS01')
                             INTO(WS-MAP-DATA)
                             RESP(WS-RESP)
                             RESP2(WS-RESP2)
           END-EXEC

           IF WS-RESP = DFHRESP(MAPFAIL)
               MOVE 'NO DATA ENTERED - PLEASE ENTER MSISDN'
                   TO CA-ERROR-MESSAGE
               PERFORM REDISPLAY-INQUIRY
               EXEC CICS RETURN TRANSID('TINQ')
                                COMMAREA(WS-COMMAREA)
                                LENGTH(512)
               END-EXEC
           END-IF

           MOVE WS-MAP-MSISDN TO CA-MSISDN
           PERFORM READ-SUBSCRIBER-DATA
           PERFORM READ-BILL-DATA
           PERFORM DISPLAY-ACCOUNT-SUMMARY

           EXEC CICS RETURN TRANSID('TINQ')
                            COMMAREA(WS-COMMAREA)
                            LENGTH(512)
           END-EXEC.

       READ-SUBSCRIBER-DATA.
           MOVE CA-MSISDN TO SUB-MSISDN OF WS-SUB-REC
           EXEC CICS READ FILE('TELSUBFN')
                          INTO(WS-SUB-REC)
                          RIDFLD(CA-MSISDN)
                          RESP(WS-RESP)
                          RESP2(WS-RESP2)
           END-EXEC
           EVALUATE WS-RESP
               WHEN DFHRESP(NORMAL)
                   MOVE SUB-MSISDN       OF WS-SUB-REC TO CA-MSISDN
                   MOVE SUB-ACCOUNT-NUM  OF WS-SUB-REC TO CA-ACCOUNT-NUM
                   STRING SUB-FIRST-NAME OF WS-SUB-REC DELIMITED SPACE
                          ' '            DELIMITED SIZE
                          SUB-LAST-NAME  OF WS-SUB-REC DELIMITED SPACE
                       INTO CA-SUBSCRIBER-NAME
                   MOVE SUB-PLAN-CODE    OF WS-SUB-REC TO CA-PLAN-CODE
                   MOVE SUB-CURRENT-BALANCE OF WS-SUB-REC
                                         TO CA-CURRENT-BALANCE
                   MOVE SUB-STATUS-CODE  OF WS-SUB-REC TO CA-STATUS-CODE
                   SET  CA-OK            TO TRUE
               WHEN DFHRESP(NOTFND)
                   SET  CA-NOT-FOUND     TO TRUE
                   MOVE 'SUBSCRIBER NOT FOUND: '
                       TO CA-ERROR-MESSAGE(1:22)
                   MOVE CA-MSISDN TO CA-ERROR-MESSAGE(23:15)
               WHEN OTHER
                   SET  CA-DB-ERROR      TO TRUE
                   MOVE 'VSAM READ ERROR - CONTACT SUPPORT'
                       TO CA-ERROR-MESSAGE
           END-EVALUATE.

       READ-BILL-DATA.
           IF NOT CA-OK
               EXIT PARAGRAPH
           END-IF
           EXEC CICS STARTBR FILE('TELBILLN')
                              RIDFLD(CA-MSISDN)
                              RESP(WS-RESP)
           END-EXEC
           IF WS-RESP = DFHRESP(NORMAL)
               EXEC CICS READNEXT FILE('TELBILLN')
                                  INTO(WS-BILL-REC)
                                  RIDFLD(CA-MSISDN)
                                  RESP(WS-RESP)
               END-EXEC
               IF WS-RESP = DFHRESP(NORMAL)
                   MOVE BILL-ID         OF WS-BILL-REC TO CA-BILL-ID
                   MOVE BILL-TOTAL-AMOUNT OF WS-BILL-REC TO CA-BILL-AMOUNT
                   MOVE BILL-AMOUNT-DUE OF WS-BILL-REC TO CA-AMOUNT-DUE
                   MOVE BILL-STATUS     OF WS-BILL-REC TO CA-BILL-STATUS
               END-IF
               EXEC CICS ENDBR FILE('TELBILLN') END-EXEC
           END-IF.

       DISPLAY-ACCOUNT-SUMMARY.
           MOVE CA-MSISDN           TO WS-MAP-MSISDN
           MOVE CA-SUBSCRIBER-NAME  TO WS-MAP-NAME
           MOVE CA-PLAN-CODE        TO WS-MAP-PLAN
           MOVE CA-STATUS-CODE      TO WS-MAP-STATUS
           MOVE CA-CURRENT-BALANCE  TO WS-MAP-BALANCE
           MOVE CA-BILL-ID          TO WS-MAP-BILL-ID
           MOVE CA-AMOUNT-DUE       TO WS-MAP-DUE-AMT
           MOVE CA-ERROR-MESSAGE    TO WS-MAP-MSG
           EXEC CICS SEND MAP('TELINQ  ')
                         MAPSET('TELBMS01')
                         FROM(WS-MAP-DATA)
                         ERASE
                         RESP(WS-RESP)
           END-EXEC.

       REDISPLAY-INQUIRY.
           MOVE CA-ERROR-MESSAGE TO WS-MAP-MSG
           EXEC CICS SEND MAP('TELINQ  ')
                         MAPSET('TELBMS01')
                         FROM(WS-MAP-DATA)
                         DATAONLY
                         RESP(WS-RESP)
           END-EXEC.
