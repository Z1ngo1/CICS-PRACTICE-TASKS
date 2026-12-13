      *----------------------------------------------------------------*
      * ATMTASK3 - ATM ACCOUNT INQUIRY & BALANCE UPDATE                *
      *                                                                *
      * PURPOSE:                                                       *
      * PSEUDOCONVERSATIONAL CICS PROGRAM FOR ATM ACCOUNT MANAGEMENT   *
      * READS CUSTOMER ACCOUNTS FROM VSAM KSDS AND PROCESSES DEPOSIT,  *
      * WITHDRAW AND INQUIRY OPERATIONS WITH BALANCE UPDATES           *
      *                                                                *
      * BUSINESS LOGIC:                                                *
      * PHASE 0 (ACCOUNT LOOKUP):                                      *
      *   FIRST ENTRY / CLEAR -> BLANK SCREEN, ACTION/AMOUNT PROTECTED *
      *   ENTER -> READ ACCOUNT FROM VSAM KSDS BY ACCOUNT NUMBER       *
      *     CLOSED ('C') / NOT FOUND -> ERROR MESSAGE, STAY IN PHASE 0 *
      *     ACTIVE ('A') / FROZEN ('F') -> SHOW ACCOUNT, UNLOCK INPUT  *
      * PHASE 1 (ACTION EXECUTION):                                    *
      *   NEW ACCOUNT NUMBER ENTERED -> RUN NEW ACCOUNT LOOKUP         *
      *   ACTION 1 (DEPOSIT)  -> ADD AMOUNT, UPDATE BALANCE AND DATE   *
      *   ACTION 2 (WITHDRAW) -> SUBTRACT AMOUNT WITH MIN CHECK:       *
      *     SAVINGS  ('S') -> MINIMUM BALANCE IS $100.00               *
      *     CHECKING ('C') -> MINIMUM BALANCE IS $0.00                 *
      *   ACTION 3 (INQUIRY)  -> SHOW CURRENT BALANCE (NO UPDATE)      *
      *   FROZEN ('F') -> ONLY INQUIRY ALLOWED, TXNS BLOCKED           *
      *   PF3   -> DISPLAY EXIT MESSAGE AND RETURN WITHOUT TRANSID     *
      *   OTHER -> DISPLAY INVALID KEY WARNING                         *
      *                                                                *
      * AUTHOR: STANISLAV                                              *
      * DATE:   2026/03/01                                             *
      *                                                                *
      * CICS RESOURCES:                                                *
      * TRANSID:    ATM3                                               *
      * PROGRAM:    ATMTASK3                                           *
      * MAPSET:     JOB3SET (COPY)                                     *
      * MAP:        JOB3MAP                                            *
      * FILE (FCT): ATMTASK3                                           *
      * VSAM(KSDS): Z73460.TASK3.CICS.BANK.ACCT                        *
      * COPYBOOK:   ATMTASK3 - ACCOUNT-RECORD (100 BYTES)              *
      *----------------------------------------------------------------*

       IDENTIFICATION DIVISION.
       PROGRAM-ID. ATMTASK3.
       ENVIRONMENT DIVISION.
       DATA DIVISION.
       WORKING-STORAGE SECTION.

      * COMMAREA LAYOUT
       01 WS-COMMAREA.
          05 WS-COMM-ACCT-NUMBER PIC X(10).
          05 WS-COMM-PHASE       PIC X(1).
             88 PHASE-LOOKUP VALUE '0'.
             88 PHASE-ACTION VALUE '1'.

      * CICS / BMS COPYBOOKS / VSAM COPYBOOK
           COPY DFHAID.
           COPY DFHBMSCA.
           COPY JOB3SET.
           COPY ATMTASK3.

      * WORKING VARIABLES
       01 WS-WORK-FIELDS.
          05 WS-ACCT-LEN        PIC S9(4) COMP VALUE +100.
          05 WS-NEW-BALANCE     PIC S9(11)V99 COMP-3.
          05 WS-AMOUNT-NUM      PIC S9(11)V99.
          05 WS-AMOUNT-STR      PIC X(13).
          05 WS-BALANCE-EDIT    PIC $$,$$$,$$$,$$9.99.
          05 WS-BALANCE-DISPLAY PIC X(18).

       01 WS-DATE-TIME.
          05 WS-ABSTIME      PIC S9(15) COMP-3.
          05 WS-CURRENT-DATE PIC 9(8).

      * FLAGS
       01 WS-ERROR-FLAG PIC X(1) VALUE 'N'.
          88 ERROR-FOUND VALUE 'Y'.
          88 NO-ERROR    VALUE 'N'.

      * RESP/RESP2 CODES RETURNED BY EXEC CICS COMMANDS
       01 WS-RESP-CODES.
          05 WS-RESP  PIC S9(8) COMP.
          05 WS-RESP2 PIC S9(8) COMP.

       LINKAGE SECTION.

       01 DFHCOMMAREA PIC X(11).

      *----------------------------------------------------------------*
      * MAINLINE. ROUTES BASED ON EIBCALEN / EIBAID:                   *
      * FIRST CHECK EIBCALEN -> IF > 0, RESTORE COMMAREA               *
      * ELSE INITIALIZE COMMAREA                                       *
      * FIRST ENTRY / CLEAR -> BLANK MAP AND RESET COMMAREA            *
      * PF3   -> 'END OF PROGRAM' MESSAGE, RETURN WITHOUT TRANSID      *
      * ENTER -> ROUTE TO LOOKUP (PHASE 0 / NEW ACCT) OR ACTION        *
      * OTHER -> INVALID KEY WARNING MESSAGE                           *
      *----------------------------------------------------------------*
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           IF EIBCALEN > ZERO
              MOVE DFHCOMMAREA TO WS-COMMAREA
           ELSE
              MOVE SPACES TO WS-COMMAREA
           END-IF

           EVALUATE TRUE
               WHEN EIBCALEN = ZERO
                 MOVE LOW-VALUES TO JOB3MAPO
                 MOVE -1 TO ACCNBRL
                 PERFORM INIT-SCREEN
               WHEN EIBAID = DFHCLEAR
                 MOVE LOW-VALUES TO JOB3MAPO
                 MOVE -1 TO ACCNBRL
                 MOVE SPACES TO WS-COMMAREA
                 PERFORM INIT-SCREEN
               WHEN EIBAID = DFHPF3
                 MOVE LOW-VALUES TO JOB3MAPO
                 MOVE 'END OF PROGRAM. PRESS CLEAR' TO MSGO
                 MOVE -1 TO ACCNBRL
                 PERFORM INIT-SCREEN
                 EXEC CICS
                   RETURN
                 END-EXEC
               WHEN EIBAID = DFHENTER
                 SET NO-ERROR TO TRUE
                 PERFORM RECEIVE-MAP
                 IF PHASE-ACTION
                    IF ACCNBRL > ZERO AND
                        ACCNBRI NOT = WS-COMM-ACCT-NUMBER
                       PERFORM PROCESS-ACCOUNT-LOOKUP
                    ELSE
                       PERFORM PROCESS-ACTION
                    END-IF
                 ELSE
                    PERFORM PROCESS-ACCOUNT-LOOKUP
                 END-IF
               WHEN OTHER
                 MOVE LOW-VALUES TO JOB3MAPO
                 MOVE DFHYELLO TO MSGC
                 MOVE 'INVALID KEY - PRESS ENTER OR F3' TO MSGO
                 MOVE -1 TO ACCNBRL
                 PERFORM SEND-DATAONLY
           END-EVALUATE

           EXEC CICS RETURN
             TRANSID('ATM3')
             COMMAREA(WS-COMMAREA)
             LENGTH(11)
           END-EXEC.

      *----------------------------------------------------------------*
      * PHASE 0: VALIDATE ACCOUNT NUMBER AND READ VSAM KSDS FILE       *
      * HANDLES NORMAL, NOTFND, NOTOPEN, DISABLED AND OTHER ERRORS     *
      *----------------------------------------------------------------*
       PROCESS-ACCOUNT-LOOKUP.
           SET PHASE-LOOKUP TO TRUE

           IF ACCNBRL = ZERO OR ACCNBRI = SPACES
              MOVE LOW-VALUES TO JOB3MAPO
              MOVE DFHRED TO MSGC
              MOVE 'ERROR: ACCOUNT NUMBER IS REQUIRED' TO MSGO
              MOVE -1 TO ACCNBRL
              PERFORM INIT-SCREEN
              EXIT PARAGRAPH
           END-IF

           MOVE SPACES TO ACCHLDRO
           MOVE SPACES TO ACCTYPEO
           MOVE SPACES TO ACCSTATO
           MOVE SPACES TO CURBALO
           MOVE SPACES TO AMOUNTO
           MOVE SPACES TO ACTIONO
           MOVE SPACES TO MSGO
           MOVE ACCNBRI TO WS-COMM-ACCT-NUMBER
           MOVE LENGTH OF ACCOUNT-RECORD TO WS-ACCT-LEN

           EXEC CICS READ
             FILE('ATMTASK3')
             INTO(ACCOUNT-RECORD)
             RIDFLD(WS-COMM-ACCT-NUMBER)
             LENGTH(WS-ACCT-LEN)
             RESP(WS-RESP)
             RESP2(WS-RESP2)
           END-EXEC
           EVALUATE WS-RESP
               WHEN DFHRESP(NORMAL)
                 PERFORM DISPLAY-ACCOUNT
               WHEN DFHRESP(NOTFND)
                 MOVE LOW-VALUES TO JOB3MAPO
                 MOVE DFHRED TO MSGC
                 MOVE 'ERROR: ACCOUNT NOT FOUND' TO MSGO
                 MOVE -1 TO ACCNBRL
                 PERFORM INIT-SCREEN
               WHEN DFHRESP(NOTOPEN)
                 MOVE LOW-VALUES TO JOB3MAPO
                 MOVE DFHRED TO MSGC
                 MOVE 'ERROR: FILE IS CLOSED' TO MSGO
                 MOVE -1 TO ACCNBRL
                 PERFORM INIT-SCREEN
               WHEN DFHRESP(DISABLED)
                 MOVE LOW-VALUES TO JOB3MAPO
                 MOVE DFHRED TO MSGC
                 MOVE 'ERROR: FILE IS DISABLED' TO MSGO
                 MOVE -1 TO ACCNBRL
                 PERFORM INIT-SCREEN
               WHEN OTHER
                 MOVE LOW-VALUES TO JOB3MAPO
                 MOVE DFHRED TO MSGC
                 MOVE 'VSAM ERROR' TO MSGO
                 MOVE -1 TO ACCNBRL
                 PERFORM INIT-SCREEN
           END-EVALUATE.

      *----------------------------------------------------------------*
      * REJECT CLOSED ACCOUNTS ('C'). OTHERWISE SHOW ACCOUNT DETAILS,  *
      * UNLOCK ACTION/AMOUNT FIELDS AND SWITCH TO PHASE 1              *
      *----------------------------------------------------------------*
       DISPLAY-ACCOUNT.
           IF ACCT-STATUS = 'C'
              MOVE LOW-VALUES TO JOB3MAPO
              MOVE DFHRED TO MSGC
              MOVE 'ERROR: ACCOUNT IS CLOSED' TO MSGO
              MOVE -1 TO ACCNBRL
              PERFORM INIT-SCREEN
              EXIT PARAGRAPH
           END-IF

           MOVE ACCT-HOLDER-NAME TO ACCHLDRO
           MOVE ACCT-TYPE TO ACCTYPEO
           MOVE ACCT-STATUS TO ACCSTATO
           PERFORM FORMAT-BALANCE
           MOVE DFHYELLO TO MSGC
           MOVE 'ENTER ACTION' TO MSGO
           MOVE DFHBMUNP TO ACTIONA
           MOVE DFHBMUNP TO AMOUNTA
           MOVE -1 TO ACTIONL
           SET PHASE-ACTION TO TRUE
           PERFORM INIT-SCREEN.

      *----------------------------------------------------------------*
      * PHASE 1: VALIDATE INPUT AND READ RECORD WITH UPDATE LOCK       *
      * HANDLES NORMAL, NOTFND, NOTOPEN, DISABLED AND OTHER ERRORS     *
      *----------------------------------------------------------------*
       PROCESS-ACTION.
           PERFORM VALIDATE-ACTION

           IF ERROR-FOUND
              EXIT PARAGRAPH
           END-IF

           MOVE LENGTH OF ACCOUNT-RECORD TO WS-ACCT-LEN

           EXEC CICS READ
             FILE('ATMTASK3')
             INTO(ACCOUNT-RECORD)
             RIDFLD(WS-COMM-ACCT-NUMBER)
             LENGTH(WS-ACCT-LEN)
             UPDATE
             RESP(WS-RESP)
             RESP2(WS-RESP2)
           END-EXEC
           EVALUATE WS-RESP
               WHEN DFHRESP(NORMAL)
                 PERFORM EXECUTE-ACTION
               WHEN DFHRESP(NOTFND)
                 MOVE LOW-VALUES TO JOB3MAPO
                 MOVE DFHRED TO MSGC
                 MOVE 'ERROR: ACCOUNT NOT FOUND' TO MSGO
                 MOVE -1 TO ACCNBRL
                 SET PHASE-LOOKUP TO TRUE
                 PERFORM INIT-SCREEN
               WHEN DFHRESP(NOTOPEN)
                 MOVE LOW-VALUES TO JOB3MAPO
                 MOVE DFHRED TO MSGC
                 MOVE 'ERROR: FILE IS CLOSED' TO MSGO
                 MOVE -1 TO ACCNBRL
                 SET PHASE-LOOKUP TO TRUE
                 PERFORM INIT-SCREEN
               WHEN DFHRESP(DISABLED)
                 MOVE LOW-VALUES TO JOB3MAPO
                 MOVE DFHRED TO MSGC
                 MOVE 'ERROR: FILE IS DISABLED' TO MSGO
                 MOVE -1 TO ACCNBRL
                 SET PHASE-LOOKUP TO TRUE
                 PERFORM INIT-SCREEN
               WHEN OTHER
                 MOVE LOW-VALUES TO JOB3MAPO
                 MOVE DFHRED TO MSGC
                 MOVE 'VSAM ERROR' TO MSGO
                 MOVE -1 TO ACCNBRL
                 SET PHASE-LOOKUP TO TRUE
                 PERFORM INIT-SCREEN
           END-EVALUATE.

      *----------------------------------------------------------------*
      * VALIDATE ACTION (1/2/3) AND AMOUNT (FOR DEPOSIT / WITHDRAW)    *
      * CLEAN LOW-VALUES, CHECK TEST-NUMVAL, NUMVAL SIZE AND > ZERO    *
      *----------------------------------------------------------------*
       VALIDATE-ACTION.
           IF ACTIONL = ZERO OR ACTIONI = SPACES OR ACTIONI = LOW-VALUES
              MOVE LOW-VALUES TO JOB3MAPO
              MOVE DFHRED TO MSGC
              MOVE 'ERROR: ACTION IS REQUIRED (1/2/3)' TO MSGO
              MOVE -1 TO ACTIONL
              SET ERROR-FOUND TO TRUE
              PERFORM SEND-DATAONLY
              EXIT PARAGRAPH
           END-IF

           IF ACTIONI NOT NUMERIC
              MOVE LOW-VALUES TO JOB3MAPO
              MOVE SPACES TO ACTIONO
              MOVE DFHRED TO MSGC
              MOVE 'ERROR: ACTION MUST BE NUMERIC' TO MSGO
              MOVE -1 TO ACTIONL
              SET ERROR-FOUND TO TRUE
              PERFORM SEND-DATAONLY
              EXIT PARAGRAPH
           END-IF

           IF ACTIONI NOT = '1' AND
              ACTIONI NOT = '2' AND
              ACTIONI NOT = '3'
              MOVE LOW-VALUES TO JOB3MAPO
              MOVE SPACES TO ACTIONO
              MOVE DFHRED TO MSGC
              MOVE 'ERROR: INVALID ACTION' TO MSGO
              MOVE -1 TO ACTIONL
              SET ERROR-FOUND TO TRUE
              PERFORM SEND-DATAONLY
              EXIT PARAGRAPH
           END-IF

           IF ACTIONI = '1' OR ACTIONI = '2'
              IF AMOUNTL = ZERO OR AMOUNTI = SPACES
                OR AMOUNTI = LOW-VALUES
                 MOVE LOW-VALUES TO JOB3MAPO
                 MOVE DFHRED TO MSGC
                 MOVE 'ERROR: AMOUNT IS REQUIRED' TO MSGO
                 MOVE -1 TO AMOUNTL
                 SET ERROR-FOUND TO TRUE
                 PERFORM SEND-DATAONLY
                 EXIT PARAGRAPH
              END-IF

              MOVE AMOUNTI TO WS-AMOUNT-STR
              INSPECT WS-AMOUNT-STR REPLACING ALL LOW-VALUES BY SPACES

              IF FUNCTION TEST-NUMVAL(WS-AMOUNT-STR) NOT = ZERO
                 MOVE LOW-VALUES TO JOB3MAPO
                 MOVE SPACES TO AMOUNTO
                 MOVE DFHRED TO MSGC
                 MOVE 'ERROR: AMOUNT MUST BE NUMERIC' TO MSGO
                 MOVE -1 TO AMOUNTL
                 SET ERROR-FOUND TO TRUE
                 PERFORM SEND-DATAONLY
                 EXIT PARAGRAPH
              END-IF

              COMPUTE WS-AMOUNT-NUM = FUNCTION NUMVAL(WS-AMOUNT-STR)
                 ON SIZE ERROR
                    MOVE LOW-VALUES TO JOB3MAPO
                    MOVE SPACES TO AMOUNTO
                    MOVE DFHRED TO MSGC
                    MOVE 'ERROR: AMOUNT IS TOO LARGE' TO MSGO
                    MOVE -1 TO AMOUNTL
                    SET ERROR-FOUND TO TRUE
                    PERFORM SEND-DATAONLY
                    EXIT PARAGRAPH
              END-COMPUTE

              IF WS-AMOUNT-NUM <= ZERO
                 MOVE LOW-VALUES TO JOB3MAPO
                 MOVE SPACES TO AMOUNTO
                 MOVE DFHRED TO MSGC
                 MOVE 'ERROR: AMOUNT MUST BE GREATER THAN ZERO' TO MSGO
                 MOVE -1 TO AMOUNTL
                 SET ERROR-FOUND TO TRUE
                 PERFORM SEND-DATAONLY
                 EXIT PARAGRAPH
              END-IF
           END-IF.

      *----------------------------------------------------------------*
      * POPULATE ACCOUNT INFO ON MAP AND ROUTE TO SELECTED OPERATION   *
      *----------------------------------------------------------------*
       EXECUTE-ACTION.
           MOVE ACCT-HOLDER-NAME TO ACCHLDRO
           MOVE ACCT-TYPE TO ACCTYPEO
           MOVE ACCT-STATUS TO ACCSTATO
           EVALUATE ACTIONI
               WHEN '1'
                 PERFORM DO-DEPOSIT
               WHEN '2'
                 PERFORM DO-WITHDRAW
               WHEN '3'
                 PERFORM DO-INQUIRY
           END-EVALUATE.

      *----------------------------------------------------------------*
      * CHECK STATUS, ADD AMOUNT WITH OVERFLOW GUARD, UPDATE TXN DATE  *
      * AND REWRITE RECORD TO VSAM                                     *
      *----------------------------------------------------------------*
       DO-DEPOSIT.
           PERFORM CHECK-TXN-STATUS

           IF ERROR-FOUND
              EXIT PARAGRAPH
           END-IF

           COMPUTE WS-NEW-BALANCE = ACCT-BALANCE + WS-AMOUNT-NUM
              ON SIZE ERROR
                 PERFORM UNLOCK-RECORD
                 MOVE LOW-VALUES TO JOB3MAPO
                 MOVE SPACES TO AMOUNTO
                 MOVE DFHRED TO MSGC
                 MOVE 'ERROR: BALANCE OVERFLOW' TO MSGO
                 MOVE -1 TO AMOUNTL
                 PERFORM SEND-DATAONLY
                 EXIT PARAGRAPH
           END-COMPUTE

           MOVE WS-NEW-BALANCE TO ACCT-BALANCE
           PERFORM UPDATE-TXN-DATE
           PERFORM REWRITE-RECORD

           IF NO-ERROR
              PERFORM SHOW-TXN-SUCCESS
           END-IF

           MOVE -1 TO ACTIONL
           PERFORM SEND-DATAONLY.

      *----------------------------------------------------------------*
      * CHECK STATUS, SUBTRACT AMOUNT AND ENFORCE MIN BALANCE RULES:   *
      * SAVINGS ('S') >= $100.00, CHECKING ('C') >= $0.00              *
      * REJECTS INVALID ACCOUNT TYPES BEFORE REWRITE                   *
      *----------------------------------------------------------------*
       DO-WITHDRAW.
           PERFORM CHECK-TXN-STATUS

           IF ERROR-FOUND
              EXIT PARAGRAPH
           END-IF

           COMPUTE WS-NEW-BALANCE = ACCT-BALANCE - WS-AMOUNT-NUM
           EVALUATE TRUE
               WHEN ACCT-TYPE = 'S' AND WS-NEW-BALANCE < 100.00
                 PERFORM UNLOCK-RECORD
                 MOVE LOW-VALUES TO JOB3MAPO
                 MOVE SPACES TO AMOUNTO
                 MOVE DFHRED TO MSGC
                 MOVE 'ERROR: MINIMUM BALANCE FOR SAVINGS IS 100.00'
                      TO MSGO
                 MOVE -1 TO AMOUNTL
                 PERFORM SEND-DATAONLY
               WHEN ACCT-TYPE = 'C' AND WS-NEW-BALANCE < 0.00
                 PERFORM UNLOCK-RECORD
                 MOVE LOW-VALUES TO JOB3MAPO
                 MOVE SPACES TO AMOUNTO
                 MOVE DFHRED TO MSGC
                 MOVE 'ERROR: INSUFFICIENT FUNDS' TO MSGO
                 MOVE -1 TO AMOUNTL
                 PERFORM SEND-DATAONLY
               WHEN ACCT-TYPE NOT = 'S' AND ACCT-TYPE NOT = 'C'
                 PERFORM UNLOCK-RECORD
                 MOVE LOW-VALUES TO JOB3MAPO
                 MOVE DFHRED TO MSGC
                 MOVE 'ERROR: INVALID ACCOUNT TYPE' TO MSGO
                 MOVE -1 TO ACCNBRL
                 SET PHASE-LOOKUP TO TRUE
                 PERFORM INIT-SCREEN
               WHEN OTHER
                 MOVE WS-NEW-BALANCE TO ACCT-BALANCE
                 PERFORM UPDATE-TXN-DATE
                 PERFORM REWRITE-RECORD
                 IF NO-ERROR
                    PERFORM SHOW-TXN-SUCCESS
                 END-IF
                 MOVE -1 TO ACTIONL
                 PERFORM SEND-DATAONLY
           END-EVALUATE.

      *----------------------------------------------------------------*
      * RELEASE UPDATE LOCK AND SHOW CURRENT BALANCE WITHOUT CHANGES   *
      * BLOCKS ACCESS IF ACCOUNT WAS CLOSED SINCE LOOKUP               *
      *----------------------------------------------------------------*
       DO-INQUIRY.
           PERFORM UNLOCK-RECORD

           IF ACCT-STATUS = 'C'
              MOVE DFHRED TO MSGC
              MOVE 'ERROR: ACCOUNT IS CLOSED' TO MSGO
              SET PHASE-LOOKUP TO TRUE
              PERFORM LOCK-ACTION-FIELDS
           ELSE
              MOVE SPACES TO AMOUNTO
              MOVE SPACES TO ACTIONO
              PERFORM FORMAT-BALANCE
              MOVE DFHGREEN TO MSGC
              MOVE 'INQUIRY COMPLETED SUCCESSFULLY' TO MSGO
              MOVE -1 TO ACTIONL
           END-IF

           PERFORM SEND-DATAONLY.

      *----------------------------------------------------------------*
      * GET CURRENT SYSTEM DATE VIA ASKTIME / FORMATTIME (YYYYMMDD)    *
      * FALLS BACK TO ZEROS IF FORMATTIME RESP IS NOT NORMAL           *
      *----------------------------------------------------------------*
       UPDATE-TXN-DATE.
           EXEC CICS ASKTIME
             ABSTIME(WS-ABSTIME)
           END-EXEC

           EXEC CICS FORMATTIME
             ABSTIME(WS-ABSTIME)
             YYYYMMDD(WS-CURRENT-DATE)
             RESP(WS-RESP)
             RESP2(WS-RESP2)
           END-EXEC
           IF WS-RESP = DFHRESP(NORMAL)
              MOVE WS-CURRENT-DATE TO ACCT-LAST-TXN-DATE
           ELSE
              MOVE ZEROS TO ACCT-LAST-TXN-DATE
           END-IF.

      *----------------------------------------------------------------*
      * REWRITE UPDATED ACCOUNT-RECORD TO VSAM FILE 'ATMTASK3'         *
      * SETS ERROR-FOUND FLAG IF RESP IS NOT NORMAL                    *
      *----------------------------------------------------------------*
       REWRITE-RECORD.
           EXEC CICS REWRITE
             FILE('ATMTASK3')
             FROM(ACCOUNT-RECORD)
             LENGTH(WS-ACCT-LEN)
             RESP(WS-RESP)
             RESP2(WS-RESP2)
           END-EXEC
           IF WS-RESP NOT = DFHRESP(NORMAL)
              MOVE LOW-VALUES TO JOB3MAPO
              MOVE DFHRED TO MSGC
              MOVE 'ERROR: FAILED TO UPDATE RECORD' TO MSGO
              SET ERROR-FOUND TO TRUE
           END-IF.

      *----------------------------------------------------------------*
      * SEND DATA-ONLY UPDATE WITH CURSOR AND FREEKB                   *
      * ABENDS WITH 'SNDD' ON NON-NORMAL RESP                          *
      *----------------------------------------------------------------*
       SEND-DATAONLY.
           EXEC CICS SEND
             MAP('JOB3MAP')
             MAPSET('JOB3SET')
             FROM(JOB3MAPO)
             DATAONLY
             CURSOR
             FREEKB
             RESP(WS-RESP)
             RESP2(WS-RESP2)
           END-EXEC
           EVALUATE WS-RESP
               WHEN DFHRESP(NORMAL)
                 CONTINUE
               WHEN OTHER
                 EXEC CICS ABEND
                   ABCODE('SNDD')
                 END-EXEC
           END-EVALUATE.

      *----------------------------------------------------------------*
      * SEND FULL MAP WITH ERASE, CURSOR AND FREEKB                    *
      * ABENDS WITH 'SEND' ON NON-NORMAL RESP                          *
      *----------------------------------------------------------------*
       INIT-SCREEN.
           EXEC CICS SEND
             MAP('JOB3MAP')
             MAPSET('JOB3SET')
             FROM(JOB3MAPO)
             ERASE
             FREEKB
             CURSOR
             RESP(WS-RESP)
             RESP2(WS-RESP2)
           END-EXEC
           EVALUATE WS-RESP
               WHEN DFHRESP(NORMAL)
                 CONTINUE
               WHEN OTHER
                 EXEC CICS ABEND
                   ABCODE('SEND')
                 END-EXEC
           END-EVALUATE.

      *----------------------------------------------------------------*
      * RECEIVE BMS MAP INTO JOB3MAPI                                  *
      * ALLOWS NORMAL AND MAPFAIL; ABENDS WITH 'RCVE' ON OTHER         *
      *----------------------------------------------------------------*
       RECEIVE-MAP.
           MOVE LOW-VALUES TO JOB3MAPI

           EXEC CICS RECEIVE
             MAP('JOB3MAP')
             MAPSET('JOB3SET')
             INTO(JOB3MAPI)
             RESP(WS-RESP)
             RESP2(WS-RESP2)
           END-EXEC
           EVALUATE WS-RESP
               WHEN DFHRESP(NORMAL)
                 CONTINUE
               WHEN DFHRESP(MAPFAIL)
                 CONTINUE
               WHEN OTHER
                 EXEC CICS ABEND
                   ABCODE('RCVE')
                 END-EXEC
           END-EVALUATE.

      *----------------------------------------------------------------*
      * RELEASE VSAM RECORD LOCK HELD BY READ UPDATE                   *
      * ABENDS WITH 'UNLK' ON NON-NORMAL RESP                          *
      *----------------------------------------------------------------*
       UNLOCK-RECORD.
           EXEC CICS UNLOCK
             FILE('ATMTASK3')
             RESP(WS-RESP)
             RESP2(WS-RESP2)
           END-EXEC
           EVALUATE WS-RESP
               WHEN DFHRESP(NORMAL)
                 CONTINUE
               WHEN OTHER
                 EXEC CICS ABEND
                   ABCODE('UNLK')
                 END-EXEC
           END-EVALUATE.

      *----------------------------------------------------------------*
      * CLEAR INPUT FIELDS, PROTECT ACTION/AMOUNT AND SET CURSOR       *
      *----------------------------------------------------------------*
       LOCK-ACTION-FIELDS.
           MOVE SPACES TO ACCNBRO
           MOVE SPACES TO ACTIONO
           MOVE SPACES TO AMOUNTO
           MOVE DFHBMPRO TO ACTIONA
           MOVE DFHBMPRO TO AMOUNTA
           MOVE -1 TO ACCNBRL.

      *----------------------------------------------------------------*
      * FORMAT PACKED BALANCE TO CURRENCY MASK AND TRIM LEADING SPACES *
      *----------------------------------------------------------------*
       FORMAT-BALANCE.
           MOVE ACCT-BALANCE TO WS-BALANCE-EDIT
           MOVE FUNCTION TRIM(WS-BALANCE-EDIT LEADING) TO
                WS-BALANCE-DISPLAY
           MOVE WS-BALANCE-DISPLAY TO CURBALO.

      *----------------------------------------------------------------*
      * SHARED STATUS CHECK FOR DEPOSIT AND WITHDRAW                   *
      * UNLOCKS RECORD AND BLOCKS CLOSED ('C') OR FROZEN ('F') ACCTS   *
      *----------------------------------------------------------------*
       CHECK-TXN-STATUS.
           IF ACCT-STATUS = 'C'
              PERFORM UNLOCK-RECORD
              MOVE DFHRED TO MSGC
              MOVE 'ERROR: ACCOUNT IS CLOSED' TO MSGO
              SET PHASE-LOOKUP TO TRUE
              PERFORM LOCK-ACTION-FIELDS
              SET ERROR-FOUND TO TRUE
              PERFORM SEND-DATAONLY
              EXIT PARAGRAPH
           END-IF

           IF ACCT-STATUS = 'F'
              PERFORM UNLOCK-RECORD
              MOVE SPACES TO ACTIONO
              MOVE SPACES TO AMOUNTO
              MOVE DFHYELLO TO MSGC
              MOVE 'ACCOUNT IS FROZEN - ONLY INQUIRY ALLOWED' TO MSGO
              MOVE -1 TO ACTIONL
              SET ERROR-FOUND TO TRUE
              PERFORM SEND-DATAONLY
              EXIT PARAGRAPH
           END-IF.

      *----------------------------------------------------------------*
      * CLEAR INPUT FIELDS, REFRESH BALANCE AND SHOW SUCCESS MESSAGE   *
      *----------------------------------------------------------------*
       SHOW-TXN-SUCCESS.
           MOVE SPACES TO AMOUNTO
           MOVE SPACES TO ACTIONO
           PERFORM FORMAT-BALANCE
           MOVE DFHGREEN TO MSGC
           MOVE 'TRANSACTION COMPLETED SUCCESSFULLY' TO MSGO.
