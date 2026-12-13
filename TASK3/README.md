# Task 3 - ATM Account Management with VSAM Validation (Banking System)

## Overview

Pseudo-conversational CICS COBOL transaction (`ATM3`) for managing bank accounts in a VSAM KSDS file. The program uses a dedicated BMS map (`JOB3MAP`) to look up accounts by a 10-character key, validate account status (`A`/`F`/`C`) and transaction inputs (`1=DEPOSIT`, `2=WITHDRAW`, `3=INQUIRY`), enforce savings minimum balance (`$100.00`), checking balance (`$0.00`), frozen account inquiry-only rules and deposit overflow checks, and update balances and transaction dates (`YYYYMMDD`) in VSAM via `READ UPDATE` / `REWRITE` / `UNLOCK`.

## Files

| Folder | File | Description |
|---|---|---|
| [`BMS`](BMS) | [`JOB3SET.bms`](BMS/JOB3SET.bms) | Mapset source - map `JOB3MAP` (`24x80`) with `ACCNBR`, `ACCHLDR`, `ACCTYPE`, `ACCSTAT`, `CURBAL`, `ACTION`, `AMOUNT` and `MSG` |
| [`COPYBOOK`](COPYBOOK) | [`JOB3SET.cpy`](COPYBOOK/JOB3SET.cpy) | Symbolic map copybook generated from [`JOB3SET.bms`](BMS/JOB3SET.bms) |
| [`COPYBOOK`](COPYBOOK) | [`ATMTASK3.cpy`](COPYBOOK/ATMTASK3.cpy) | Account record layout (100 bytes) for the VSAM KSDS file |
| [`COBOL`](COBOL) | [`ATMTASK3.cbl`](COBOL/ATMTASK3.cbl) | Transaction program (`ATM3`) - two-phase COMMAREA flow, validation, business rules, `READ UPDATE`, `REWRITE`, `UNLOCK` |
| [`JCL`](JCL) | [`MAPCOMP.jcl`](JCL/MAPCOMP.jcl) | Assembles [`JOB3SET.bms`](BMS/JOB3SET.bms) into a physical map and symbolic map copybook |
| [`JCL`](JCL) | [`CICSCOB2.jcl`](JCL/CICSCOB2.jcl) | Translates, compiles and link-edits [`ATMTASK3.cbl`](COBOL/ATMTASK3.cbl) for CICS |
| [`JCL`](JCL) | [`DEFKSDS.jcl`](JCL/DEFKSDS.jcl) | Deletes, defines and loads the bank account VSAM KSDS (IDCAMS + SORT + REPRO + PRINT) |
| [`RDO`](RDO) | [`CICS-COMMANDS.md`](RDO/CICS-COMMANDS.md) | CEDA definitions (mapset, program, transaction, file), CEMT and CECI commands used for testing |
| [`DATA`](DATA) | [`BANK.ACCT.BEFORE.txt`](DATA/BANK.ACCT.BEFORE.txt) | Account records before testing (loaded by [`DEFKSDS.jcl`](JCL/DEFKSDS.jcl)) |
| [`DATA`](DATA) | [`BANK.ACCT.AFTER.txt`](DATA/BANK.ACCT.AFTER.txt) | Account records after all test scenarios |
| [`OUTPUT`](OUTPUT) | [`SYSOUT.STEP010`](OUTPUT/SYSOUT.STEP010.txt)-[`SYSOUT.STEP040`](OUTPUT/SYSOUT.STEP040.txt) `.txt` | Spool output of [`DEFKSDS.jcl`](JCL/DEFKSDS.jcl) for each step |
| [`SCREENSHOTS`](SCREENSHOTS) | [`01`](SCREENSHOTS/01-INITIAL-SCREEN.png)-[`29`](SCREENSHOTS/29-CECI-AFTER-DEPOSIT.png) `.png` | Terminal and CECI screenshots for the test scenarios below |

## Screen Fields

