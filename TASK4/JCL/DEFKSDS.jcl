//DEFKSDS  JOB (123),'IDCAMS',CLASS=A,MSGCLASS=A,MSGLEVEL=(1,1),
//             NOTIFY=&SYSUID
//**********************************************************************
//* TASK4: CREATE AND LOAD FLIGHTS VSAM KSDS (FLIGHT4)                 *
//* STEP010 - DELETE OLD CLUSTER IF EXISTS, DEFINE NEW KSDS            *
//* STEP020 - SORT INLINE DATA BY KEY INTO TEMP PS FILE (LRECL=100)    *
//*           SKIPPED IF STEP010 RC != 0                               *
//* STEP030 - LOAD TEMP PS FILE INTO KSDS VIA IDCAMS REPRO             *
//*           SKIPPED IF ANY PREVIOUS STEP RC != 0                     *
//* STEP040 - PRINT KSDS CONTENT TO SYSPRINT TO CHECK THE LOAD         *
//**********************************************************************
//**********************************************************************
//* DELETE OLD CLUSTER (SET MAXCC=0 - NO ERROR IF NOT FOUND)           *
//* DEFINE KSDS: KEY = FLT-NUMBER (6 BYTES, OFFSET 0), REC = 100 BYTES *
//**********************************************************************
//STEP010  EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  DELETE Z73460.TASK4.CICS.FLIGHTS.MASTER PURGE CLUSTER
  SET MAXCC = 0
  DEFINE CLUSTER (NAME(Z73460.TASK4.CICS.FLIGHTS.MASTER) -
  RECORDSIZE(100 100)       -
          TRACKS(1 1)               -
          KEYS(6 0)                 -
          FREESPACE(10 20)          -
          SHAREOPTIONS(2 3)         -
          INDEXED)                  -
  DATA (NAME(Z73460.TASK4.CICS.FLIGHTS.MASTER.DATA)) -
  INDEX (NAME(Z73460.TASK4.CICS.FLIGHTS.MASTER.INDEX))
/*
//**********************************************************************
//* BYPASSED IF STEP010 RC != 0                                        *
//* SORT BY FLT-NUMBER (REPRO INTO KSDS NEEDS ASCENDING KEYS)          *
//* PAD 80-BYTE INLINE RECORDS WITH 20 SPACES TO 100 BYTES             *
//* FIELDS: FLT(6) ORIG(3) DEST(3) DATE(8) TIME(4) TOT(3) AVAIL(3)     *
//*         STAT(1) AIRCRAFT(4) FILLER(65)                             *
//**********************************************************************
//STEP020  EXEC PGM=SORT,COND=(0,NE)
//SYSOUT   DD SYSOUT=*
//SORTIN   DD *
AA1234JFKLAX202503150800180165S73W
AA5678ORDMIA202503151330120120SD95
AA9900LASMIA202503152200100000S737
AF2341CDGORD202503151145300260SA388
BA0012LHRLAX202503160900350320SB77
DL1111JFKORD202503150700250110SD95
DL9900ATLDFW202503141200200200DAMD
LH7823FRTSYD202503180600420400SB748
SW3399DALORD202503141800180000CCRJ
UA4567SFOORD202503151500150030CA321
XX0001JFKLAX202503150800100050X737
/*
//SORTOUT  DD DSN=&&TEMP,
//            DISP=(NEW,PASS,DELETE),
//            SPACE=(TRK,(1,1),RLSE),
//            DCB=(DSORG=PS,RECFM=FB,LRECL=100)
//SYSIN    DD *
  SORT FIELDS=(1,6,CH,A)
  OUTREC BUILD=(1,80,20X)
/*
//**********************************************************************
//* BYPASSED IF ANY PREVIOUS STEP RC != 0                              *
//* REPRO COPIES SORTED RECORDS FROM INDD INTO KSDS OUTDD              *
//**********************************************************************
//STEP030  EXEC PGM=IDCAMS,COND=(0,NE)
//SYSPRINT DD SYSOUT=*
//INDD     DD DSN=&&TEMP,DISP=(OLD,DELETE)
//OUTDD    DD DSN=Z73460.TASK4.CICS.FLIGHTS.MASTER,DISP=SHR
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
  PRINT INDATASET(Z73460.TASK4.CICS.FLIGHTS.MASTER) CHARACTER
/*
//
