      *================================================================*
      * PROGRAM:  TELMTH01                                             *
      * PURPOSE:  MONTH-END CLOSE DRIVER - COORDINATES MONTH-END      *
      *           PROCESSING: ARCHIVAL, BALANCE ROLLUP, GDG WRITE     *
      * CALLED BY: TELMTH01.JCL (MONTH-END JOB STREAM)               *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TELMTH01.
       AUTHOR. MAINFRAME-BILLING-TEAM.
       DATE-WRITTEN. 2000-01-15.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
           COPY ERRCODES.
           COPY SUBRECRD.

       01  WS-MONTH-END-DATE           PIC 9(8).
       01  WS-PREV-MONTH               PIC 9(2).
       01  WS-PREV-YEAR                PIC 9(4).
       01  WS-SUBS-PROCESSED           PIC 9(9) COMP.
       01  WS-TOTAL-REVENUE            PIC S9(11)V99 COMP-3.
       01  WS-SUMMARY-RECORD.
           05  SR-PROCESS-DATE         PIC 9(8).
           05  SR-PERIOD-MONTH         PIC 9(2).
           05  SR-PERIOD-YEAR          PIC 9(4).
           05  SR-SUBS-PROCESSED       PIC 9(9).
           05  SR-TOTAL-REVENUE        PIC S9(11)V99 COMP-3.
           05  SR-STATUS               PIC X(4).

       PROCEDURE DIVISION.
       MAIN-CONTROL.
           PERFORM INITIALIZE-PROGRAM
           PERFORM COMPUTE-PREV-MONTH
           PERFORM RUN-MONTH-END-JOBS
           PERFORM WRITE-SUMMARY
           PERFORM TERMINATE-PROGRAM
           STOP RUN.

       INITIALIZE-PROGRAM.
           ACCEPT WS-MONTH-END-DATE FROM DATE YYYYMMDD
           MOVE ZERO TO WS-SUBS-PROCESSED WS-TOTAL-REVENUE
           DISPLAY 'TELMTH01: MONTH-END START DATE=' WS-MONTH-END-DATE.

       COMPUTE-PREV-MONTH.
           MOVE WS-MONTH-END-DATE(5:2) TO WS-PREV-MONTH
           MOVE WS-MONTH-END-DATE(1:4) TO WS-PREV-YEAR
           IF WS-PREV-MONTH = 1
               MOVE 12 TO WS-PREV-MONTH
               SUBTRACT 1 FROM WS-PREV-YEAR
           ELSE
               SUBTRACT 1 FROM WS-PREV-MONTH
           END-IF
           DISPLAY 'TELMTH01: CLOSING MONTH='
                   WS-PREV-MONTH '/' WS-PREV-YEAR.

       RUN-MONTH-END-JOBS.
           DISPLAY 'TELMTH01: STARTING REVENUE ROLLUP'
           CALL 'TELGDG01'
               ON EXCEPTION
                   DISPLAY 'TELMTH01: GDG ARCHIVE FAILED'
                   MOVE 8 TO RETURN-CODE
           END-CALL.

       WRITE-SUMMARY.
           MOVE WS-MONTH-END-DATE TO SR-PROCESS-DATE
           MOVE WS-PREV-MONTH     TO SR-PERIOD-MONTH
           MOVE WS-PREV-YEAR      TO SR-PERIOD-YEAR
           MOVE WS-SUBS-PROCESSED TO SR-SUBS-PROCESSED
           MOVE WS-TOTAL-REVENUE  TO SR-TOTAL-REVENUE
           MOVE 'COMP'            TO SR-STATUS
           DISPLAY 'TELMTH01: SUMMARY - SUBS=' WS-SUBS-PROCESSED
                   ' REVENUE=' WS-TOTAL-REVENUE.

       TERMINATE-PROGRAM.
           DISPLAY 'TELMTH01: MONTH-END COMPLETE'.