| Field | Attribute | Length | Description |
|---|---|---|---|
| `ACCNBR` | UNPROT, IC | 10 | Account number - VSAM KSDS key, initial cursor |
| `ACCHLDR` | PROT | 30 | Account holder full name |
| `ACCTYPE` | PROT | 1 | Account type (`S` = Savings, `C` = Checking) |
| `ACCSTAT` | PROT | 1 | Account status (`A` = Active, `F` = Frozen, `C` = Closed) |
| `CURBAL` | PROT | 18 | Formatted current balance (e.g. `$1,000.00`) |
| `ACTION` | PROT at start, unlocked in Phase 1 | 1 | Action code (`1=DEPOSIT`, `2=WITHDRAW`, `3=INQUIRY`) |
| `AMOUNT` | PROT at start, unlocked in Phase 1 | 13 | Transaction amount |
| `MSG` | PROT, COLOR set at runtime (RED/GREEN/YELLOW/TURQUOISE) | 55 | Output message line - text and color set by the program |

## VSAM File

| Property | Value |
|---|---|
| CICS file name | `ATMTASK3` |
| Dataset | `Z73460.TASK3.CICS.BANK.ACCT` |
| Type | KSDS |
| Key | `ACCT-NUMBER` - 10 bytes, offset 0 |
| Record length | 100 bytes, fixed |

### Record Layout ([`ATMTASK3.cpy`](COPYBOOK/ATMTASK3.cpy))

| Field | PIC | Position | Description |
|---|---|---|---|
| `ACCT-NUMBER` | `X(10)` | 1-10 | Account number (key) |
| `ACCT-HOLDER-NAME` | `X(30)` | 11-40 | Account holder name |
| `ACCT-BALANCE` | `9(11)V99` | 41-53 | Current balance (2 implied decimals) |
| `ACCT-STATUS` | `X(1)` | 54 | `A` = Active, `F` = Frozen, `C` = Closed |
| `ACCT-TYPE` | `X(1)` | 55 | `S` = Savings, `C` = Checking |
| `ACCT-LAST-TXN-DATE` | `X(8)` | 56-63 | Last transaction date (`YYYYMMDD`) |
| `FILLER` | `X(37)` | 64-100 | Not used |

### Test Data

| Account | Holder | Type | Status | Balance Before | Balance After | Last Txn Date | Used for |
|---|---|---|---|---|---|---|---|
| `1000000001` | JOHN SMITH | S | A | `$1,000.00` | `$100.00` | `20250115` -> `20261213` | Savings min balance (`$100.00`), withdraw, overflow check |
| `1000000002` | MARIA GARCIA | S | C | `$12,500.50` | `$12,500.50` | `20250215` | Closed savings account rejected in Phase 0 |
| `1000000003` | ROBERT JOHNSON | C | A | `$100.01` | `$0.00` | `20250120` -> `20261213` | Checking `$0.00` floor, insufficient funds, withdraw to `$0.00` |
| `1000000004` | LISA ANDERSON | S | F | `$950.00` | `$950.00` | `20241201` | Frozen account - blocks deposit/withdraw, allows inquiry |
| `1000000005` | JAMES WILSON | C | C | `$0.00` | `$0.00` | `20240601` | Closed checking account rejected in Phase 0 |
| `1000000006` | MICHAEL BROWN | S | A | `$12,345,678.90` | `$12,346,679.00` | `20250301` -> `20261213` | Large balance formatting and deposit update |

## Business Logic: Validation Rules

### Phase 0 - Account Lookup

| Condition | Message | Fields / Record after | Cursor |
|---|---|---|---|
| First entry (`EIBCALEN=0`) / `CLEAR` | Blank screen | map cleared, `ACTION`/`AMOUNT` protected | `ACCNBR` |
| `ACCNBR` empty or all spaces | `ERROR: ACCOUNT NUMBER IS REQUIRED` (red) | map cleared | `ACCNBR` |
| Account not found (`NOTFND`) | `ERROR: ACCOUNT NOT FOUND` (red) | map cleared | `ACCNBR` |
| `ACCT-STATUS = 'C'` | `ERROR: ACCOUNT IS CLOSED` (red) | map cleared, record not opened | `ACCNBR` |
| `ACCT-STATUS = 'A'` or `'F'` | `ENTER ACTION` (yellow) | details loaded, `ACTION`/`AMOUNT` unlocked, phase = 1 | `ACTION` |
| File closed (`NOTOPEN`) | `ERROR: FILE IS CLOSED` (red) | map cleared | `ACCNBR` |
| File disabled (`DISABLED`) | `ERROR: FILE IS DISABLED` (red) | map cleared | `ACCNBR` |
| Other `READ` error | `VSAM ERROR` (red) | map cleared | `ACCNBR` |

