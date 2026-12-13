       01  JOB3MAPI.
           02  FILLER PIC X(12).
           02  ACCNBRL    COMP  PIC  S9(4).
           02  ACCNBRF    PICTURE X.
           02  FILLER REDEFINES ACCNBRF.
             03 ACCNBRA    PICTURE X.
           02  FILLER   PICTURE X(2).
           02  ACCNBRI  PIC X(10).
           02  ACCHLDRL    COMP  PIC  S9(4).
           02  ACCHLDRF    PICTURE X.
           02  FILLER REDEFINES ACCHLDRF.
             03 ACCHLDRA    PICTURE X.
           02  FILLER   PICTURE X(2).
           02  ACCHLDRI  PIC X(30).
           02  ACCTYPEL    COMP  PIC  S9(4).
           02  ACCTYPEF    PICTURE X.
           02  FILLER REDEFINES ACCTYPEF.
             03 ACCTYPEA    PICTURE X.
           02  FILLER   PICTURE X(2).
           02  ACCTYPEI  PIC X(1).
           02  ACCSTATL    COMP  PIC  S9(4).
           02  ACCSTATF    PICTURE X.
           02  FILLER REDEFINES ACCSTATF.
             03 ACCSTATA    PICTURE X.
           02  FILLER   PICTURE X(2).
           02  ACCSTATI  PIC X(1).
           02  CURBALL    COMP  PIC  S9(4).
           02  CURBALF    PICTURE X.
           02  FILLER REDEFINES CURBALF.
             03 CURBALA    PICTURE X.
           02  FILLER   PICTURE X(2).
           02  CURBALI  PIC X(18).
           02  ACTIONL    COMP  PIC  S9(4).
           02  ACTIONF    PICTURE X.
           02  FILLER REDEFINES ACTIONF.
             03 ACTIONA    PICTURE X.
           02  FILLER   PICTURE X(2).
           02  ACTIONI  PIC X(1).
           02  AMOUNTL    COMP  PIC  S9(4).
           02  AMOUNTF    PICTURE X.
           02  FILLER REDEFINES AMOUNTF.
             03 AMOUNTA    PICTURE X.
           02  FILLER   PICTURE X(2).
           02  AMOUNTI  PIC X(13).
           02  MSGL    COMP  PIC  S9(4).
           02  MSGF    PICTURE X.
           02  FILLER REDEFINES MSGF.
             03 MSGA    PICTURE X.
           02  FILLER   PICTURE X(2).
           02  MSGI  PIC X(55).
       01  JOB3MAPO REDEFINES JOB3MAPI.
           02  FILLER PIC X(12).
           02  FILLER PICTURE X(3).
           02  ACCNBRC    PICTURE X.
           02  ACCNBRH    PICTURE X.
           02  ACCNBRO  PIC X(10).
           02  FILLER PICTURE X(3).
           02  ACCHLDRC    PICTURE X.
           02  ACCHLDRH    PICTURE X.
           02  ACCHLDRO  PIC X(30).
           02  FILLER PICTURE X(3).
           02  ACCTYPEC    PICTURE X.
           02  ACCTYPEH    PICTURE X.
           02  ACCTYPEO  PIC X(1).
           02  FILLER PICTURE X(3).
           02  ACCSTATC    PICTURE X.
           02  ACCSTATH    PICTURE X.
           02  ACCSTATO  PIC X(1).
           02  FILLER PICTURE X(3).
           02  CURBALC    PICTURE X.
           02  CURBALH    PICTURE X.
           02  CURBALO  PIC X(18).
           02  FILLER PICTURE X(3).
           02  ACTIONC    PICTURE X.
           02  ACTIONH    PICTURE X.
           02  ACTIONO  PIC X(1).
           02  FILLER PICTURE X(3).
           02  AMOUNTC    PICTURE X.
           02  AMOUNTH    PICTURE X.
           02  AMOUNTO  PIC X(13).
           02  FILLER PICTURE X(3).
           02  MSGC    PICTURE X.
           02  MSGH    PICTURE X.
           02  MSGO  PIC X(55).
