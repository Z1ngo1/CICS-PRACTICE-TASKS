# CICS Setup (RDO, CEMT, CECI)

Resources defined through CEDA for the ATM3 transaction, plus CEMT and CECI
commands used to run and test it.

## Mapset

Physical map and symbolic map were already generated via JCL beforehand,
this just registers mapset `JOB3SET` (map `JOB3MAP`) with CICS.

```
CEDA DEFINE MAPSET(JOB3SET) GROUP(ZXPRDO)
```

## Program

Registers the COBOL program that implements the ATM3 transaction logic.

```
CEDA DEFINE PROGRAM(ATMTASK3) GROUP(ZXPRDO) LANGUAGE(COBOL)
```

## Transaction

Registers the transaction ID and links it to its program.

```
CEDA DEFINE TRANSACTION(ATM3) GROUP(ZXPRDO) PROGRAM(ATMTASK3)
```

## File

Registers the VSAM KSDS with CICS. This is the RDO equivalent of an FCT
entry. The program uses the file name `ATMTASK3` in `READ`, `REWRITE` and
`UNLOCK`; CICS links this name to the real dataset through `DSNAME`.

```
CEDA DEFINE FILE(ATMTASK3) GROUP(ZXPRDO)
     DSNAME(Z73460.TASK3.CICS.BANK.ACCT)
     RECORDFORMAT(F)
     READ(YES) UPDATE(YES)
     ADD(NO) DELETE(NO) BROWSE(NO)
```

| Attribute | Value | Why |
|---|---|---|
| `READ` | `YES` | program reads account records |
| `UPDATE` | `YES` | needed for `READ UPDATE` and `REWRITE` (balance, last txn date) |
| `ADD` / `DELETE` / `BROWSE` | `NO` | program never adds, deletes or browses records |
| `RECORDFORMAT` | `F` | all records are 100 bytes |

## Install

```
# All at once
CEDA INSTALL GROUP(ZXPRDO)

# Or individually
CEDA INSTALL MAPSET(JOB3SET) GROUP(ZXPRDO)
CEDA INSTALL PROGRAM(ATMTASK3) GROUP(ZXPRDO)
CEDA INSTALL TRANSACTION(ATM3) GROUP(ZXPRDO)
CEDA INSTALL FILE(ATMTASK3) GROUP(ZXPRDO)
```

## Verify

```
CEDA DISPLAY GROUP(ZXPRDO)
CEMT INQUIRE FILE(ATMTASK3)
```

`CEDA DISPLAY` confirms that the mapset, program, transaction and file are
in the group. `CEMT INQUIRE FILE` shows the current file state
(open/closed, enabled/disabled, read/update).

## Useful CEMT Commands

```
# Close the file before reloading it with IDCAMS (DELETE/DEFINE/REPRO)
CEMT SET FILE(ATMTASK3) CLOSED

# Open and enable the file again after reloading
CEMT SET FILE(ATMTASK3) OPEN ENABLED

# Disable the file (used to test 'ERROR: FILE IS DISABLED')
CEMT SET FILE(ATMTASK3) DISABLED

# Block read or update access (used to test 'VSAM ERROR' on READ / READ UPDATE)
CEMT SET FILE(ATMTASK3) NOREAD
CEMT SET FILE(ATMTASK3) NOUPDATE

# Restore read and update access after negative tests
CEMT SET FILE(ATMTASK3) READ UPDATE

# Load the new version of the program after each recompile
CEMT SET PROGRAM(ATMTASK3) NEWCOPY

# Load the new version of the mapset after each reassemble
CEMT SET MAPSET(JOB3SET) NEWCOPY
```

## Check Records (CECI)

Reads one record without a program. Used during tests to verify balance and
last transaction date after deposits, withdrawals and inquiries.

```
CECI READ FILE(ATMTASK3) RIDFLD(1000000001)
```

Press ENTER twice. The record is shown in `INTO(...)`. Right after the
30-byte holder name you can see the 13-byte balance (2 implied decimals),
status (`A`/`F`/`C`), type (`S`/`C`), and 8-byte date (`YYYYMMDD`),
e.g. `0000000100000AS20250115`.
Do not add `UPDATE` in CECI - it would lock the record.
