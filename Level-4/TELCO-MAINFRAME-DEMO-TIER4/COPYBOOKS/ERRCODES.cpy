      *================================================================*
      * COPYBOOK: ERRCODES                                             *
      * PURPOSE:  STANDARD ERROR CODES AND RETURN CODES               *
      *           88-LEVEL CONDITIONS FOR ALL PROGRAMS                 *
      *================================================================*
       01  WS-RETURN-CODE              PIC S9(4) COMP.
           88  WS-RC-SUCCESS           VALUE +0.
           88  WS-RC-WARN              VALUE +4.
           88  WS-RC-ERROR             VALUE +8.
           88  WS-RC-FATAL             VALUE +12.
           88  WS-RC-ABEND             VALUE +16.

       01  WS-FILE-STATUS              PIC X(2).
           88  WS-FS-OK                VALUE '00'.
           88  WS-FS-EOF               VALUE '10'.
           88  WS-FS-DUP-KEY           VALUE '22'.
           88  WS-FS-NOT-FOUND         VALUE '23'.
           88  WS-FS-KEY-BOUNDARY      VALUE '24'.
           88  WS-FS-SEQ-ERROR         VALUE '21'.
           88  WS-FS-PERM-ERROR        VALUES '30' THRU '39'.
           88  WS-FS-LOGIC-ERROR       VALUES '40' THRU '49'.

       01  WS-DB2-STATUS               PIC S9(9) COMP.
           88  WS-DB2-OK               VALUE +0.
           88  WS-DB2-NOT-FOUND        VALUE +100.
           88  WS-DB2-DUP-KEY          VALUE -803.
           88  WS-DB2-UNAVAIL          VALUE -904.
           88  WS-DB2-DEADLOCK         VALUE -911.
           88  WS-DB2-TIMEOUT          VALUE -913.

       01  WS-ERROR-CODE               PIC X(8).
       01  WS-ERROR-TEXT               PIC X(80).
       01  WS-PROGRAM-NAME             PIC X(8).
       01  WS-PARAGRAPH-NAME           PIC X(30).
