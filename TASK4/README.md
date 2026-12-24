# Task 4 - Flight Reservation Management (CICS + COBOL + BMS + VSAM KSDS)

## Overview

Pseudo-conversational CICS application in COBOL (`FLT4` / `FLIGHT4`) with a BMS map (`JOB4SET` / `JOB4MAP`) and VSAM KSDS file (`Z73460.TASK4.CICS.FLIGHTS.MASTER`) for flight lookup, seat inquiry, booking, and cancellation.

## Files

| Folder | Contents |
|---|---|
| [`BMS`](BMS) | [`JOB4SET.bms`](BMS/JOB4SET.bms) - BMS mapset definition (`JOB4SET` / `JOB4MAP`) |
| [`COBOL`](COBOL) | [`FLIGHT4.cbl`](COBOL/FLIGHT4.cbl) - main CICS COBOL program |
| [`COPYBOOK`](COPYBOOK) | [`FLIGHT4.cpy`](COPYBOOK/FLIGHT4.cpy), [`JOB4SET.cpy`](COPYBOOK/JOB4SET.cpy) - VSAM record layout and BMS symbolic map |
| [`DATA`](DATA) | [`CICS.FLIGHTS.MASTER.BEFORE`](DATA/CICS.FLIGHTS.MASTER.BEFORE), [`CICS.FLIGHTS.MASTER.AFTER`](DATA/CICS.FLIGHTS.MASTER.AFTER) - initial and post-test VSAM data |
| [`JCL`](JCL) | [`DEFKSDS.jcl`](JCL/DEFKSDS.jcl), [`MAPCOMP.jcl`](JCL/MAPCOMP.jcl), [`CICSCOB2.jcl`](JCL/CICSCOB2.jcl) - VSAM define/load, BMS assembly, COBOL/CICS compile |
| [`OUTPUT`](OUTPUT) | [`SYSOUT.STEP010.txt`](OUTPUT/SYSOUT.STEP010.txt) - [`SYSOUT.STEP040.txt`](OUTPUT/SYSOUT.STEP040.txt) - compile/link job outputs |
| [`RDO`](RDO) | [`CICS-COMMANDS.md`](RDO/CICS-COMMANDS.md) - CEDA/CEMT/CECI commands used to define, install, and verify resources |
| [`SCREENSHOTS`](SCREENSHOTS) | [`01`](SCREENSHOTS/01-INITIAL-SCREEN.png)-[`24`](SCREENSHOTS/24-CECI-AFTER-BOOK.png) `.png` - 3270 terminal screenshots from manual testing |

## Screen Fields

Map `JOB4MAP` in mapset [`JOB4SET.bms`](BMS/JOB4SET.bms):

| Field | Length | Attribute | Description |
|---|---|---|---|
| `FLGHTNUM` | 8 | UNPROT, FSET, IC | Flight number input (`AANNNN` format, 6-byte VSAM key) |
| `ROUTE` | 3 | PROT | Origin airport code (e.g., `JFK`) |
| `ROUTETO` | 3 | PROT | Destination airport code (e.g., `LAX`) |
| `DEPART` | 8 | PROT | Departure date (`YYYYMMDD`) |
| `DEPARTAT` | 4 | PROT | Departure time (`HHMM`) |
| `AIRCRAFT` | 4 | PROT | Aircraft type (e.g., `73W`) |
| `TOTALST` | 3 | PROT | Total seats on flight |
| `AVAILBST` | 3 | PROT | Available seats |
| `BOOKEDST` | 3 | PROT | Booked seats (`TOTALST - AVAILBST`) |
| `FLSTATUS` | 1 | PROT | Flight status (`S` = Scheduled, `D` = Departed, `C` = Cancelled) |
| `ACTION` | 1 | PROT at start, unlocked in Phase 1 | Action code (`1` = Book, `2` = Cancel, `3` = Inquiry) |
| `NUMOFPAS` | 3 | PROT, FSET at start, unlocked in Phase 1 | Number of passengers (`1` - `999`, required for Book/Cancel) |
| `MSG` | 50 | PROT, COLOR set at runtime (RED/GREEN/YELLOW) | Status or validation message |

## VSAM File

