***********************************************************************
* MODULE:  TELPKDEC                                                   *
* PURPOSE: PACKED DECIMAL TO DISPLAY CONVERTER / BILL ID GENERATOR   *
*          CALLED FROM TELBIL01 (COBOL) VIA DYNAMIC CALL             *
*          LINKAGE CONVENTION: STANDARD OS LINKAGE (BALR/USING)      *
*                                                                     *
* PARAMETERS (PASSED VIA COBOL CALL):                                *
*   PARM1 = S9(15) COMP-3 INPUT NUMBER (8 BYTES PACKED)             *
*   PARM2 = X(8)   OUTPUT CHARACTER BILL ID                          *
*                                                                     *
* REGISTER USAGE:                                                     *
*   R0  = WORK                                                        *
*   R1  = PARAMETER LIST POINTER (ON ENTRY)                          *
*   R2  = ADDR(PARM1)                                                 *
*   R3  = ADDR(PARM2)                                                 *
*   R13 = SAVE AREA                                                   *
*   R14 = RETURN ADDRESS                                              *
*   R15 = BASE REGISTER / RETURN CODE                                 *
***********************************************************************
TELPKDEC CSECT
TELPKDEC AMODE 31
TELPKDEC RMODE ANY
*
         SAVE  (14,12),,TELPKDEC_&SYSDATE._&SYSTIME
         BALR  R15,0
         USING *,R15
         LA    R13,SAVEAREA
*
* ESTABLISH ADDRESSABILITY
*
         DROP  R15
         BALR  R12,0
         USING *,R12
*
* LOAD PARAMETER ADDRESSES
*
         L     R2,0(,R1)          R2 -> PARM1 (PACKED INPUT)
         L     R3,4(,R1)          R3 -> PARM2 (CHAR OUTPUT)
*
* CONVERT PACKED DECIMAL TO DISPLAY
*
         UNPK  WORKAREA(17),0(9,R2)    UNPACK 8 BYTES PACKED TO DISPLAY
         OI    WORKAREA+16,X'F0'       FIX LAST NIBBLE (SIGN)
*
* EXTRACT RIGHTMOST 8 DIGITS AS BILL ID
*
         MVC   0(8,R3),WORKAREA+9     MOVE LAST 8 DIGITS TO OUTPUT
*
* VERIFY OUTPUT IS PRINTABLE - REPLACE LEADING ZEROS WITH SPACE
*
         LA    R0,0                    ZERO = NO SPACES YET
ZEROLP   DS    0H
         CLI   0(R3),C'0'             IS THIS CHARACTER '0'?
         BNE   ENDZEROLP              IF NOT, STOP REPLACING
         MVI   0(R3),C' '             REPLACE WITH SPACE
         LA    R3,1(,R3)              ADVANCE POINTER
         LA    R0,1(,R0)              INCREMENT SPACE COUNT
         C     R0,=F'7'               KEEP AT LEAST 1 DIGIT
         BL    ZEROLP                 LOOP IF NOT AT LIMIT
ENDZEROLP DS   0H
*
* RETURN TO CALLER
*
         SR    R15,R15                RETURN CODE = 0
         RETURN (14,12),RC=(15)
*
* CONSTANTS AND WORK AREAS
*
SAVEAREA DS    18F                    REGISTER SAVE AREA
WORKAREA DS    CL17                   UNPACKED WORK AREA
*
* REGISTER EQUATES
*
R0       EQU   0
R1       EQU   1
R2       EQU   2
R3       EQU   3
R4       EQU   4
R12      EQU   12
R13      EQU   13
R14      EQU   14
R15      EQU   15
*
         END   TELPKDEC