### Phase 1 - Input and Business Rules

| Condition | Message | File / Balance after | Cursor |
|---|---|---|---|
| `ACTION` empty or spaces | `ERROR: ACTION IS REQUIRED (1/2/3)` (red) | unchanged | `ACTION` |
| `ACTION` not numeric | `ERROR: ACTION MUST BE NUMERIC` (red) | unchanged | `ACTION` |
| `ACTION` not in `1`, `2`, `3` | `ERROR: INVALID ACTION` (red) | unchanged | `ACTION` |
| `AMOUNT` empty or spaces (for `1` or `2`) | `ERROR: AMOUNT IS REQUIRED` (red) | unchanged | `AMOUNT` |
| `AMOUNT` not numeric | `ERROR: AMOUNT MUST BE NUMERIC` (red) | unchanged | `AMOUNT` |
| `AMOUNT` <= 0 | `ERROR: AMOUNT MUST BE GREATER THAN ZERO` (red) | unchanged | `AMOUNT` |
| `AMOUNT` too large | `ERROR: AMOUNT IS TOO LARGE` (red) | unchanged | `AMOUNT` |
| `ACCT-STATUS = 'F'` and `ACTION` in `1`, `2` | `ACCOUNT IS FROZEN - ONLY INQUIRY ALLOWED` (yellow) | unchanged (`UNLOCK`) | `ACTION` |
| `ACCT-STATUS = 'F'` and `ACTION = 3` | `INQUIRY COMPLETED SUCCESSFULLY` (green) | unchanged | `ACTION` |
| `ACTION = 1` (Deposit) and balance > `99999999999.99` | `ERROR: BALANCE OVERFLOW` (red) | unchanged (`UNLOCK`) | `AMOUNT` |
| `ACTION = 1` (Deposit) valid | `TRANSACTION COMPLETED SUCCESSFULLY` (green) | balance + amount, date updated (`REWRITE`) | `ACTION` |
| `ACTION = 2` (Withdraw) and `ACCT-TYPE = 'S'` with balance - amount < `100.00` | `ERROR: MINIMUM BALANCE FOR SAVINGS IS 100.00` (red) | unchanged (`UNLOCK`) | `AMOUNT` |
| `ACTION = 2` (Withdraw) and `ACCT-TYPE = 'C'` with balance - amount < `0.00` | `ERROR: INSUFFICIENT FUNDS` (red) | unchanged (`UNLOCK`) | `AMOUNT` |
| `ACTION = 2` (Withdraw) valid | `TRANSACTION COMPLETED SUCCESSFULLY` (green) | balance - amount, date updated (`REWRITE`) | `ACTION` |
| `ACTION = 3` (Inquiry) on active account | `INQUIRY COMPLETED SUCCESSFULLY` (green) | unchanged | `ACTION` |
| `READ UPDATE` error in Phase 1 | `VSAM ERROR` (red) | unchanged, phase = 0 | `ACCNBR` |
| `REWRITE` failed | `ERROR: FAILED TO UPDATE RECORD` (red) | - | - |

### Keys

| Key | Result |
|---|---|
| `ENTER` | Process input according to current phase |
| `CLEAR` | Blank screen, reset phase to 0 and clear `COMMAREA` |
| `PF3` | `END OF PROGRAM. PRESS CLEAR` (turquoise), fields cleared, transaction ends |
| Any other `PF`/`PA` key | `INVALID KEY - PRESS ENTER OR F3` (yellow), current screen data kept |

## Program Flow