| Property | Value |
|---|---|
| CICS File Name | `FLIGHT4` |
| Dataset (Cluster) | `Z73460.TASK4.CICS.FLIGHTS.MASTER` |
| Organization | VSAM KSDS (`INDEXED`) |
| Record Length | 100 bytes fixed (`RECORDSIZE(100 100)`) |
| Key | 6 bytes at offset 0 (`KEYS(6 0)` - `FLT-NUMBER`) |
| Freespace | `FREESPACE(10 20)` |
| Shareoptions | `SHAREOPTIONS(2 3)` |

### Record Layout ([`FLIGHT4.cpy`](COPYBOOK/FLIGHT4.cpy))

```cobol
       01 FLIGHT-RECORD.
          05 FLT-NUMBER          PIC X(6).
          05 FLT-ORIGIN          PIC X(3).
          05 FLT-DESTINATION     PIC X(3).
          05 FLT-DEPARTURE-DATE  PIC 9(8).
          05 FLT-DEPARTURE-TIME  PIC 9(4).
          05 FLT-TOTAL-SEATS     PIC 9(3).
          05 FLT-AVAILABLE-SEATS PIC 9(3).
          05 FLT-STATUS          PIC X(1).
          05 FLT-AIRCRAFT-TYPE   PIC X(4).
          05 FILLER              PIC X(65).
```

## Test Data

| Flight | Route | Departure | Aircraft | Status | Total | Avail (Before -> After) | Used for |
|---|---|---|---|---|---|---|---|
| `AA1234` | `JFK -> LAX` | `20250315 0800` | `73W` | `S` | `180` | `165 -> 160` | Book 5 seats, Inquiry, CECI verification |
| `AA5678` | `ORD -> MIA` | `20250315 1330` | `D95` | `S` | `120` | `120 -> 120` | Book to 0, cancel exceeds booked seats (`0` booked) |
| `AA9900` | `LAS -> MIA` | `20250315 2200` | `737` | `S` | `100` | `000 -> 100` | Insufficient seats on book, cancel 100 seats |
| `AF2341` | `CDG -> ORD` | `20250315 1145` | `A388` | `S` | `300` | `260 -> 260` | Scheduled flight baseline |
| `BA0012` | `LHR -> LAX` | `20250316 0900` | `B77` | `S` | `350` | `320 -> 320` | Mid-session status change guard (`CHECK-FLIGHT-STATUS` via CECI) |
| `DL1111` | `JFK -> ORD` | `20250315 0700` | `D95` | `S` | `250` | `110 -> 110` | Phase 1 flight switch, Book 10 -> Inquiry -> Cancel 10 |
| `DL9900` | `ATL -> DFW` | `20250314 1200` | `AMD` | `D` | `200` | `200 -> 200` | Departed flight rejected in Phase 0 |
| `LH7823` | `FRT -> SYD` | `20250318 0600` | `B748` | `S` | `420` | `400 -> 400` | Scheduled flight baseline |
| `SW3399` | `DAL -> ORD` | `20250314 1800` | `CRJ` | `C` | `180` | `000 -> 000` | Cancelled flight rejected in Phase 0 & Phase 1 switch |
| `UA4567` | `SFO -> ORD` | `20250315 1500` | `A321` | `C` | `150` | `030 -> 030` | Cancelled flight rejected in Phase 0 |
| `XX0001` | `JFK -> LAX` | `20250315 0800` | `737` | `X` | `100` | `050 -> 050` | Invalid status (`X`) rejected in Phase 0 & Phase 1 switch |

## Business Logic: Validation Rules

### Phase 0 - Flight Lookup

| Condition | Message | Fields / Record after | Cursor |
|---|---|---|---|
| `FLGHTNUM` is empty or spaces | `ERROR: FLIGHT NUMBER IS REQUIRED` (RED) | Phase 0 remains active; `ACTION` and `NUMOFPAS` stay protected | `FLGHTNUM` |
| `READ` returns `NOTFND` | `ERROR: FLIGHT NUMBER NOT FOUND` (RED) | Screen details cleared; stays in Phase 0 | `FLGHTNUM` |
| `FLT-STATUS = 'D'` | `ERROR: FLIGHT DEPARTED - PRESS F8` (RED) | Flight details shown; `ACTION` and `NUMOFPAS` stay protected | `FLGHTNUM` |
| `FLT-STATUS = 'C'` | `ERROR: FLIGHT CANCELLED - PRESS F8` (RED) | Flight details shown; `ACTION` and `NUMOFPAS` stay protected | `FLGHTNUM` |
| `FLT-STATUS` not in (`S`, `D`, `C`) | `ERROR: INVALID STATUS, CALL ADMIN` (RED) | Flight details shown; `ACTION` and `NUMOFPAS` stay protected | `FLGHTNUM` |
| `FLT-STATUS = 'S'` | `FLIGHT IS AVAILABLE, ENTER ACTION` (GREEN) | Flight details populated; enters Phase 1; `ACTION` and `NUMOFPAS` unlocked | `ACTION` |
| File `NOTOPEN` / `DISABLED` / other VSAM error | `ERROR: FILE IS CLOSED` / `ERROR: FILE IS DISABLED` / `VSAM ERROR` (RED) | Stays in Phase 0 | `FLGHTNUM` |

