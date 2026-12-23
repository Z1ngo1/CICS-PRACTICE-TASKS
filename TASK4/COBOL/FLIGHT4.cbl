      *----------------------------------------------------------------*
      * FLIGHT4 - FLIGHT RESERVATION INQUIRY & SEAT UPDATE             *
      *                                                                *
      * PURPOSE:                                                       *
      * PSEUDOCONVERSATIONAL CICS PROGRAM FOR AN AIRLINE RESERVATION   *
      * DESK. LOOKS UP FLIGHTS IN VSAM KSDS AND HANDLES SEAT BOOKING,  *
      * CANCELLATION AND INQUIRY OPERATIONS.                           *
      *                                                                *
      * BUSINESS LOGIC:                                                *
      * PHASE 0 (FLIGHT LOOKUP):                                       *
      *   FIRST ENTRY / CLEAR / PF8 -> BLANK MAP, ACTION/PASS LOCKED   *
      *   ENTER -> READ FLIGHT BY FLIGHT NUMBER FROM VSAM KSDS         *
      *     NOT FOUND / DEPARTED ('D') / CANCELLED ('C') ->            *
      *       DISPLAY ERROR, REMAIN IN PHASE 0                         *
      *     SCHEDULED ('S') -> DISPLAY FLIGHT INFO, UNLOCK INPUT       *
      *       FIELDS AND MOVE TO PHASE 1                               *
      * PHASE 1 (RESERVATION ACTIONS):                                 *
      *   NEW FLIGHT NUMBER ENTERED -> RUN NEW FLIGHT LOOKUP           *
      *   RE-VERIFY FLIGHT STATUS AFTER READ UPDATE                    *
      *   ACTION 1 (BOOK)    -> SUBTRACT PASSENGERS FROM AVAILABLE     *
      *   ACTION 2 (CANCEL)  -> ADD PASSENGERS BACK (UP TO TOTAL)      *
      *   ACTION 3 (INQUIRY) -> REFRESH SEAT COUNTS WITHOUT UPDATE     *
      *   PF8 / CLEAR -> RESET SCREEN AND RETURN TO PHASE 0            *
      *   PF3         -> SHOW EXIT MESSAGE AND END TRANSACTION         *
      *   OTHER       -> SHOW INVALID KEY WARNING                      *
      *                                                                *
      * AUTHOR: STANISLAV                                              *
      * DATE:   2026/03/05                                             *
      *                                                                *
      * CICS RESOURCES:                                                *
      * TRANSID:    FLT4                                               *
      * PROGRAM:    FLIGHT4                                            *
      * MAPSET:     JOB4SET (COPY)                                     *
      * MAP:        JOB4MAP                                            *
      * FILE (FCT): FLIGHT4                                            *
      * VSAM(KSDS): CICS.FLIGHTS.MASTER                                *
      * COPYBOOK:   FLIGHT4 - FLIGHT-RECORD (100 BYTES)                *
      *----------------------------------------------------------------*

       IDENTIFICATION DIVISION.
       PROGRAM-ID. FLIGHT4.
       ENVIRONMENT DIVISION.
       DATA DIVISION.
       WORKING-STORAGE SECTION.

      * COMMAREA LAYOUT
       01 WS-COMMAREA.
          05 WS-COMM-FLT-NUMBER PIC X(6).
          05 WS-PHASE           PIC X(1).

      * CICS / BMS COPYBOOKS / VSAM COPYBOOK
           COPY DFHAID.
           COPY DFHBMSCA.
           COPY JOB4SET.
           COPY FLIGHT4.

      * WORKING VARIABLES
       01 WS-PASS-STR       PIC X(3) VALUE SPACES.
       01 WS-PASS-DISP      PIC ZZ9.
       01 WS-AVAIL-DISP     PIC ZZ9.
       01 WS-FLIGHT-LEN     PIC S9(4) COMP VALUE +100.
       01 WS-FLIGHT-FILE    PIC X(8) VALUE 'FLIGHT4'.
       01 WS-BOOKED         PIC 9(3) VALUE 0.
       01 WS-NUM-PASSENGERS PIC 9(3) VALUE 0.

      * FLAGS
       01 WS-ERROR PIC X(1) VALUE 'N'.
          88 ERROR-FOUND    VALUE 'Y'.
          88 NO-ERROR       VALUE 'N'.

      * RESP/RESP2 CODES RETURNED BY EXEC CICS COMMANDS
       01 WS-RESP-CODES.
          05 WS-RESP  PIC S9(8) COMP.
          05 WS-RESP2 PIC S9(8) COMP.

       LINKAGE SECTION.

       01 DFHCOMMAREA PIC X(7).

      *----------------------------------------------------------------*
      * MAINLINE. ROUTES CONTROL BY EIBCALEN AND EIBAID:               *
      * RESTORES COMMAREA IF EIBCALEN > 0, ELSE CLEARS IT              *
      * FIRST ENTRY / CLEAR / PF8 -> SEND BLANK MAP AND RESET PHASE    *
      * PF3   -> DISPLAY EXIT MESSAGE AND RETURN WITHOUT TRANSID       *
      * ENTER -> LOOKUP NEW FLIGHT OR PROCESS ACTION IN PHASE 1        *
      * OTHER -> SHOW INVALID KEY WARNING                              *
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
                 MOVE LOW-VALUES TO JOB4MAPO
                 MOVE -1 TO FLGHTNUML
                 PERFORM INIT-SCREEN
               WHEN EIBAID = DFHCLEAR
                 MOVE LOW-VALUES TO JOB4MAPO
                 MOVE SPACES TO WS-COMMAREA
                 MOVE -1 TO FLGHTNUML
                 PERFORM INIT-SCREEN
               WHEN EIBAID = DFHPF8
                 MOVE LOW-VALUES TO JOB4MAPO
                 MOVE SPACES TO WS-COMMAREA
                 MOVE -1 TO FLGHTNUML
                 PERFORM INIT-SCREEN
               WHEN EIBAID = DFHPF3
                 MOVE LOW-VALUES TO JOB4MAPO
                 MOVE 'END OF PROGRAM. PRESS CLEAR' TO MSGO
                 MOVE -1 TO FLGHTNUML
                 PERFORM INIT-SCREEN
                 EXEC CICS
                   RETURN
                 END-EXEC
               WHEN EIBAID = DFHENTER
                 SET NO-ERROR TO TRUE
                 PERFORM RECEIVE-MAP
                 IF WS-PHASE = '1'
                    IF FLGHTNUML > ZERO AND FLGHTNUMI NOT = SPACES AND
                       FLGHTNUMI NOT = WS-COMM-FLT-NUMBER
                       PERFORM FLIGHT-NUMBER-LOOKUP
                    ELSE
                       PERFORM PROCESS-ACTION
                    END-IF
                 ELSE
                    PERFORM FLIGHT-NUMBER-LOOKUP
                 END-IF
               WHEN OTHER
                 MOVE LOW-VALUES TO JOB4MAPO
                 MOVE DFHYELLO TO MSGC
                 MOVE 'INVALID KEY - PRESS ENTER OR F3 OR F8' TO MSGO
                 IF WS-PHASE = '1'
                    MOVE -1 TO ACTIONL
                 ELSE
                    MOVE -1 TO FLGHTNUML
                 END-IF
                 PERFORM SEND-DATAONLY
           END-EVALUATE

           EXEC CICS RETURN
             TRANSID('FLT4')
             COMMAREA(WS-COMMAREA)
             LENGTH(LENGTH OF WS-COMMAREA)
           END-EXEC.

      *----------------------------------------------------------------*
      * PHASE 0: VALIDATE FLIGHT NUMBER INPUT AND READ VSAM KSDS FILE  *
      * HANDLES NORMAL, NOTFND, NOTOPEN, DISABLED AND OTHER VSAM CODES *
      * RESETS COMMAREA AND RETURNS TO PHASE 0 ON ANY READ ERROR       *
      *----------------------------------------------------------------*
       FLIGHT-NUMBER-LOOKUP.
           IF FLGHTNUML = ZERO OR FLGHTNUMI = SPACES
              MOVE LOW-VALUES TO JOB4MAPO
              MOVE DFHRED TO MSGC
              MOVE 'ERROR: FLIGHT NUMBER IS REQUIRED' TO MSGO
              MOVE -1 TO FLGHTNUML
              PERFORM SEND-DATAONLY
              EXIT PARAGRAPH
           END-IF

           MOVE FLGHTNUMI TO WS-COMM-FLT-NUMBER

           EXEC CICS READ
             DATASET(WS-FLIGHT-FILE)
             INTO(FLIGHT-RECORD)
             LENGTH(WS-FLIGHT-LEN)
             RIDFLD(WS-COMM-FLT-NUMBER)
             RESP(WS-RESP)
             RESP2(WS-RESP2)
           END-EXEC
           EVALUATE WS-RESP
               WHEN DFHRESP(NORMAL)
                 PERFORM VALIDATE-FLIGHT-STATUS
               WHEN DFHRESP(NOTFND)
                 MOVE LOW-VALUES TO JOB4MAPO
                 MOVE DFHRED TO MSGC
                 MOVE 'ERROR: FLIGHT NUMBER NOT FOUND' TO MSGO
                 MOVE '0' TO WS-PHASE
                 MOVE SPACES TO WS-COMM-FLT-NUMBER
                 MOVE -1 TO FLGHTNUML
                 PERFORM INIT-SCREEN
               WHEN DFHRESP(NOTOPEN)
                 MOVE LOW-VALUES TO JOB4MAPO
                 MOVE DFHRED TO MSGC
                 MOVE 'ERROR: FILE IS CLOSED' TO MSGO
                 MOVE '0' TO WS-PHASE
                 MOVE SPACES TO WS-COMM-FLT-NUMBER
                 MOVE -1 TO FLGHTNUML
                 PERFORM INIT-SCREEN
               WHEN DFHRESP(DISABLED)
                 MOVE LOW-VALUES TO JOB4MAPO
                 MOVE DFHRED TO MSGC
                 MOVE 'ERROR: FILE IS DISABLED' TO MSGO
                 MOVE '0' TO WS-PHASE
                 MOVE SPACES TO WS-COMM-FLT-NUMBER
                 MOVE -1 TO FLGHTNUML
                 PERFORM INIT-SCREEN
               WHEN OTHER
                 MOVE LOW-VALUES TO JOB4MAPO
                 MOVE DFHRED TO MSGC
                 MOVE 'VSAM ERROR' TO MSGO
                 MOVE '0' TO WS-PHASE
                 MOVE SPACES TO WS-COMM-FLT-NUMBER
                 MOVE -1 TO FLGHTNUML
                 PERFORM INIT-SCREEN
           END-EVALUATE.

      *----------------------------------------------------------------*
      * POPULATE MAP WITH FLIGHT DETAILS AND CALCULATE BOOKED SEATS    *
      * UNLOCKS ACTION/PASSENGERS AND ENTERS PHASE 1 ONLY IF 'S'       *
      * BLOCKS DEPARTED ('D'), CANCELLED ('C') AND INVALID STATUSES    *
      *----------------------------------------------------------------*
       VALIDATE-FLIGHT-STATUS.
           MOVE LOW-VALUES TO JOB4MAPO
           MOVE WS-COMM-FLT-NUMBER TO FLGHTNUMO
           MOVE FLT-ORIGIN TO ROUTEO
           MOVE FLT-DESTINATION TO ROUTETOO
           MOVE FLT-DEPARTURE-DATE TO DEPARTO
           MOVE FLT-DEPARTURE-TIME TO DEPARTATO
           MOVE FLT-TOTAL-SEATS TO TOTALSTO
           MOVE FLT-AVAILABLE-SEATS TO AVAILBSTO
           MOVE FLT-AIRCRAFT-TYPE TO AIRCRAFTO
           MOVE FLT-STATUS TO FLSTATUSO
           COMPUTE WS-BOOKED = FLT-TOTAL-SEATS -
                   FLT-AVAILABLE-SEATS
           MOVE WS-BOOKED TO BOOKEDSTO
           EVALUATE FLT-STATUS
               WHEN 'D'
                 MOVE DFHRED TO MSGC
                 MOVE 'ERROR: FLIGHT DEPARTED - PRESS F8' TO MSGO
                 MOVE -1 TO FLGHTNUML
                 MOVE '0' TO WS-PHASE
                 MOVE SPACES TO WS-COMM-FLT-NUMBER
               WHEN 'C'
                 MOVE DFHRED TO MSGC
                 MOVE 'ERROR: FLIGHT CANCELLED - PRESS F8' TO MSGO
                 MOVE -1 TO FLGHTNUML
                 MOVE '0' TO WS-PHASE
                 MOVE SPACES TO WS-COMM-FLT-NUMBER
               WHEN 'S'
                 MOVE DFHGREEN TO MSGC
                 MOVE 'FLIGHT IS AVAILABLE, ENTER ACTION' TO MSGO
                 MOVE DFHBMUNP TO ACTIONA
                 MOVE DFHBMUNP TO NUMOFPASA
                 MOVE -1 TO ACTIONL
                 MOVE '1' TO WS-PHASE
               WHEN OTHER
                 MOVE DFHRED TO MSGC
                 MOVE 'ERROR: INVALID STATUS, CALL ADMIN' TO MSGO
                 MOVE -1 TO FLGHTNUML
                 MOVE '0' TO WS-PHASE
                 MOVE SPACES TO WS-COMM-FLT-NUMBER
           END-EVALUATE
           PERFORM INIT-SCREEN.

      *----------------------------------------------------------------*
      * PHASE 1: VALIDATE USER INPUT AND READ RECORD WITH UPDATE LOCK  *
      * DISPATCHES TO EXECUTE-ACTION ON NORMAL RESP                    *
      * RESETS TO PHASE 0 ON NOTFND, NOTOPEN, DISABLED OR OTHER ERROR  *
      *----------------------------------------------------------------*
       PROCESS-ACTION.
           PERFORM VALIDATE-ACTION
           IF ERROR-FOUND
              EXIT PARAGRAPH
           END-IF

           EXEC CICS READ
             DATASET(WS-FLIGHT-FILE)
             INTO(FLIGHT-RECORD)
             LENGTH(WS-FLIGHT-LEN)
             RIDFLD(WS-COMM-FLT-NUMBER)
             UPDATE
             RESP(WS-RESP)
             RESP2(WS-RESP2)
           END-EXEC
           EVALUATE WS-RESP
               WHEN DFHRESP(NORMAL)
                 PERFORM EXECUTE-ACTION
               WHEN DFHRESP(NOTFND)
                 MOVE LOW-VALUES TO JOB4MAPO
                 MOVE DFHRED TO MSGC
                 MOVE 'ERROR: FLIGHT NOT FOUND' TO MSGO
                 MOVE -1 TO FLGHTNUML
                 MOVE SPACES TO WS-COMM-FLT-NUMBER
                 MOVE '0' TO WS-PHASE
                 PERFORM INIT-SCREEN
               WHEN DFHRESP(NOTOPEN)
                 MOVE LOW-VALUES TO JOB4MAPO
                 MOVE DFHRED TO MSGC
                 MOVE 'ERROR: FILE IS CLOSED' TO MSGO
                 MOVE -1 TO FLGHTNUML
                 MOVE SPACES TO WS-COMM-FLT-NUMBER
                 MOVE '0' TO WS-PHASE
                 PERFORM INIT-SCREEN
               WHEN DFHRESP(DISABLED)
                 MOVE LOW-VALUES TO JOB4MAPO
                 MOVE DFHRED TO MSGC
                 MOVE 'ERROR: FILE IS DISABLED' TO MSGO
                 MOVE -1 TO FLGHTNUML
                 MOVE SPACES TO WS-COMM-FLT-NUMBER
                 MOVE '0' TO WS-PHASE
                 PERFORM INIT-SCREEN
               WHEN OTHER
                 MOVE LOW-VALUES TO JOB4MAPO
                 MOVE DFHRED TO MSGC
                 MOVE 'VSAM ERROR' TO MSGO
                 MOVE -1 TO FLGHTNUML
                 MOVE SPACES TO WS-COMM-FLT-NUMBER
                 MOVE '0' TO WS-PHASE
                 PERFORM INIT-SCREEN
           END-EVALUATE.

      *----------------------------------------------------------------*
      * VALIDATE ACTION CODE (MUST BE 1, 2 OR 3)                       *
      * FOR BOOK/CANCEL: STRIP LOW-VALUES FROM PASSENGER INPUT,        *
      * CHECK TEST-NUMVAL, SIZE OVERFLOW AND ENSURE VALUE > ZERO       *
      *----------------------------------------------------------------*
       VALIDATE-ACTION.
           IF ACTIONL = ZERO OR ACTIONI = LOW-VALUES OR ACTIONI = SPACES
              MOVE LOW-VALUES TO JOB4MAPO
              MOVE DFHRED TO MSGC
              MOVE SPACES TO ACTIONO
              MOVE 'ERROR: ACTION IS REQUIRED (1/2/3)' TO MSGO
              MOVE -1 TO ACTIONL
              SET ERROR-FOUND TO TRUE
              PERFORM SEND-DATAONLY
              EXIT PARAGRAPH
           END-IF

           IF ACTIONI NOT NUMERIC
              MOVE LOW-VALUES TO JOB4MAPO
              MOVE DFHRED TO MSGC
              MOVE SPACES TO ACTIONO
              MOVE 'ERROR: ACTION MUST BE NUMERIC' TO MSGO
              MOVE -1 TO ACTIONL
              SET ERROR-FOUND TO TRUE
              PERFORM SEND-DATAONLY
              EXIT PARAGRAPH
           END-IF

           IF ACTIONI NOT = 1 AND ACTIONI NOT = 2 AND ACTIONI NOT = 3
              MOVE LOW-VALUES TO JOB4MAPO
              MOVE DFHRED TO MSGC
              MOVE SPACES TO ACTIONO
              MOVE 'ERROR: INVALID ACTION' TO MSGO
              MOVE -1 TO ACTIONL
              SET ERROR-FOUND TO TRUE
              PERFORM SEND-DATAONLY
              EXIT PARAGRAPH
           END-IF

           IF ACTIONI = 1 OR ACTIONI = 2
              MOVE NUMOFPASI TO WS-PASS-STR
              INSPECT WS-PASS-STR REPLACING ALL LOW-VALUES BY SPACES

              IF NUMOFPASL = ZERO OR WS-PASS-STR = SPACES
                 MOVE LOW-VALUES TO JOB4MAPO
                 MOVE DFHRED TO MSGC
                 MOVE SPACES TO NUMOFPASO
                 MOVE 'ERROR: NUMBER OF PASSENGERS IS REQUIRED' TO MSGO
                 MOVE -1 TO NUMOFPASL
                 SET ERROR-FOUND TO TRUE
                 PERFORM SEND-DATAONLY
                 EXIT PARAGRAPH
              END-IF

              IF FUNCTION TEST-NUMVAL(WS-PASS-STR) NOT = ZERO
                 MOVE LOW-VALUES TO JOB4MAPO
                 MOVE DFHRED TO MSGC
                 MOVE SPACES TO NUMOFPASO
                 MOVE 'ERROR: PASSENGERS MUST BE NUMERIC' TO MSGO
                 MOVE -1 TO NUMOFPASL
                 SET ERROR-FOUND TO TRUE
                 PERFORM SEND-DATAONLY
                 EXIT PARAGRAPH
              END-IF

              IF FUNCTION NUMVAL(WS-PASS-STR) <= ZERO
                 MOVE LOW-VALUES TO JOB4MAPO
                 MOVE DFHRED TO MSGC
                 MOVE SPACES TO NUMOFPASO
                 MOVE 'ERROR: PASSENGERS MUST BE GREATER THAN 0' TO MSGO
                 MOVE -1 TO NUMOFPASL
                 SET ERROR-FOUND TO TRUE
                 PERFORM SEND-DATAONLY
                 EXIT PARAGRAPH
              END-IF

              COMPUTE WS-NUM-PASSENGERS = FUNCTION NUMVAL(WS-PASS-STR)
              ON SIZE ERROR
                 MOVE LOW-VALUES TO JOB4MAPO
                 MOVE DFHRED TO MSGC
                 MOVE SPACES TO NUMOFPASO
                 MOVE 'ERROR: PASSENGERS MUST BE NUMERIC' TO MSGO
                 MOVE -1 TO NUMOFPASL
                 SET ERROR-FOUND TO TRUE
                 PERFORM SEND-DATAONLY
                 EXIT PARAGRAPH
              END-COMPUTE

              IF WS-NUM-PASSENGERS = ZERO
                 MOVE LOW-VALUES TO JOB4MAPO
                 MOVE DFHRED TO MSGC
                 MOVE SPACES TO NUMOFPASO
                 MOVE 'ERROR: PASSENGERS MUST BE GREATER THAN 0' TO MSGO
                 MOVE -1 TO NUMOFPASL
                 SET ERROR-FOUND TO TRUE
                 PERFORM SEND-DATAONLY
                 EXIT PARAGRAPH
              END-IF
           END-IF.

      *----------------------------------------------------------------*
      * RE-CHECK FLIGHT STATUS AFTER READ UPDATE AND ROUTE BY ACTION   *
      * 1 = DO-BOOK | 2 = DO-CANCEL | 3 = DO-INQUIRY                   *
      *----------------------------------------------------------------*
       EXECUTE-ACTION.
           PERFORM CHECK-FLIGHT-STATUS
           IF ERROR-FOUND
              EXIT PARAGRAPH
           END-IF

           EVALUATE ACTIONI
               WHEN 1
                 PERFORM DO-BOOK
               WHEN 2
                 PERFORM DO-CANCEL
               WHEN 3
                 PERFORM DO-INQUIRY
           END-EVALUATE.

      *----------------------------------------------------------------*
      * GUARD AGAINST STATUS CHANGE BETWEEN PHASE 0 AND PHASE 1        *
      * IF STATUS IS NO LONGER 'S': UNLOCK RECORD, PROTECT INPUT       *
      * FIELDS, SHOW ERROR MESSAGE AND RETURN TO PHASE 0               *
      *----------------------------------------------------------------*
       CHECK-FLIGHT-STATUS.
           IF FLT-STATUS NOT = 'S'
              PERFORM UNLOCK-RECORD
              MOVE LOW-VALUES TO JOB4MAPO
              MOVE FLT-STATUS TO FLSTATUSO
              MOVE DFHRED TO MSGC
              EVALUATE FLT-STATUS
                  WHEN 'D'
                    MOVE 'ERROR: FLIGHT DEPARTED - PRESS F8' TO MSGO
                  WHEN 'C'
                    MOVE 'ERROR: FLIGHT CANCELLED - PRESS F8' TO MSGO
                  WHEN OTHER
                    MOVE 'ERROR: INVALID STATUS, CALL ADMIN' TO MSGO
              END-EVALUATE
              MOVE '0' TO WS-PHASE
              MOVE SPACES TO WS-COMM-FLT-NUMBER
              PERFORM LOCK-ACTION-FIELDS
              SET ERROR-FOUND TO TRUE
              PERFORM SEND-DATAONLY
           END-IF.

      *----------------------------------------------------------------*
      * ACTION 1 (BOOK): VERIFY AVAILABLE SEATS >= PASSENGERS          *
      * UNLOCKS RECORD ON INSUFFICIENT SEATS; OTHERWISE SUBTRACTS      *
      * SEATS, REWRITES VSAM RECORD AND UPDATES SCREEN COUNTS          *
      *----------------------------------------------------------------*
       DO-BOOK.
           IF FLT-AVAILABLE-SEATS < WS-NUM-PASSENGERS
              PERFORM UNLOCK-RECORD
              MOVE LOW-VALUES TO JOB4MAPO
              MOVE DFHRED TO MSGC
              MOVE SPACES TO NUMOFPASO
              MOVE 'ERROR: INSUFFICIENT SEATS AVAILABLE' TO MSGO
              MOVE -1 TO NUMOFPASL
              PERFORM SEND-DATAONLY
              EXIT PARAGRAPH
           END-IF
           SUBTRACT WS-NUM-PASSENGERS FROM FLT-AVAILABLE-SEATS
           COMPUTE WS-BOOKED = FLT-TOTAL-SEATS - FLT-AVAILABLE-SEATS
           PERFORM REWRITE-RECORD
           IF NO-ERROR
              MOVE LOW-VALUES TO JOB4MAPO
              MOVE DFHGREEN TO MSGC
              MOVE WS-NUM-PASSENGERS TO WS-PASS-DISP
              MOVE SPACES TO MSGO
              STRING 'SUCCESS: BOOKED ' DELIMITED BY SIZE
                     FUNCTION TRIM(WS-PASS-DISP LEADING)
                         DELIMITED BY SIZE
                     ' SEAT(S)' DELIMITED BY SIZE
                     INTO MSGO
              END-STRING
              MOVE '1' TO WS-PHASE
              MOVE WS-BOOKED TO BOOKEDSTO
              MOVE FLT-AVAILABLE-SEATS TO AVAILBSTO
              MOVE SPACES TO ACTIONO
              MOVE SPACES TO NUMOFPASO
              MOVE -1 TO ACTIONL
           END-IF
           PERFORM SEND-DATAONLY.

      *----------------------------------------------------------------*
      * ACTION 2 (CANCEL): VERIFY BOOKED SEATS >= PASSENGERS           *
      * UNLOCKS RECORD IF CANCEL EXCEEDS BOOKED; OTHERWISE ADDS SEATS  *
      * BACK TO AVAILABLE, REWRITES VSAM AND UPDATES SCREEN COUNTS     *
      *----------------------------------------------------------------*
       DO-CANCEL.
           COMPUTE WS-BOOKED = FLT-TOTAL-SEATS - FLT-AVAILABLE-SEATS
           IF WS-BOOKED < WS-NUM-PASSENGERS
              PERFORM UNLOCK-RECORD
              MOVE LOW-VALUES TO JOB4MAPO
              MOVE DFHRED TO MSGC
              MOVE SPACES TO NUMOFPASO
              MOVE 'ERROR: CANCEL EXCEEDS BOOKED SEATS' TO MSGO
              MOVE -1 TO NUMOFPASL
              PERFORM SEND-DATAONLY
              EXIT PARAGRAPH
           END-IF
           ADD WS-NUM-PASSENGERS TO FLT-AVAILABLE-SEATS
           COMPUTE WS-BOOKED = FLT-TOTAL-SEATS - FLT-AVAILABLE-SEATS
           PERFORM REWRITE-RECORD
           IF NO-ERROR
              MOVE LOW-VALUES TO JOB4MAPO
              MOVE DFHGREEN TO MSGC
              MOVE WS-NUM-PASSENGERS TO WS-PASS-DISP
              MOVE FLT-AVAILABLE-SEATS TO WS-AVAIL-DISP
              MOVE SPACES TO MSGO
              STRING 'SUCCESS: CANCELLED ' DELIMITED BY SIZE
                     FUNCTION TRIM(WS-PASS-DISP LEADING)
                         DELIMITED BY SIZE
                     ' SEAT(S). AVAILABLE: ' DELIMITED BY SIZE
                     FUNCTION TRIM(WS-AVAIL-DISP LEADING)
                         DELIMITED BY SIZE
                     INTO MSGO
              END-STRING
              MOVE '1' TO WS-PHASE
              MOVE WS-BOOKED TO BOOKEDSTO
              MOVE FLT-AVAILABLE-SEATS TO AVAILBSTO
              MOVE SPACES TO ACTIONO
              MOVE SPACES TO NUMOFPASO
              MOVE -1 TO ACTIONL
           END-IF
           PERFORM SEND-DATAONLY.

      *----------------------------------------------------------------*
      * ACTION 3 (INQUIRY): RELEASE UPDATE LOCK WITHOUT MODIFYING VSAM *
      * REFRESHES SEAT COUNTS ON SCREEN AND CLEARS ACTION/PASSENGERS   *
      *----------------------------------------------------------------*
       DO-INQUIRY.
           PERFORM UNLOCK-RECORD
           MOVE LOW-VALUES TO JOB4MAPO
           MOVE DFHGREEN TO MSGC
           COMPUTE WS-BOOKED = FLT-TOTAL-SEATS -
                   FLT-AVAILABLE-SEATS
           MOVE WS-BOOKED TO BOOKEDSTO
           MOVE FLT-AVAILABLE-SEATS TO AVAILBSTO
           MOVE SPACES TO ACTIONO
           MOVE SPACES TO NUMOFPASO
           MOVE 'INQUIRY ONLY - NO CHANGES MADE' TO MSGO
           MOVE '1' TO WS-PHASE
           MOVE -1 TO ACTIONL
           PERFORM SEND-DATAONLY.

      *----------------------------------------------------------------*
      * CLEAR ACTION/PASSENGERS INPUT, PROTECT BOTH FIELDS (DFHBMPRO)  *
      * AND PLACE CURSOR BACK ON FLIGHT NUMBER FOR PHASE 0             *
      *----------------------------------------------------------------*
       LOCK-ACTION-FIELDS.
           MOVE SPACES TO ACTIONO
           MOVE SPACES TO NUMOFPASO
           MOVE DFHBMPRO TO ACTIONA
           MOVE DFHBMPRO TO NUMOFPASA
           MOVE -1 TO FLGHTNUML.

      *----------------------------------------------------------------*
      * RECEIVE BMS MAP INTO JOB4MAPI                                  *
      * ALLOWS NORMAL AND MAPFAIL; ABENDS WITH 'RCVE' ON OTHER RESP    *
      *----------------------------------------------------------------*
       RECEIVE-MAP.
           MOVE LOW-VALUES TO JOB4MAPI

           EXEC CICS RECEIVE
             MAP('JOB4MAP')
             MAPSET('JOB4SET')
             INTO(JOB4MAPI)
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
      * SEND DATAONLY UPDATE WITH CURSOR POSITIONING AND FREEKB        *
      * ABENDS WITH 'SNDD' ON NON-NORMAL RESP                          *
      *----------------------------------------------------------------*
       SEND-DATAONLY.
           EXEC CICS SEND
             MAP('JOB4MAP')
             MAPSET('JOB4SET')
             FROM(JOB4MAPO)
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
      * SEND FULL BMS MAP WITH ERASE, CURSOR AND FREEKB                *
      * ABENDS WITH 'SEND' ON NON-NORMAL RESP                          *
      *----------------------------------------------------------------*
       INIT-SCREEN.
           EXEC CICS SEND
             MAP('JOB4MAP')
             MAPSET('JOB4SET')
             FROM(JOB4MAPO)
             ERASE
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
                   ABCODE('SEND')
                 END-EXEC
           END-EVALUATE.

      *----------------------------------------------------------------*
      * RELEASE VSAM RECORD LOCK ACQUIRED BY READ UPDATE               *
      * ABENDS WITH 'UNLK' ON NON-NORMAL RESP                          *
      *----------------------------------------------------------------*
       UNLOCK-RECORD.
           EXEC CICS UNLOCK
             DATASET(WS-FLIGHT-FILE)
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
      * REWRITE UPDATED FLIGHT-RECORD TO VSAM FILE 'FLIGHT4'           *
      * SETS ERROR-FOUND FLAG AND SHOWS RED ERROR IF RESP NOT NORMAL   *
      *----------------------------------------------------------------*
       REWRITE-RECORD.
           EXEC CICS REWRITE
             DATASET(WS-FLIGHT-FILE)
             FROM(FLIGHT-RECORD)
             LENGTH(WS-FLIGHT-LEN)
             RESP(WS-RESP)
             RESP2(WS-RESP2)
           END-EXEC
           IF WS-RESP NOT = DFHRESP(NORMAL)
              MOVE LOW-VALUES TO JOB4MAPO
              MOVE DFHRED TO MSGC
              MOVE 'ERROR: FAILED TO UPDATE RECORD' TO MSGO
              MOVE -1 TO ACTIONL
              SET ERROR-FOUND TO TRUE
           END-IF.

