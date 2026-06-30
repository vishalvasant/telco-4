      *================================================================*
      * PROGRAM:  TELJUL01                                             *
      * PURPOSE:  JULIAN DATE CONVERTER - CONVERTS BETWEEN JULIAN     *
      *           (YYDDD) AND GREGORIAN (YYMMDD / YYYYMMDD) FORMATS   *
      *                                                                *
      * ANTI-PATTERN: JULIAN DATE YYDDD FORMAT THROUGHOUT             *
      *   All internal date arithmetic uses 2-digit year YYDDD.       *
      *   Called by batch programs that archive and compare dates      *
      *   across CDR history going back to 1997.                      *
      *   Any date comparison between 1999 and post-2000 records      *
      *   will sort INCORRECTLY (990365 > 000001).                    *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TELJUL01.
       AUTHOR. MAINFRAME-BILLING-TEAM.
       DATE-WRITTEN. 1997-01-10.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-DAYS-IN-MONTH.
           05  FILLER PIC 9(2) VALUE 31.
           05  FILLER PIC 9(2) VALUE 28.
           05  FILLER PIC 9(2) VALUE 31.
           05  FILLER PIC 9(2) VALUE 30.
           05  FILLER PIC 9(2) VALUE 31.
           05  FILLER PIC 9(2) VALUE 30.
           05  FILLER PIC 9(2) VALUE 31.
           05  FILLER PIC 9(2) VALUE 31.
           05  FILLER PIC 9(2) VALUE 30.
           05  FILLER PIC 9(2) VALUE 31.
           05  FILLER PIC 9(2) VALUE 30.
           05  FILLER PIC 9(2) VALUE 31.

       01  WS-DAYS-TABLE REDEFINES WS-DAYS-IN-MONTH.
           05  WS-MONTH-DAYS           PIC 9(2) OCCURS 12 TIMES.

       01  WS-WORK-MONTH               PIC 9(2).
       01  WS-WORK-DAY                 PIC 9(3).
       01  WS-DAY-COUNT                PIC 9(3).
       01  WS-LEAP-FLAG                PIC X VALUE 'N'.
           88  WS-LEAP-YEAR            VALUE 'Y'.

       LINKAGE SECTION.
       01  LS-JULIAN-DATE              PIC 9(5).
       01  LS-GREGORIAN-DATE           PIC 9(6).
       01  LS-DIRECTION                PIC X.
           88  LS-TO-GREGORIAN         VALUE 'G'.
           88  LS-TO-JULIAN            VALUE 'J'.

       PROCEDURE DIVISION USING LS-JULIAN-DATE
                                LS-GREGORIAN-DATE
                                LS-DIRECTION.
       MAIN-CONTROL.
           EVALUATE TRUE
               WHEN LS-TO-GREGORIAN
                   PERFORM JULIAN-TO-GREGORIAN
               WHEN LS-TO-JULIAN
                   PERFORM GREGORIAN-TO-JULIAN
           END-EVALUATE
           GOBACK.

       JULIAN-TO-GREGORIAN.
      *    INPUT: LS-JULIAN-DATE = YYDDD (2-DIGIT YEAR)               *
           MOVE LS-JULIAN-DATE(3:3)    TO WS-WORK-DAY
           MOVE LS-JULIAN-DATE(1:2)    TO LS-GREGORIAN-DATE(1:2)
           PERFORM CHECK-LEAP-YEAR
           MOVE 1 TO WS-WORK-MONTH
           PERFORM VARYING WS-WORK-MONTH FROM 1 BY 1
                   UNTIL WS-WORK-MONTH > 12
               IF WS-WORK-DAY <= WS-MONTH-DAYS(WS-WORK-MONTH)
                   MOVE WS-WORK-MONTH TO LS-GREGORIAN-DATE(3:2)
                   MOVE WS-WORK-DAY   TO LS-GREGORIAN-DATE(5:2)
                   STOP PERFORM
               END-IF
               SUBTRACT WS-MONTH-DAYS(WS-WORK-MONTH)
                       FROM WS-WORK-DAY
           END-PERFORM.

       GREGORIAN-TO-JULIAN.
      *    INPUT: LS-GREGORIAN-DATE = YYMMDD (2-DIGIT YEAR)           *
           MOVE LS-GREGORIAN-DATE(1:2) TO LS-JULIAN-DATE(1:2)
           MOVE LS-GREGORIAN-DATE(3:2) TO WS-WORK-MONTH
           MOVE LS-GREGORIAN-DATE(5:2) TO WS-WORK-DAY
           PERFORM CHECK-LEAP-YEAR
           MOVE ZERO TO WS-DAY-COUNT
           PERFORM VARYING WS-WORK-MONTH FROM 1 BY 1
                   UNTIL WS-WORK-MONTH >
                         FUNCTION NUMVAL(LS-GREGORIAN-DATE(3:2))
               ADD WS-MONTH-DAYS(WS-WORK-MONTH) TO WS-DAY-COUNT
           END-PERFORM
           ADD WS-WORK-DAY TO WS-DAY-COUNT
           MOVE WS-DAY-COUNT TO LS-JULIAN-DATE(3:3).

       CHECK-LEAP-YEAR.
           MOVE 'N' TO WS-LEAP-FLAG
           EVALUATE TRUE
               WHEN FUNCTION MOD(LS-GREGORIAN-DATE(1:2), 4) = 0
                   MOVE 'Y' TO WS-LEAP-FLAG
                   MOVE 29 TO WS-MONTH-DAYS(2)
               WHEN OTHER
                   MOVE 28 TO WS-MONTH-DAYS(2)
           END-EVALUATE.
