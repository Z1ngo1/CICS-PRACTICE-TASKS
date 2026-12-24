# Task 4 - Flight Reservation Management (CICS + COBOL + BMS + VSAM KSDS)

## Overview

Pseudo-conversational CICS application in COBOL (`FLT4` / `FLIGHT4`) with a BMS map (`JOB4SET` / `JOB4MAP`) and VSAM KSDS file (`Z73460.TASK4.CICS.FLIGHTS.MASTER`) for flight lookup, seat inquiry, booking, and cancellation.

## Files

| Folder | Contents |
|---|---|
| [BMS](BMS) | [JOB4SET.bms](BMS/JOB4SET.bms) - BMS mapset definition (`JOB4SET` / `JOB4MAP`) |
| [COBOL](COBOL) | [FLIGHT4.cbl](COBOL/FLIGHT4.cbl) - main CICS COBOL program |
| [COPYBOOK](COPYBOOK) | [FLIGHT4.cpy](COPYBOOK/FLIGHT4.cpy), [JOB4SET.cpy](COPYBOOK/JOB4SET.cpy) - VSAM record layout and BMS symbolic map |
| [DATA](DATA) | [CICS.FLIGHTS.MASTER.BEFORE](DATA/CICS.FLIGHTS.MASTER.BEFORE), [CICS.FLIGHTS.MASTER.AFTER](DATA/CICS.FLIGHTS.MASTER.AFTER) - initial and post-test VSAM data |
| [JCL](JCL) | [DEFKSDS.jcl](JCL/DEFKSDS.jcl), [MAPCOMP.jcl](JCL/MAPCOMP.jcl), [CICSCOB2.jcl](JCL/CICSCOB2.jcl) - VSAM define/load, BMS assembly, COBOL/CICS compile |
| [OUTPUT](OUTPUT) | [SYSOUT.STEP010.txt](OUTPUT/SYSOUT.STEP010.txt) - [SYSOUT.STEP040.txt](OUTPUT/SYSOUT.STEP040.txt) - compile/link job outputs |
| [RDO](RDO) | [CICS-COMMANDS.md](RDO/CICS-COMMANDS.md) - CEDA/CEMT/CECI commands used to define, install, and verify resources |
| [SCREENSHOTS](SCREENSHOTS) | [01](SCREENSHOTS/01-INITIAL-SCREEN.png) - [24](SCREENSHOTS/24-CECI-AFTER-BOOK.png).png - 3270 terminal screenshots from manual testing |

## Screen Fields

Map `JOB4MAP` in mapset [JOB4SET.bms](BMS/JOB4SET.bms):

| Field | Length | Attribute | Description |
|---|---|---|---|
| `FLGHTNUM` | 8 | UNPROT, FSET, IC | Flight number input (`AANNNN` format, 6-byte VSAM key) |
| `ROUTE` | 3 | PROT | Origin airport code (e.g., `JFK`) |
| `ROUTETO` | 3 | PROT | Destination airport code (e.g., `LAX`) |
| `DEPART` | 8 | PROT | Departure date (`YYYYMMDD`) |
| `DEPARTAT` | 4 | PROT | Departure time (`HHMM`) |
| `AIRCRAFT` | 4 |
