      *================================================================*
      * PROGRAM:  TELCDR01                                             *
      * PURPOSE:  CDR LOADER - READS RAW CDRs FROM ESDS INPUT FILE,   *
      *           VALIDATES, AND WRITES RATED CDRs TO KSDS OUTPUT     *
      * CALLED BY: TELDAY01 JOB (STEP010)                             *
      *                                                                *
      * ANTI-PATTERN: PARAGRAPH FALL-THROUGH                          *
      *   VALIDATE-CDR-RECORD does NOT have EXIT or STOP RUN          *
      *   Control FALLS THROUGH into WRITE-CDR-RECORD when validation *
      *   fails - the INVALID-CDR label is never actually branched to  *
      *   but code below it executes silently. CAST detects this as   *
      *   unreachable/ambiguous control flow.                          *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TELCDR01.
       AUTHOR. MAINFRAME-BILLING-TEAM.
       DATE-WRITTEN. 1997-03-14.
       DATE-COMPILED.

       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       SOURCE-COMPUTER. IBM-3090.
       OBJECT-COMPUTER. IBM-3090.

       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT CDR-INPUT-FILE
               ASSIGN TO CDRINPUT
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE IS SEQUENTIAL
               FILE STATUS IS WS-CDR-IN-STATUS.

           SELECT CDR-OUTPUT-FILE
               ASSIGN TO CDROUTPT
               ORGANIZATION IS INDEXED
               ACCESS MODE IS DYNAMIC
               RECORD KEY IS CDR-SEQ-NUM
               ALTERNATE RECORD KEY IS CDR-MSISDN
                   WITH DUPLICATES
               FILE STATUS IS WS-CDR-OUT-STATUS.

           SELECT CDR-ERROR-FILE
               ASSIGN TO CDRERROR
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE IS SEQUENTIAL
               FILE STATUS IS WS-CDR-ERR-STATUS.

       DATA DIVISION.
       FILE SECTION.
       FD  CDR-INPUT-FILE
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 200 CHARACTERS.
       01  CDR-INPUT-RECORD            PIC X(200).

       FD  CDR-OUTPUT-FILE
           RECORD CONTAINS 200 CHARACTERS.
       01  CDR-OUTPUT-RECORD.
           COPY CDRRECRD.

       FD  CDR-ERROR-FILE
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 250 CHARACTERS.
       01  CDR-ERROR-RECORD            PIC X(250).

       WORKING-STORAGE SECTION.
           COPY WRKSTORE.

       01  WS-CDR-IN-STATUS            PIC X(2).
       01  WS-CDR-OUT-STATUS           PIC X(2).
       01  WS-CDR-ERR-STATUS           PIC X(2).
       01  WS-CDR-WORK.
           COPY CDRRECRD.
       01  WS-ERR-DETAIL               PIC X(250).
       01  WS-BATCH-ID                 PIC X(8).
       01  WS-EXPECTED-TYPE            PIC X(2).

       PROCEDURE DIVISION.
       MAIN-CONTROL.
           PERFORM INITIALIZE-PROGRAM
           PERFORM PROCESS-CDR-RECORDS UNTIL WS-END-OF-FILE
           PERFORM TERMINATE-PROGRAM
           STOP RUN.

       INITIALIZE-PROGRAM.
           MOVE 'TELCDR01'      TO WS-PROGRAM-ID
           MOVE 'N'             TO WS-END-OF-FILE-FLAG
           MOVE ZERO            TO WS-RECORDS-READ
                                   WS-RECORDS-WRITTEN
                                   WS-RECORDS-SKIPPED
                                   WS-RECORDS-ERRORED
           OPEN INPUT  CDR-INPUT-FILE
           OPEN I-O    CDR-OUTPUT-FILE
           OPEN OUTPUT CDR-ERROR-FILE
           IF NOT WS-FS-OK
               DISPLAY 'TELCDR01: FILE OPEN ERROR - STATUS='
                       WS-CDR-IN-STATUS
               MOVE 16 TO RETURN-CODE
               STOP RUN
           END-IF
           ACCEPT WS-BATCH-ID FROM ENVIRONMENT 'BATCH_ID'
           IF WS-BATCH-ID = SPACES
               MOVE 'DEFBATCH' TO WS-BATCH-ID
           END-IF
           DISPLAY 'TELCDR01: STARTING CDR LOAD - BATCH ' WS-BATCH-ID.

       PROCESS-CDR-RECORDS.
           READ CDR-INPUT-FILE INTO WS-CDR-WORK
           IF WS-FS-EOF
               SET WS-END-OF-FILE TO TRUE
           ELSE IF WS-FS-OK
               ADD 1              TO WS-RECORDS-READ
               MOVE WS-BATCH-ID   TO CDR-BATCH-ID OF WS-CDR-WORK
               PERFORM VALIDATE-CDR-RECORD
           ELSE
               DISPLAY 'TELCDR01: READ ERROR ' WS-CDR-IN-STATUS
               ADD 1 TO WS-RECORDS-ERRORED
               MOVE 8 TO RETURN-CODE
           END-IF.

      *----------------------------------------------------------------*
      * VALIDATE-CDR-RECORD                                            *
      * ANTI-PATTERN: PARAGRAPH FALL-THROUGH                          *
      *   Missing EXIT at INVALID-CDR label. When validation fails,   *
      *   execution continues into WRITE-CDR-RECORD below.            *
      *   This means INVALID CDRs GET WRITTEN to the output file.     *
      *   The error file write also happens AND the output write       *
      *   happens - double processing. Bug present since 1997.        *
      *----------------------------------------------------------------*
       VALIDATE-CDR-RECORD.
           IF CDR-MSISDN OF WS-CDR-WORK = SPACES
               MOVE 'E'         TO CDR-RATED-FLAG OF WS-CDR-WORK
               ADD 1            TO WS-RECORDS-ERRORED
               PERFORM WRITE-ERROR-RECORD
               GO TO INVALID-CDR
           END-IF
           IF NOT CDR-TYPE-VOICE AND NOT CDR-TYPE-DATA
                                AND NOT CDR-TYPE-SMS
                                AND NOT CDR-TYPE-ROAM-VOICE
                                AND NOT CDR-TYPE-ROAM-DATA
                                AND NOT CDR-TYPE-INTL
               MOVE 'E'         TO CDR-RATED-FLAG OF WS-CDR-WORK
               ADD 1            TO WS-RECORDS-ERRORED
               PERFORM WRITE-ERROR-RECORD
               GO TO INVALID-CDR
           END-IF
           IF CDR-START-DATE OF WS-CDR-WORK = ZEROS
               MOVE 'E'         TO CDR-RATED-FLAG OF WS-CDR-WORK
               ADD 1            TO WS-RECORDS-ERRORED
               PERFORM WRITE-ERROR-RECORD
               GO TO INVALID-CDR
           END-IF
           SET CDR-UNRATED      TO TRUE
           PERFORM WRITE-CDR-RECORD.

      *----------------------------------------------------------------*
      * INVALID-CDR - FALL-THROUGH TARGET                             *
      * NOTE: There is NO EXIT statement here. Program counter        *
      * continues to WRITE-CDR-RECORD. This is the anti-pattern.     *
      *----------------------------------------------------------------*
       INVALID-CDR.
      *   *** MISSING: EXIT ***
      *   *** Control falls through to WRITE-CDR-RECORD ***

       WRITE-CDR-RECORD.
           MOVE WS-CDR-WORK    TO CDR-OUTPUT-RECORD
           WRITE CDR-OUTPUT-RECORD
           EVALUATE WS-CDR-OUT-STATUS
               WHEN '00'
                   ADD 1 TO WS-RECORDS-WRITTEN
               WHEN '22'
                   DISPLAY 'TELCDR01: DUPLICATE CDR ' CDR-SEQ-NUM
                   ADD 1 TO WS-RECORDS-SKIPPED
               WHEN OTHER
                   DISPLAY 'TELCDR01: WRITE ERROR ' WS-CDR-OUT-STATUS
                   ADD 1 TO WS-RECORDS-ERRORED
                   MOVE 8 TO RETURN-CODE
           END-EVALUATE.

       WRITE-ERROR-RECORD.
           STRING CDR-MSISDN OF WS-CDR-WORK DELIMITED SIZE
                  ' TYPE:'     DELIMITED SIZE
                  CDR-TYPE-CODE OF WS-CDR-WORK DELIMITED SIZE
                  ' ERR:VALIDATION-FAILED' DELIMITED SIZE
               INTO WS-ERR-DETAIL
           WRITE CDR-ERROR-RECORD FROM WS-ERR-DETAIL.

       TERMINATE-PROGRAM.
           CLOSE CDR-INPUT-FILE CDR-OUTPUT-FILE CDR-ERROR-FILE
           DISPLAY 'TELCDR01: READ='    WS-RECORDS-READ
           DISPLAY 'TELCDR01: WRITTEN=' WS-RECORDS-WRITTEN
           DISPLAY 'TELCDR01: ERRORS='  WS-RECORDS-ERRORED
           DISPLAY 'TELCDR01: SKIPPED=' WS-RECORDS-SKIPPED
           IF WS-RECORDS-ERRORED > ZEROS
               MOVE 4 TO RETURN-CODE
           END-IF.