### Phase 1 - Action Processing & Status Guard

If the user changes `FLGHTNUM` in Phase 1 and presses `ENTER`, the program switches back to Phase 0 lookup for the newly entered flight.

| Condition | Message | File / Seats after | Cursor |
|---|---|---|---|
| `ACTION` is empty or spaces | `ERROR: ACTION IS REQUIRED (1/2/3)` (RED) | No file update | `ACTION` |
| `ACTION` is not numeric | `ERROR: ACTION MUST BE NUMERIC` (RED) | No file update | `ACTION` |
| `ACTION` is not `1` / `2` / `3` | `ERROR: INVALID ACTION` (RED) | No file update | `ACTION` |
| `ACTION` is `1` or `2` and `NUMOFPAS` is empty/spaces | `ERROR: NUMBER OF PASSENGERS IS REQUIRED` (RED) | No file update | `NUMOFPAS` |
| `ACTION` is `1` or `2` and `NUMOFPAS` is not numeric | `ERROR: PASSENGERS MUST BE NUMERIC` (RED) | No file update | `NUMOFPAS` |
| `ACTION` is `1` or `2` and `NUMOFPAS <= 0` | `ERROR: PASSENGERS MUST BE GREATER THAN 0` (RED) | No file update | `NUMOFPAS` |
| `READ UPDATE` returns `NOTFND` / `NOTOPEN` / `DISABLED` / error | Appropriate VSAM error message (RED) | No file update; returns to Phase 0 | `FLGHTNUM` |
| `CHECK-FLIGHT-STATUS`: status changed from `S` between Phase 0 and Phase 1 | `ERROR: FLIGHT DEPARTED` / `CANCELLED` / `INVALID STATUS` (RED) | `UNLOCK` issued; returns to Phase 0 (`ACTION`/`NUMOFPAS` protected) | `FLGHTNUM` |
| `DO-INQUIRY` (`ACTION = 3`) | `INQUIRY ONLY - NO CHANGES MADE` (GREEN) | `UNLOCK` issued; seats refreshed; `NUMOFPAS` ignored | `ACTION` |
| `DO-BOOK` (`ACTION = 1`), `NUMOFPAS > FLT-AVAILABLE-SEATS` | `ERROR: INSUFFICIENT SEATS AVAILABLE` (RED) | `UNLOCK` issued; seats unchanged | `NUMOFPAS` |
| `DO-BOOK` (`ACTION = 1`), `NUMOFPAS <= FLT-AVAILABLE-SEATS` | `SUCCESS: BOOKED <N> SEAT(S)` (GREEN) | `REWRITE` updates `FLT-AVAILABLE-SEATS -= NUMOFPAS`; screen seats refreshed | `ACTION` |
| `DO-CANCEL` (`ACTION = 2`), `NUMOFPAS > WS-BOOKED` | `ERROR: CANCEL EXCEEDS BOOKED SEATS` (RED) | `UNLOCK` issued; seats unchanged | `NUMOFPAS` |
| `DO-CANCEL` (`ACTION = 2`), `NUMOFPAS <= WS-BOOKED` | `SUCCESS: CANCELLED <N> SEAT(S). AVAILABLE: <M>` (GREEN) | `REWRITE` updates `FLT-AVAILABLE-SEATS += NUMOFPAS`; screen seats refreshed | `ACTION` |
| `REWRITE` fails (`RESP NOT = DFHRESP(NORMAL)`) | `ERROR: FAILED TO UPDATE RECORD` (RED) | Update aborted | `ACTION` |

### Keys