1. **Routing** - the program checks `EIBCALEN` first, then `EIBAID`. `RECEIVE MAP` is issued only when `ENTER` is pressed.
2. **First entry / CLEAR** - send the blank map with `ERASE`, keep `ACTION` and `AMOUNT` protected, set phase to 0 and place cursor on `ACCNBR`.
3. **PF3** - send `END OF PROGRAM. PRESS CLEAR` with `ERASE`, then `RETURN` without `TRANSID` - the pseudo-conversation ends.
4. **ENTER (Phase 0)** - `RECEIVE MAP` (`MAPFAIL` treated as empty input). Validate `ACCNBR`, read VSAM record with `READ`, reject closed accounts (`C`), or load account fields and switch `ACTION` and `AMOUNT` to unprotected for Phase 1.
5. **ENTER (Phase 1)** - `RECEIVE MAP`. If a new account number is entered, run Phase 0 lookup for the new account; otherwise validate `ACTION` and `AMOUNT`, check frozen status (`F`), read with `READ UPDATE`, check savings/checking/overflow rules, update balance and `ACCT-LAST-TXN-DATE` (`YYYYMMDD`) via `REWRITE`, or release lock with `UNLOCK` on rejection.
6. **Return** - every path except PF3 ends with `RETURN TRANSID('ATM3') COMMAREA(...)`.

## Manual Test Scenarios

All scenarios below were executed manually on the 3270 terminal emulator. File values were checked with CECI before and after updates (see [`CICS-COMMANDS.md`](RDO/CICS-COMMANDS.md)). Before testing, the file was loaded with [`BANK.ACCT.BEFORE.txt`](DATA/BANK.ACCT.BEFORE.txt); after all scenarios in order, it matches [`BANK.ACCT.AFTER.txt`](DATA/BANK.ACCT.AFTER.txt).

### A. Start and keys

1. Clear the screen, type `ATM3` - blank map, `ACTION`/`AMOUNT` protected (verified with `Tab`), cursor on `ACCNBR` - **PASSED** ([screenshot](SCREENSHOTS/01-INITIAL-SCREEN.png))
2. `ENTER` on an empty screen (`MAPFAIL` in Phase 0) - no `AEI9` abend, `ERROR: ACCOUNT NUMBER IS REQUIRED` (red), cursor on `ACCNBR` - **PASSED** ([screenshot](SCREENSHOTS/02-ACCOUNT-REQUIRED.png))
3. Spaces in `ACCNBR` + `ENTER` - `ERROR: ACCOUNT NUMBER IS REQUIRED` (red), cursor on `ACCNBR` - **PASSED**
4. `PF1` / `PF4` / `PF5` in Phase 0 - `INVALID KEY - PRESS ENTER OR F3` (yellow), no garbage in fields - **PASSED** ([screenshot](SCREENSHOTS/03-INVALID-KEY.png))
5. `CLEAR` after an error - map, fields and message cleared - **PASSED**
6. `PF3` in Phase 0 and Phase 1 - `END OF PROGRAM. PRESS CLEAR` (turquoise), fields cleared - **PASSED** ([screenshot](SCREENSHOTS/04-END-OF-PROGRAM.png))
7. `ENTER` after `PF3` - session is closed; `CLEAR` + `ATM3` starts a new session - **PASSED**

### B. Phase 0 - Account lookup

1. `9999999999` (or `1`) - `ERROR: ACCOUNT NOT FOUND` (red), `ACCNBR` cleared, cursor on `ACCNBR` - **PASSED** ([screenshot](SCREENSHOTS/05-ACCOUNT-NOT-FOUND.png))
2. Empty `ENTER` right after `NOTFND` - `ERROR: ACCOUNT NUMBER IS REQUIRED` (old input does not loop) - **PASSED**
3. `1000000002` (Closed Savings) - `ERROR: ACCOUNT IS CLOSED` (red), record not opened, `ACCNBR` cleared - **PASSED** ([screenshot](SCREENSHOTS/06-ACCOUNT-CLOSED.png))
4. `1000000005` (Closed Checking) - `ERROR: ACCOUNT IS CLOSED` (red) - **PASSED**
5. Empty `ENTER` right after `1000000002` - `ERROR: ACCOUNT NUMBER IS REQUIRED` (not `CLOSED` again) - **PASSED**
6. `1000000001` (Active Savings) - loads `JOHN SMITH`, `$1,000.00`, `ENTER ACTION` (yellow), unlocks `ACTION` and `AMOUNT` (verified with `Tab`), cursor on `ACTION` - **PASSED** ([screenshot](SCREENSHOTS/07-ACCOUNT-LOADED.png))
7. `CLEAR` in Phase 1 (over `1000000001`) - screen cleared, `ACTION`/`AMOUNT` protected again, `COMMAREA` reset; entering `1000000002` gives `ERROR: ACCOUNT IS CLOSED` - **PASSED**
8. Switch account in Phase 1 (`1000000001` -> `1000000003`) - loads `ROBERT JOHNSON` directly without `CLEAR` - **PASSED**
9. Switch account in Phase 1 to closed (`1000000003` -> `1000000002`) - `ERROR: ACCOUNT IS CLOSED`, phase resets to 0 - **PASSED**
10. `1000000004` (Frozen Savings) - loads `LISA ANDERSON`, `$950.00`, `ENTER ACTION` (yellow), cursor on `ACTION` - **PASSED**

