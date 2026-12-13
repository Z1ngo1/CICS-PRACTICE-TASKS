//DEFKSDS  JOB (123),'IDCAMS',CLASS=A,MSGCLASS=A,MSGLEVEL=(1,1),
//             NOTIFY=&SYSUID
//**********************************************************************
//* TASK3: CREATE AND LOAD BANK ACCOUNTS VSAM KSDS (ATMTASK3)          *
//* STEP010 - DELETE OLD CLUSTER IF EXISTS, DEFINE NEW KSDS            *
//* STEP020 - SORT INLINE DATA BY KEY INTO TEMP PS FILE (LRECL=100)    *
//*           SKIPPED IF STEP010 RC != 0                               *
//* STEP030 - LOAD TEMP PS FILE INTO KSDS VIA IDCAMS REPRO             *
//*           SKIPPED IF ANY PREVIOUS STEP RC != 0                     *
//* STEP040 - PRINT KSDS CONTENT TO SYSPRINT TO CHECK THE LOAD         *
//**********************************************************************
//**********************************************************************
//* DELETE OLD CLUSTER (SET MAXCC=0 - NO ERROR IF NOT FOUND)           *
//* DEFINE KSDS: KEY = ACCT-NUM (10 BYTES, OFFSET 0), REC = 100 BYTES  *
//**********************************************************************
//STEP010  EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  DELETE Z73460.TASK3.CICS.BANK.ACCT PURGE CLUSTER
  SET MAXCC = 0
  DEFINE CLUSTER (NAME(Z73460.TASK3.CICS.BANK.ACCT) -
          RECORDSIZE(100 100)       -
          TRACKS(1 1)               -
          KEYS(10 0)                -
          FREESPACE(10 20)          -
          SHAREOPTIONS(2 3)         -
          INDEXED)                  -
  DATA (NAME(Z73460.TASK3.CICS.BANK.ACCT.DATA)) -
  INDEX (NAME(Z73460.TASK3.CICS.BANK.ACCT.INDEX))
/*
//**********************************************************************
//* BYPASSED IF STEP010 RC != 0                                        *
//* SORT BY ACCT-NUM (REPRO INTO KSDS NEEDS ASCENDING KEYS)            *
//* PAD 80-BYTE INLINE RECORDS WITH 20 SPACES TO 100 BYTES             *
//* FIELDS: ACCT(10) NAME(30) BAL(13) STAT(1) TYPE(1) DATE(8) FIL(37)  *
//**********************************************************************
//STEP020  EXEC PGM=SORT,COND=(0,NE)
//SYSOUT   DD SYSOUT=*
//SORTIN   DD *
1000000001JOHN SMITH                    0000000100000AS20250115
1000000002MARIA GARCIA                  0000001250050CS20250215
1000000003ROBERT JOHNSON                0000000010001AC20250120
1000000004LISA ANDERSON                 0000000095000FS20241201
1000000005JAMES WILSON                  0000000000000CC20240601
1000000006MICHAEL BROWN                 0001234567890AS20250301
/*
//SORTOUT  DD DSN=&&TEMP,
//            DISP=(NEW,PASS,DELETE),
//            SPACE=(TRK,(1,1),RLSE),
//            DCB=(DSORG=PS,RECFM=FB,LRECL=100)
//SYSIN    DD *
  SORT FIELDS=(1,10,CH,A)
  OUTREC BUILD=(1,80,20X)
/*
//**********************************************************************
//* BYPASSED IF ANY PREVIOUS STEP RC != 0                              *
//* REPRO COPIES SORTED RECORDS FROM INDD INTO KSDS OUTDD              *
//**********************************************************************
//STEP030  EXEC PGM=IDCAMS,COND=(0,NE)
//SYSPRINT DD SYSOUT=*
//INDD     DD DSN=&&TEMP,DISP=(OLD,DELETE)
//OUTDD    DD DSN=Z73460.TASK3.CICS.BANK.ACCT,DISP=SHR
//SYSIN    DD *
  REPRO INFILE(INDD) -
        OUTFILE(OUTDD)
/*
//**********************************************************************
//* BYPASSED IF ANY PREVIOUS STEP RC != 0                              *
//* PRINT ALL KSDS RECORDS IN CHARACTER FORMAT (CHECK RESULT IN SPOOL) *
//**********************************************************************
//STEP040  EXEC PGM=IDCAMS,COND=(0,NE)
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  PRINT INDATASET(Z73460.TASK3.CICS.BANK.ACCT) CHARACTER
/*
//