| Key | Result |
|---|---|
| `ENTER` | Processes Phase 0 lookup or Phase 1 action (or re-runs lookup if `FLGHTNUM` changed) |
| `CLEAR` | Resets screen to initial Phase 0 state (`FLGHTNUM` cleared, `ACTION`/`NUMOFPAS` protected) |
| `PF8` | Resets screen to initial Phase 0 state (same as `CLEAR`) |
| `PF3` | Sends `END OF PROGRAM. PRESS CLEAR` and issues `EXEC CICS RETURN` without `TRANSID` |
| Any other PF / PA key | Displays `INVALID KEY - PRESS ENTER OR F3 OR F8` (YELLOW) and preserves current state |

## Program Flow

1. On initial entry (`EIBCALEN = 0`), initialize `WS-COMMAREA` to Phase 0, clear the map, keep `ACTION` and `NUMOFPAS` protected, and send the empty screen with cursor on `FLGHTNUM`.
2. On subsequent entries (`EIBCALEN > 0`), restore `WS-COMMAREA` and inspect `EIBAID`:
   - `DFHPF3`: display exit message and terminate transaction.
   - `DFHCLEAR` or `DFHPF8`: reset `WS-COMMAREA` and screen to Phase 0.
   - Any key other than `DFHENTER`: display yellow invalid key warning and preserve phase/fields.
3. On `DFHENTER`, receive `JOB4MAP` (`EXEC CICS RECEIVE MAP`, treating `MAPFAIL` as empty input).
4. In Phase 0 (or if `FLGHTNUM` was modified while in Phase 1):
   - Validate `FLGHTNUM` is non-empty, then `EXEC CICS READ DATASET('FLIGHT4')`.
   - Populate flight details on the map and check `FLT-STATUS`: only `S` unlocks `ACTION` and `NUMOFPAS` and transitions `WS-PHASE` to `'1'`.
5. In Phase 1:
   - Validate `ACTION` (`1`, `2`, `3`) and, for `1` or `2`, validate `NUMOFPAS` (`1` - `999`).
   - Issue `EXEC CICS READ DATASET('FLIGHT4') UPDATE`, re-check `FLT-STATUS` (`CHECK-FLIGHT-STATUS`), then dispatch to `DO-BOOK`, `DO-CANCEL`, or `DO-INQUIRY`.
   - Update `FLT-AVAILABLE-SEATS` via `REWRITE` on valid Book/Cancel, or release the lock with `UNLOCK` on Inquiry or validation failure.
6. Send updated map (`DATAONLY` / `ERASE`) and `EXEC CICS RETURN TRANSID('FLT4') COMMAREA(WS-COMMAREA) LENGTH(LENGTH OF WS-COMMAREA)`.

## Manual Test Scenarios

Tested on a live 3270 CICS region using the setup in [`CICS-COMMANDS.md`](RDO/CICS-COMMANDS.md). Initial dataset state is in [`CICS.FLIGHTS.MASTER.BEFORE`](DATA/CICS.FLIGHTS.MASTER.BEFORE) and final post-test state is in [`CICS.FLIGHTS.MASTER.AFTER`](DATA/CICS.FLIGHTS.MASTER.AFTER).

### A. Start and keys

1. Run `FLT4`: initial empty screen appears, cursor on `FLGHTNUM`, `ACTION` and `NUMOFPAS` protected ([screenshot](SCREENSHOTS/01-INITIAL-SCREEN.png)) - **PASSED**
2. Press `PF1` (unsupported key): `INVALID KEY - PRESS ENTER OR F3 OR F8` in YELLOW, state preserved ([screenshot](SCREENSHOTS/02-INVALID-KEY.png)) - **PASSED**
3. Press `PF12` / `PA1`: `INVALID KEY` warning in YELLOW - **PASSED**
4. Press `CLEAR` in Phase 0: screen resets cleanly - **PASSED**
5. Press `CLEAR` in Phase 1 (after loading `AA1234`): resets to Phase 0, `ACTION`/`NUMOFPAS` protected - **PASSED**
6. Press `PF8` in Phase 1: resets to Phase 0 (same as `CLEAR`) - **PASSED**
7. Press `PF3`: displays `END OF PROGRAM. PRESS CLEAR` and exits to CICS ([screenshot](SCREENSHOTS/19-END-OF-PROGRAM.png)) - **PASSED**

### B. Phase 0 - Flight lookup