### C. Phase 1 - Action and amount validation

1. Empty `ACTION` + `ENTER` (`MAPFAIL` in Phase 1) - `ERROR: ACTION IS REQUIRED (1/2/3)` (red), account data kept, cursor on `ACTION` - **PASSED** ([screenshot](SCREENSHOTS/08-ACTION-REQUIRED.png))
2. Space or `Erase EOF` in `ACTION` + `ENTER` - `ERROR: ACTION IS REQUIRED (1/2/3)` (red), cursor on `ACTION` - **PASSED**
3. `ACTION = A` - `ERROR: ACTION MUST BE NUMERIC` (red), `ACTION` cleared, cursor on `ACTION` - **PASSED** ([screenshot](SCREENSHOTS/09-ACTION-NOT-NUMERIC.png))
4. `ACTION = 9` (or `0`) - `ERROR: INVALID ACTION` (red), `ACTION` cleared, cursor on `ACTION` - **PASSED** ([screenshot](SCREENSHOTS/10-INVALID-ACTION.png))
5. `ACTION = 1` (or `2`), empty `AMOUNT` / spaces / `Erase EOF` - `ERROR: AMOUNT IS REQUIRED` (red), cursor on `AMOUNT` - **PASSED** ([screenshot](SCREENSHOTS/11-AMOUNT-REQUIRED.png))
6. `ACTION = 1`, `AMOUNT = ABC` - no `U4038` abend, `ERROR: AMOUNT MUST BE NUMERIC` (red), `AMOUNT` cleared, cursor on `AMOUNT` - **PASSED** ([screenshot](SCREENSHOTS/12-AMOUNT-NOT-NUMERIC.png))
7. `ACTION = 1`, `AMOUNT = 0`, `0.00` and `-100` - `ERROR: AMOUNT MUST BE GREATER THAN ZERO` (red), `AMOUNT` cleared, cursor on `AMOUNT` - **PASSED** ([screenshot](SCREENSHOTS/13-AMOUNT-MUST-BE-POSITIVE.png))
8. `ACTION = 1`, `AMOUNT = 999999999999` - `ERROR: AMOUNT IS TOO LARGE` (red, `ON SIZE ERROR`), `AMOUNT` cleared, cursor on `AMOUNT` - **PASSED** ([screenshot](SCREENSHOTS/14-AMOUNT-TOO-LARGE.png))
9. `PF4` in Phase 1 - `INVALID KEY - PRESS ENTER OR F3` (yellow), loaded account details remain on screen - **PASSED**

### D. Deposit, withdraw, inquiry and frozen rules

