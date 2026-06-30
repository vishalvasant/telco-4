      *================================================================*
      * PROGRAM:  TELCMEN  (CICS MENU / ROUTER)                       *
      * PURPOSE:  MAIN MENU FOR TELECOM BILLING ONLINE SYSTEM         *
      *           ROUTES TO INQUIRY (TELCICS1) OR ADMIN FUNCTIONS     *
      * CICS TRANSACTION: TMEN                                        *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TELCMEN.
       AUTHOR. MAINFRAME-BILLING-TEAM.
       DATE-WRITTEN. 2000-05-01.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
           COPY COMMAREA.
           COPY ERRCODES.

       01  WS-DFHCOMMAREA              PIC X(512).
       01  WS-RESP                     PIC S9(8) COMP.
       01  WS-RESP2                    PIC S9(8) COMP.
       01  WS-MENU-SELECTION           PIC X(1).
           88  WS-SEL-INQUIRY          VALUE '1'.
           88  WS-SEL-PAYMENT          VALUE '2'.
           88  WS-SEL-ADMIN            VALUE '9'.
           88  WS-SEL-EXIT             VALUE 'X'.

       LINKAGE SECTION.
       01  DFHCOMMAREA                 PIC X(512).

       PROCEDURE DIVISION.
       MAIN-CONTROL.
           IF EIBCALEN = ZERO
               PERFORM FIRST-TIME-ENTRY
           ELSE
               MOVE DFHCOMMAREA TO WS-COMMAREA
               PERFORM PROCESS-MENU-INPUT
           END-IF
           STOP RUN.

       FIRST-TIME-ENTRY.
           INITIALIZE WS-COMMAREA
           MOVE 'TMEN' TO CA-TRANSACTION-ID
           MOVE 00     TO CA-SCREEN-NUM
           EXEC CICS SEND MAP('TELMMEN ')
                         MAPSET('TELBMS04')
                         MAPONLY
                         ERASE
                         RESP(WS-RESP)
           END-EXEC
           EXEC CICS RETURN TRANSID('TMEN')
                            COMMAREA(WS-COMMAREA)
                            LENGTH(512)
           END-EXEC.

       PROCESS-MENU-INPUT.
           EXEC CICS RECEIVE MAP('TELMMEN ')
                             MAPSET('TELBMS04')
                             INTO(WS-COMMAREA)
                             RESP(WS-RESP)
                             RESP2(WS-RESP2)
           END-EXEC
           EVALUATE TRUE
               WHEN WS-SEL-INQUIRY
                   EXEC CICS XCTL PROGRAM('TELCICS1')
                                  COMMAREA(WS-COMMAREA)
                                  LENGTH(512)
                   END-EXEC
               WHEN WS-SEL-PAYMENT
                   EXEC CICS XCTL PROGRAM('TELCICS2')
                                  COMMAREA(WS-COMMAREA)
                                  LENGTH(512)
                   END-EXEC
               WHEN WS-SEL-EXIT
                   EXEC CICS SEND TEXT
                                  FROM('SESSION ENDED. THANK YOU.')
                                  ERASE
                   END-EXEC
                   EXEC CICS RETURN END-EXEC
               WHEN OTHER
                   MOVE 'INVALID SELECTION' TO CA-ERROR-MESSAGE
                   EXEC CICS RETURN TRANSID('TMEN')
                                    COMMAREA(WS-COMMAREA)
                                    LENGTH(512)
                   END-EXEC
           END-EVALUATE.