1. Empty `FLGHTNUM` + `ENTER`: `ERROR: FLIGHT NUMBER IS REQUIRED` in RED ([screenshot](SCREENSHOTS/03-FLIGHT-REQUIRED.png)) - **PASSED**
2. Spaces in `FLGHTNUM` + `ENTER`: `ERROR: FLIGHT NUMBER IS REQUIRED` in RED - **PASSED**
3. Non-existent flight `ZZ9999`: `ERROR: FLIGHT NUMBER NOT FOUND` in RED ([screenshot](SCREENSHOTS/04-FLIGHT-NOT-FOUND.png)) - **PASSED**
4. Partial flight `AA12`: `ERROR: FLIGHT NUMBER NOT FOUND` in RED - **PASSED**
5. Lowercase `aa1234`: uppercase translation finds `AA1234` - **PASSED**
6. Departed flight `DL9900` (status `D`): details shown, `ERROR: FLIGHT DEPARTED - PRESS F8` in RED, `ACTION`/`NUMOFPAS` remain protected ([screenshot](SCREENSHOTS/05-FLIGHT-DEPARTED.png)) - **PASSED**
7. Cancelled flight `SW3399` (status `C`): details shown, `ERROR: FLIGHT CANCELLED - PRESS F8` in RED, `ACTION`/`NUMOFPAS` remain protected ([screenshot](SCREENSHOTS/06-FLIGHT-CANCELLED.png)) - **PASSED**
8. Cancelled flight `UA4567` (status `C`): `ERROR: FLIGHT CANCELLED - PRESS F8` in RED - **PASSED**
9. Invalid status `XX0001` (status `X`): details shown, `ERROR: INVALID STATUS, CALL ADMIN` in RED, `ACTION`/`NUMOFPAS` remain protected ([screenshot](SCREENSHOTS/07-FLIGHT-INVALID-STATUS.png)) - **PASSED**
10. Scheduled flight `AA1234` (status `S`): details shown, `FLIGHT IS AVAILABLE, ENTER ACTION` in GREEN, enters Phase 1 with `ACTION`/`NUMOFPAS` unlocked ([screenshot](SCREENSHOTS/08-FLIGHT-SCHEDULED.png)) - **PASSED**
11. Switch flight in Phase 1 `AA1234` -> `DL1111`: loads `DL1111` and stays in Phase 1 - **PASSED**
12. Switch flight in Phase 1 `DL1111` -> `SW3399` (`C`): loads `SW3399`, shows cancelled message, drops back to Phase 0 (fields protected) - **PASSED**
13. Switch flight in Phase 1 `AA1234` -> `XX0001` (`X`): loads `XX0001`, shows invalid status, drops back to Phase 0 - **PASSED**

### C. Phase 1 - Action and passengers validation

1. Empty `ACTION` + `ENTER`: `ERROR: ACTION IS REQUIRED (1/2/3)` in RED ([screenshot](SCREENSHOTS/10-ACTION-IS-REQUIRED.png)) - **PASSED**
2. Space in `ACTION` + `ENTER`: `ERROR: ACTION IS REQUIRED (1/2/3)` in RED - **PASSED**
3. Letter `A` in `ACTION`: `ERROR: ACTION MUST BE NUMERIC` in RED ([screenshot](SCREENSHOTS/09-ACTION-MUSTBE-NUMERIC.png)) - **PASSED**
4. Out-of-range `ACTION` (`0`, `4`, `9`): `ERROR: INVALID ACTION` in RED - **PASSED**
5. `ACTION = 1` or `2` with empty `NUMOFPAS`: `ERROR: NUMBER OF PASSENGERS IS REQUIRED` in RED ([screenshot](SCREENSHOTS/11-PASSENGERS-IS-REQUIRED.png)) - **PASSED**
6. `ACTION = 1` with spaces in `NUMOFPAS`: `ERROR: NUMBER OF PASSENGERS IS REQUIRED` in RED - **PASSED**
7. `ACTION = 1` with non-numeric `NUMOFPAS` (`AB`, `1A`): `ERROR: PASSENGERS MUST BE NUMERIC` in RED ([screenshot](SCREENSHOTS/12-PASSENGERS-MUST-BE-NUMERIC.png)) - **PASSED**
8. `ACTION = 1` with `NUMOFPAS = 0` or `000`: `ERROR: PASSENGERS MUST BE GREATER THAN 0` in RED ([screenshot](SCREENSHOTS/13-PASSENGERS-MUST-BE-GREATER-THAN-0.png)) - **PASSED**
9. `ACTION = 1` with `NUMOFPAS = -5`: `ERROR: PASSENGERS MUST BE GREATER THAN 0` in RED - **PASSED**
10. `ACTION = 1` with spaces around number (`_5_`): normalized via `INSPECT` + `FUNCTION NUMVAL` and accepted as `5` - **PASSED**