| # | Input | Expected message | Balance after | File after (CECI) | Result |
|---|---|---|---|---|---|
| 1 | `1000000001` / `3` / (empty or `500`) | `INQUIRY COMPLETED SUCCESSFULLY` (green) | `$1,000.00` | no change | **PASSED** |
| 2 | `1000000001` / `1` / `250.50` (with `Erase EOF`) | `TRANSACTION COMPLETED SUCCESSFULLY` (green) | `$1,250.50` | `INSPECT` cleans `LOW-VALUES`, balance updated | **PASSED** |
| 3 | `1000000001` / `2` / `900.01` | `ERROR: MINIMUM BALANCE FOR SAVINGS IS 100.00` (red) | `$1,000.00` | no change | **PASSED** ([screenshot](SCREENSHOTS/15-WITHDRAW-MIN-SAVINGS.png)) |
| 4 | `1000000001` / `2` / `900.00` | `TRANSACTION COMPLETED SUCCESSFULLY` (green) | `$100.00` | `0000000100000` -> `0000000010000`, date `20261213` | **PASSED** ([screenshot](SCREENSHOTS/16-WITHDRAW-SAVINGS-SUCCESS.png), [before](SCREENSHOTS/26-CECI-BEFORE-WITHDRAW.png), [after](SCREENSHOTS/27-CECI-AFTER-WITHDRAW.png)) |
| 5 | `1000000003` / `2` / `100.02` | `ERROR: INSUFFICIENT FUNDS` (red) | `$100.01` | no change | **PASSED** ([screenshot](SCREENSHOTS/17-INSUFFICIENT-FUNDS.png)) |
| 6 | `1000000003` / `2` / `100.01` | `TRANSACTION COMPLETED SUCCESSFULLY` (green) | `$0.00` | `0000000010001` -> `0000000000000`, date `20261213` | **PASSED** ([screenshot](SCREENSHOTS/18-WITHDRAW-CHECKING-SUCCESS.png)) |
| 7 | `1000000001` / `1` / `99999999999` | `ERROR: BALANCE OVERFLOW` (red) | `$100.00` | no change (`UNLOCK` verified by next `INQUIRY`) | **PASSED** ([screenshot](SCREENSHOTS/19-BALANCE-OVERFLOW.png)) |
| 8 | `1000000006` / `1` / `1000.10` | `TRANSACTION COMPLETED SUCCESSFULLY` (green) | `$12,346,679.00` | `0001234567890` -> `0001234667900`, date `20261213` | **PASSED** ([screenshot](SCREENSHOTS/20-DEPOSIT-SUCCESS.png), [before](SCREENSHOTS/28-CECI-BEFORE-DEPOSIT.png), [after](SCREENSHOTS/29-CECI-AFTER-DEPOSIT.png)) |
| 9 | `1000000004` / `1` or `2` / `100` | `ACCOUNT IS FROZEN - ONLY INQUIRY ALLOWED` (yellow) | `$950.00` | no change, stays in Phase 1 | **PASSED** ([screenshot](SCREENSHOTS/21-FROZEN-TXN-BLOCKED.png)) |
| 10 | `1000000004` / `3` / (empty) right after D9 | `INQUIRY COMPLETED SUCCESSFULLY` (green) | `$950.00` | no change (`20241201`) | **PASSED** ([screenshot](SCREENSHOTS/22-INQUIRY-SUCCESS.png)) |

### E. File state

1. `CEMT SET FILE(ATMTASK3) CLOSED`, then lookup `1000000001` - `ERROR: FILE IS CLOSED` (red) - **PASSED** ([screenshot](SCREENSHOTS/23-FILE-CLOSED.png))
2. `CEMT SET FILE(ATMTASK3) OPEN DISABLED`, then lookup `1000000001` - `ERROR: FILE IS DISABLED` (red) - **PASSED** ([screenshot](SCREENSHOTS/24-FILE-DISABLED.png))
3. `CEMT SET FILE(ATMTASK3) NOREAD`, then lookup `1000000001` - `VSAM ERROR` (red) on Phase 0 `READ` - **PASSED**
4. `CEMT SET FILE(ATMTASK3) READ ENABLED NOUPDATE`, then Phase 1 action - `VSAM ERROR` (red) on `READ UPDATE`, phase resets to 0 - **PASSED** ([screenshot](SCREENSHOTS/25-VSAM-ERROR.png))
5. `CEMT SET FILE(ATMTASK3) UPDATE` - normal operations restored - **PASSED**

The `REWRITE` error branch (`ERROR: FAILED TO UPDATE RECORD`), `FORMATTIME` error fallback and invalid account type guard are handled in [`ATMTASK3.cbl`](COBOL/ATMTASK3.cbl) but were not triggered manually.

## How to Run

