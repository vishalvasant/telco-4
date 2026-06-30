      *================================================================*
      * COPYBOOK: WRKSTORE                                             *
      * PURPOSE:  COMMON WORKING STORAGE - NESTED COPYBOOK            *
      *           INCLUDES SUBRECRD AND ERRCODES VIA NESTED COPY      *
      * ANTI-PATTERN: NESTED INCLUDE CREATES HIDDEN COUPLING -        *
      *   CHANGING SUBRECRD FORCES RECOMPILE OF ALL WRKSTORE USERS    *
      *================================================================*
       01  WS-PROGRAM-ID               PIC X(8).
       01  WS-TIMESTAMP                PIC X(26).
       01  WS-DATE-WORK.
           05  WS-DATE-CCYY            PIC 9(4).
           05  WS-DATE-MM              PIC 9(2).
           05  WS-DATE-DD              PIC 9(2).
       01  WS-TIME-WORK.
           05  WS-TIME-HH              PIC 9(2).
           05  WS-TIME-MM-T            PIC 9(2).
           05  WS-TIME-SS              PIC 9(2).
       01  WS-BATCH-RUN-DATE           PIC 9(8).
       01  WS-BATCH-SEQ-NUM            PIC 9(8) COMP.
       01  WS-RECORDS-READ             PIC 9(9) COMP.
       01  WS-RECORDS-WRITTEN          PIC 9(9) COMP.
       01  WS-RECORDS-SKIPPED          PIC 9(9) COMP.
       01  WS-RECORDS-ERRORED          PIC 9(9) COMP.
      *----------------------------------------------------------------*
      * NESTED INCLUDE: SUBSCRIBER RECORD (TELCOPY1)                  *
      *----------------------------------------------------------------*
           COPY SUBRECRD.
      *----------------------------------------------------------------*
      * NESTED INCLUDE: ERROR CODES                                    *
      *----------------------------------------------------------------*
           COPY ERRCODES.
       01  WS-SWITCH-FLAGS.
           05  WS-END-OF-FILE-FLAG     PIC X(1).
               88  WS-END-OF-FILE      VALUE 'Y'.
               88  WS-NOT-END-OF-FILE  VALUE 'N'.
           05  WS-FIRST-RECORD-FLAG    PIC X(1).
               88  WS-FIRST-RECORD     VALUE 'Y'.
               88  WS-NOT-FIRST-RECORD VALUE 'N'.
           05  WS-SAVE-RESTART-FLAG    PIC X(1).
               88  WS-SAVE-RESTART     VALUE 'Y'.
           05  WS-CHECKPOINT-PENDING   PIC X(1).
               88  WS-DO-CHECKPOINT    VALUE 'Y'.
       01  WS-CHECKPOINT-COUNT         PIC 9(7) COMP.
       01  WS-CHECKPOINT-FREQ          PIC 9(7) COMP VALUE 5000.
       01  WS-ABEND-CODE               PIC 9(4) COMP.