### D. Book, cancel, inquiry and status guard

| # | Input | Expected message | Seats after (Avail / Booked) | File after (CECI) | Result |
|---|---|---|---|---|---|
| 1 | `AA1234`, `ACTION=3` (Inquiry) | `INQUIRY ONLY - NO CHANGES MADE` (GREEN) ([screenshot](SCREENSHOTS/14-INQUIRY-SUCCESS.png)) | `165 / 015` | Unchanged (`UNLOCK`) | **PASSED** |
| 2 | `AA1234`, `ACTION=3`, `NUMOFPAS=99` | `INQUIRY ONLY - NO CHANGES MADE` (`NUMOFPAS` ignored) | `165 / 015` | Unchanged | **PASSED** |
| 3 | `AA1234`, `ACTION=1`, `NUMOFPAS=5` | `SUCCESS: BOOKED 5 SEAT(S)` (GREEN) ([screenshot](SCREENSHOTS/15-BOOK-SUCCESS.png)) | `160 / 020` | Verified ([before](SCREENSHOTS/23-CECI-BEFORE-BOOK.png), [after](SCREENSHOTS/24-CECI-AFTER-BOOK.png)) | **PASSED** |
| 4 | `AA9900`, `ACTION=1`, `NUMOFPAS=1` | `ERROR: INSUFFICIENT SEATS AVAILABLE` (RED) ([screenshot](SCREENSHOTS/16-BOOK-INSUFFICIENT-SEATS.png)) | `000 / 100` | Unchanged (`UNLOCK`) | **PASSED** |
| 5 | `AA5678`, `ACTION=1`, `NUMOFPAS=120` | `SUCCESS: BOOKED 120 SEAT(S)` (GREEN) | `000 / 120` | Updated | **PASSED** |
| 6 | `AA5678`, `ACTION=2`, `NUMOFPAS=1` (on `0` booked) | `ERROR: CANCEL EXCEEDS BOOKED SEATS` (RED) ([screenshot](SCREENSHOTS/18-CANCEL-EXCEEDS-BOOKED.png)) | `120 / 000` | Unchanged (`UNLOCK`) | **PASSED** |
| 7 | `AA9900`, `ACTION=2`, `NUMOFPAS=100` | `SUCCESS: CANCELLED 100 SEAT(S). AVAILABLE: 100` (GREEN) ([screenshot](SCREENSHOTS/17-CANCEL-SUCCESS.png)) | `100 / 000` | Updated | **PASSED** |
| 8 | `DL1111`: Book `10` -> Inquiry -> Cancel `10` | Book -> Inquiry -> Cancel | `100/150` -> `100/150` -> `110/140` | Returned to `110 / 140` | **PASSED** |
| 9 | `BA0012` loaded in Phase 0, status changed `S` -> `C` via `CECI` before `ACTION=1` | `CHECK-FLIGHT-STATUS`: `ERROR: FLIGHT CANCELLED - PRESS F8`, returns to Phase 0 (reverted to `S` after test) | `320 / 030` | Reverted to `S` | **PASSED** |

### E. File state

1. `CEMT SET FILE(FLIGHT4) CLOSED` -> lookup in `FLT4`: `ERROR: FILE IS CLOSED` in RED ([screenshot](SCREENSHOTS/20-FILE-CLOSED.png)) - **PASSED**
2. `CEMT SET FILE(FLIGHT4) OPEN DISABLED` -> lookup in `FLT4`: `ERROR: FILE IS DISABLED` in RED ([screenshot](SCREENSHOTS/21-FILE-DISABLED.png)) - **PASSED**
3. `CEMT SET FILE(FLIGHT4) ENABLED READ NOUPDATE` -> `ACTION=1` in `FLT4`: `VSAM ERROR` on `READ UPDATE` in RED ([screenshot](SCREENSHOTS/22-VSAM-ERROR.png)) - **PASSED**
4. `CEMT SET FILE(FLIGHT4) ENABLED READ UPDATE`: normal operation restored - **PASSED**

