      *================================================================*
      * COPYBOOK: CDRRECRD                                             *
      * PURPOSE:  CALL DETAIL RECORD - REDEFINES FOR VOICE/DATA/SMS   *
      *           THIS IS THE COUPLING HOTSPOT - 9 PROGRAMS SHARE IT  *
      * ANTI-PATTERN: REDEFINES ACROSS 3 SUBTYPES - BREAKS REFACTORING*
      *================================================================*
       01  WS-CDR-RECORD.
           05  CDR-SEQ-NUM                 PIC 9(12) COMP.
           05  CDR-MSISDN                  PIC X(15).
           05  CDR-TYPE-CODE               PIC X(2).
               88  CDR-TYPE-VOICE          VALUE 'VO'.
               88  CDR-TYPE-DATA           VALUE 'DA'.
               88  CDR-TYPE-SMS            VALUE 'SM'.
               88  CDR-TYPE-ROAM-VOICE     VALUE 'RV'.
               88  CDR-TYPE-ROAM-DATA      VALUE 'RD'.
               88  CDR-TYPE-INTL           VALUE 'IV'.
           05  CDR-START-DATE              PIC 9(8).
           05  CDR-START-TIME              PIC 9(6).
           05  CDR-NETWORK-ID              PIC X(6).
           05  CDR-SWITCH-ID               PIC X(8).
           05  CDR-DETAIL-AREA             PIC X(60).
           05  CDR-VOICE-DETAIL REDEFINES CDR-DETAIL-AREA.
               10  CDR-CALLED-NUM          PIC X(15).
               10  CDR-DURATION-SECS       PIC 9(6) COMP.
               10  CDR-CALL-TYPE           PIC X(2).
                   88  CDR-CALL-LOCAL      VALUE 'LC'.
                   88  CDR-CALL-LD         VALUE 'LD'.
                   88  CDR-CALL-INTL       VALUE 'IL'.
                   88  CDR-CALL-MOBILE     VALUE 'MO'.
               10  CDR-TERMINATION-CODE    PIC X(2).
               10  CDR-IMEI               PIC X(15).
               10  CDR-CELL-ID             PIC X(8).
               10  FILLER                  PIC X(12).
           05  CDR-DATA-DETAIL REDEFINES CDR-DETAIL-AREA.
               10  CDR-APN-NAME            PIC X(20).
               10  CDR-DATA-VOLUME-UP-KB   PIC 9(10) COMP.
               10  CDR-DATA-VOLUME-DN-KB   PIC 9(10) COMP.
               10  CDR-DURATION-DATA-SECS  PIC 9(6) COMP.
               10  CDR-TECH-TYPE           PIC X(4).
                   88  CDR-TECH-4G         VALUE '4G  '.
                   88  CDR-TECH-5G         VALUE '5G  '.
                   88  CDR-TECH-3G         VALUE '3G  '.
               10  CDR-IP-ADDRESS          PIC X(15).
               10  FILLER                  PIC X(1).
           05  CDR-SMS-DETAIL REDEFINES CDR-DETAIL-AREA.
               10  CDR-DEST-MSISDN         PIC X(15).
               10  CDR-SMS-TYPE            PIC X(2).
                   88  CDR-SMS-MT          VALUE 'MT'.
                   88  CDR-SMS-MO          VALUE 'MO'.
               10  CDR-SMS-STATUS          PIC X(2).
                   88  CDR-SMS-DELIVERED   VALUE 'DL'.
                   88  CDR-SMS-FAILED      VALUE 'FL'.
               10  CDR-SMSC-ID             PIC X(8).
               10  FILLER                  PIC X(33).
           05  CDR-CHARGE-AMOUNT           PIC S9(7)V99 COMP-3.
           05  CDR-TAX-AMOUNT              PIC S9(5)V99 COMP-3.
           05  CDR-DISCOUNT-AMOUNT         PIC S9(5)V99 COMP-3.
           05  CDR-RATED-FLAG              PIC X(1).
               88  CDR-RATED               VALUE 'Y'.
               88  CDR-UNRATED             VALUE 'N'.
               88  CDR-ERROR               VALUE 'E'.
           05  CDR-BATCH-ID                PIC X(8).
           05  CDR-PROCESS-DATE            PIC 9(8).
           05  FILLER                      PIC X(4).
