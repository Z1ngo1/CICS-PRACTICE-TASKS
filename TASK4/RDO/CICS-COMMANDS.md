# CICS Setup (RDO, CEMT, CECI)

Resources defined through CEDA for the FLT4 transaction, plus CEMT and CECI
commands used to run and test it.

## Mapset

Physical map and symbolic map were already generated via JCL beforehand,
this just registers mapset `JOB4SET` (map `JOB4MAP`) with CICS.

```
CEDA DEFINE MAPSET(JOB4SET) GROUP(ZXPRDO)
```

## Program

Registers the COBOL program that implements the FLT4 transaction logic.

```
CEDA DEFINE PROGRAM(FLIGHT4) GROUP(ZXPRDO) LANGUAGE(COBOL)
```

## Transaction

Registers the transaction ID and links it to its program.

```
CEDA DEFINE TRANSACTION(FLT4) GROUP(ZXPRDO) PROGRAM(FLIGHT4)
```

## File

Registers the VSAM KSDS with CICS. This is the RDO equivalent of an FCT
entry. The program uses the file name `FLIGHT4` in `READ`, `REWRITE` and
`UNLOCK`; CICS links this name to the real dataset through `DSNAME`.

```
CEDA DEFINE FILE(FLIGHT4) GROUP(ZXPRDO)
     DSNAME(Z73460.TASK4.CICS.FLIGHTS.MASTER)
     RECORDFORMAT(F)
     READ(YES) UPDATE(YES)
     ADD(NO) DELETE(NO) BROWSE(NO)
```

| Attribute | Value | Why |
|---|---|---|
| `READ` | `YES` | program reads flight records |
| `UPDATE` | `YES` | needed for `READ UPDATE` and `REWRITE` (available seats) |
| `ADD` / `DELETE` / `BROWSE` | `NO` | program never adds, deletes or browses records |
| `RECORDFORMAT` | `F` | all records are 100 bytes |

## Install

```
# All at once
CEDA INSTALL GROUP(ZXPRDO)

# Or individually
CEDA INSTALL MAPSET(JOB4SET) GROUP(ZXPRDO)
CEDA INSTALL PROGRAM(FLIGHT4) GROUP(ZXPRDO)
CEDA INSTALL TRANSACTION(FLT4) GROUP(ZXPRDO)
CEDA INSTALL FILE(FLIGHT4) GROUP(ZXPRDO)
```

## Verify

```
CEDA DISPLAY GROUP(ZXPRDO)
CEMT INQUIRE FILE(FLIGHT4)
```

`CEDA DISPLAY` confirms that the mapset, program, transaction and file are
in the group. `CEMT INQUIRE FILE` shows the current file state
(open/closed, enabled/disabled, read/update).

## Useful CEMT Commands

```
# Close the file before reloading it with IDCAMS (DELETE/DEFINE/REPRO)
CEMT SET FILE(FLIGHT4) CLOSED

# Open and enable the file again after reloading
CEMT SET FILE(FLIGHT4) OPEN ENABLED

# Disable the file (used to test 'ERROR: FILE IS DISABLED')
CEMT SET FILE(FLIGHT4) DISABLED

# Block read or update access (used to test 'VSAM ERROR' on READ / READ UPDATE)
CEMT SET FILE(FLIGHT4) NOREAD
CEMT SET FILE(FLIGHT4) NOUPDATE

# Restore read and update access after negative tests
CEMT SET FILE(FLIGHT4) READ UPDATE

# Load the new version of the program after each recompile
CEMT SET PROGRAM(FLIGHT4) NEWCOPY

# Load the new version of the mapset after each reassemble
CEMT SET PROG(JOB4SET) NEWCOPY
```

## Check Records (CECI)

Reads one record without a program. Used during tests to verify available
seat counts after booking, cancellation and inquiry operations.

```
CECI READ FILE(FLIGHT4) RIDFLD(AA1234)
```

Press ENTER twice. The record is shown in `INTO(...)`. Right after the
6-byte flight number, 6-byte route (`JFKLAX`) and 12-byte departure
date/time (`YYYYMMDDHHMM`), you can see the 3-byte total seats, 3-byte
available seats, status (`S`/`D`/`C`), and 4-byte aircraft type,
e.g. `AA1234JFKLAX202503150800180165S73W`.
Do not add `UPDATE` in CECI unless you intend to rewrite the record - it
locks the record until rewritten or released.