### F. UI, colors and message overwrite

1. Long message followed by a shorter message overwrites `MSG` cleanly with no trailing characters left on screen - **PASSED**
2. Message colors (`RED` for errors, `GREEN` for success/Phase 1 prompt, `YELLOW` for `INVALID KEY`) and cursor placement (`FLGHTNUM`, `ACTION`, `NUMOFPAS`) behave as designed - **PASSED**

## How to Run

1. **Mapset** - assemble [`MAPCOMP.jcl`](JCL/MAPCOMP.jcl) to generate the physical map (`JOB4SET`) and symbolic copybook ([`JOB4SET.cpy`](COPYBOOK/JOB4SET.cpy)).
2. **Copybook** - place [`FLIGHT4.cpy`](COPYBOOK/FLIGHT4.cpy) and [`JOB4SET.cpy`](COPYBOOK/JOB4SET.cpy) in the copybook library referenced by `SYSLIB`.
3. **Compile the program** - submit [`CICSCOB2.jcl`](JCL/CICSCOB2.jcl) to translate, compile, and link-edit [`FLIGHT4.cbl`](COBOL/FLIGHT4.cbl) into the CICS load library.
4. **Create and load the VSAM file** - submit [`DEFKSDS.jcl`](JCL/DEFKSDS.jcl) to define `Z73460.TASK4.CICS.FLIGHTS.MASTER` and load it from [`CICS.FLIGHTS.MASTER.BEFORE`](DATA/CICS.FLIGHTS.MASTER.BEFORE).
5. **Define and install resources** - run the `CEDA` commands from [`CICS-COMMANDS.md`](RDO/CICS-COMMANDS.md) to define and install `MAPSET(JOB4SET)`, `PROGRAM(FLIGHT4)`, `TRANSACTION(FLT4)`, and `FILE(FLIGHT4)`.
6. **Open the file** - run `CEMT SET FILE(FLIGHT4) OPEN ENABLED` (or verify it is open and enabled with `READ` and `UPDATE`).
7. **Run the transaction** - clear the 3270 screen and type `FLT4`.

After recompiling `FLIGHT4`, run `CEMT SET PROGRAM(FLIGHT4) NEWCOPY` in CICS. If you recreate/reload the VSAM dataset with [`DEFKSDS.jcl`](JCL/DEFKSDS.jcl), close the file in CICS first (`CEMT SET FILE(FLIGHT4) CLOSED`) and reopen it afterward (`CEMT SET FILE(FLIGHT4) OPEN ENABLED`).

## Key CICS/COBOL Concepts Used

- Pseudo-conversational programming with `COMMAREA` (`WS-PHASE` tracking Phase 0 vs. Phase 1)
- Dynamic BMS field attribute and color modification (`DFHBMPRO`, `DFHBMUNP`, `DFHRED`, `DFHGREEN`, `DFHYELLO`, cursor positioning via `-1` length)
- VSAM KSDS `READ`, `READ UPDATE`, `REWRITE`, and `UNLOCK` with `RESP` error handling (`NORMAL`, `NOTFND`, `NOTOPEN`, `DISABLED`, `MAPFAIL`)
- `CHECK-FLIGHT-STATUS` concurrency guard re-verifying flight status after `READ UPDATE`
- Input validation using `INSPECT`, `FUNCTION TEST-NUMVAL`, and `FUNCTION NUMVAL` with `ON SIZE ERROR`

## Notes

- `FLGHTNUM` on the BMS map is 8 bytes wide to allow extra input/testing, while the VSAM KSDS key (`FLT-NUMBER`) is 6 bytes.
- An optional `WS-LAST-UPDATE` timestamp field was not added to the screen or record layout.
- Defensive `ON SIZE ERROR` and `REWRITE` failure branches are implemented in [`FLIGHT4.cbl`](COBOL/FLIGHT4.cbl) but were not triggered manually during testing.
- Always close `FLIGHT4` in CICS (`CEMT SET FILE(FLIGHT4) CLOSED`) before running [`DEFKSDS.jcl`](JCL/DEFKSDS.jcl) to avoid VSAM `SHAREOPTIONS` / enqueue conflicts.
- [`CICS.FLIGHTS.MASTER.AFTER`](DATA/CICS.FLIGHTS.MASTER.AFTER) reflects the exact state of the VSAM file after executing all manual test scenarios above.