1. **Mapset** - run [`MAPCOMP.jcl`](JCL/MAPCOMP.jcl) to assemble [`JOB3SET.bms`](BMS/JOB3SET.bms) and generate [`JOB3SET.cpy`](COPYBOOK/JOB3SET.cpy).
2. **Copybook** - put [`ATMTASK3.cpy`](COPYBOOK/ATMTASK3.cpy) and [`JOB3SET.cpy`](COPYBOOK/JOB3SET.cpy) into the copybook libraries from `SYSLIB` in [`CICSCOB2.jcl`](JCL/CICSCOB2.jcl).
3. **Compile the program** - run [`CICSCOB2.jcl`](JCL/CICSCOB2.jcl) to compile [`ATMTASK3.cbl`](COBOL/ATMTASK3.cbl) for CICS.
4. **Create and load the VSAM file** - close the file in CICS if it is already defined (`CEMT SET FILE(ATMTASK3) CLOSED`), then run [`DEFKSDS.jcl`](JCL/DEFKSDS.jcl). Check the loaded records in [`SYSOUT.STEP040.txt`](OUTPUT/SYSOUT.STEP040.txt).
5. **Define and install resources** - follow [`CICS-COMMANDS.md`](RDO/CICS-COMMANDS.md) to define the mapset, program, transaction (`ATM3`) and file (`ATMTASK3`).
6. **Open the file** - `CEMT SET FILE(ATMTASK3) OPEN ENABLED`.
7. **Run the transaction** - clear the screen, type `ATM3` and press ENTER.

After each recompile: `CEMT SET PROGRAM(ATMTASK3) NEWCOPY`. After reloading the file with [`DEFKSDS.jcl`](JCL/DEFKSDS.jcl), CEDA definitions do not need to change - just open the file again.

## Key CICS/COBOL Concepts Used

- `EXEC CICS READ` and `EXEC CICS READ ... UPDATE` - read records and lock for update
- `EXEC CICS REWRITE` - update balance and last transaction date (`YYYYMMDD`)
- `EXEC CICS UNLOCK` - release lock when a transaction or rule check rejects the update
- `EXEC CICS ASKTIME` / `FORMATTIME` - retrieve and format current date (`YYYYMMDD`)
- `RESP` / `RESP2` handling for `NORMAL`, `NOTFND`, `NOTOPEN`, `DISABLED`, `MAPFAIL` and other conditions
- `RIDFLD` with a 10-byte key (`ACCT-NUMBER`)
- CICS file definition (`CEDA DEFINE FILE`) - RDO equivalent of an FCT entry
- Dynamic field attribute control in BMS/COBOL to protect/unprotect `ACTION` and `AMOUNT` between Phase 0 and Phase 1
- Symbolic cursor positioning (`MOVE -1 TO fieldL` + `CURSOR`)
- `INSPECT` + `FUNCTION TEST-NUMVAL` + `FUNCTION NUMVAL` with `ON SIZE ERROR` to prevent `U4038` abends on invalid numeric input
- `RETURN TRANSID('ATM3') COMMAREA` for two-phase pseudo-conversational processing
- CECI for checking VSAM records and CEMT for file state and `NEWCOPY`
- IDCAMS `DELETE` / `DEFINE CLUSTER` / `REPRO` / `PRINT`, SORT to build fixed 100-byte records

## Notes

- **CECI `Into(...)` display** - on screen `Into(...)` truncates trailing bytes because of the 30-byte holder name, showing the first 9 balance digits; full 100-byte records with updated dates are in [`BANK.ACCT.BEFORE.txt`](DATA/BANK.ACCT.BEFORE.txt) and [`BANK.ACCT.AFTER.txt`](DATA/BANK.ACCT.AFTER.txt).
- **File must be closed in CICS** before running [`DEFKSDS.jcl`](JCL/DEFKSDS.jcl), otherwise `DELETE` fails with "allocated to another job or user" and `DEFINE` fails with "duplicate data set name".
- **AFTER data** depends on the order of test steps - [`BANK.ACCT.AFTER.txt`](DATA/BANK.ACCT.AFTER.txt) shows the result of running the final test sequence (`1000000001` withdraw to `$100.00`, `1000000003` withdraw to `$0.00`, `1000000006` deposit to `$12,346,679.00`).
- Tested manually on a 3270 terminal emulator connected to a z/OS CICS region.
