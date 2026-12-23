       01  JOB4MAPI.
           02  FILLER PIC X(12).
           02  FLGHTNUML    COMP  PIC  S9(4).
           02  FLGHTNUMF    PICTURE X.
           02  FILLER REDEFINES FLGHTNUMF.
             03 FLGHTNUMA    PICTURE X.
           02  FILLER   PICTURE X(2).
           02  FLGHTNUMI  PIC X(8).
           02  ROUTEL    COMP  PIC  S9(4).
           02  ROUTEF    PICTURE X.
           02  FILLER REDEFINES ROUTEF.
             03 ROUTEA    PICTURE X.
           02  FILLER   PICTURE X(2).
           02  ROUTEI  PIC X(3).
           02  ROUTETOL    COMP  PIC  S9(4).
           02  ROUTETOF    PICTURE X.
           02  FILLER REDEFINES ROUTETOF.
             03 ROUTETOA    PICTURE X.
           02  FILLER   PICTURE X(2).
           02  ROUTETOI  PIC X(3).
           02  DEPARTL    COMP  PIC  S9(4).
           02  DEPARTF    PICTURE X.
           02  FILLER REDEFINES DEPARTF.
             03 DEPARTA    PICTURE X.
           02  FILLER   PICTURE X(2).
           02  DEPARTI  PIC X(8).
           02  DEPARTATL    COMP  PIC  S9(4).
           02  DEPARTATF    PICTURE X.
           02  FILLER REDEFINES DEPARTATF.
             03 DEPARTATA    PICTURE X.
           02  FILLER   PICTURE X(2).
           02  DEPARTATI  PIC X(4).
           02  AIRCRAFTL    COMP  PIC  S9(4).
           02  AIRCRAFTF    PICTURE X.
           02  FILLER REDEFINES AIRCRAFTF.
             03 AIRCRAFTA    PICTURE X.
           02  FILLER   PICTURE X(2).
           02  AIRCRAFTI  PIC X(4).
           02  TOTALSTL    COMP  PIC  S9(4).
           02  TOTALSTF    PICTURE X.
           02  FILLER REDEFINES TOTALSTF.
             03 TOTALSTA    PICTURE X.
           02  FILLER   PICTURE X(2).
           02  TOTALSTI  PIC X(3).
           02  AVAILBSTL    COMP  PIC  S9(4).
           02  AVAILBSTF    PICTURE X.
           02  FILLER REDEFINES AVAILBSTF.
             03 AVAILBSTA    PICTURE X.
           02  FILLER   PICTURE X(2).
           02  AVAILBSTI  PIC X(3).
           02  BOOKEDSTL    COMP  PIC  S9(4).
           02  BOOKEDSTF    PICTURE X.
           02  FILLER REDEFINES BOOKEDSTF.
             03 BOOKEDSTA    PICTURE X.
           02  FILLER   PICTURE X(2).
           02  BOOKEDSTI  PIC X(3).
           02  FLSTATUSL    COMP  PIC  S9(4).
           02  FLSTATUSF    PICTURE X.
           02  FILLER REDEFINES FLSTATUSF.
             03 FLSTATUSA    PICTURE X.
           02  FILLER   PICTURE X(2).
           02  FLSTATUSI  PIC X(1).
           02  ACTIONL    COMP  PIC  S9(4).
           02  ACTIONF    PICTURE X.
           02  FILLER REDEFINES ACTIONF.
             03 ACTIONA    PICTURE X.
           02  FILLER   PICTURE X(2).
           02  ACTIONI  PIC 9(1).
           02  NUMOFPASL    COMP  PIC  S9(4).
           02  NUMOFPASF    PICTURE X.
           02  FILLER REDEFINES NUMOFPASF.
             03 NUMOFPASA    PICTURE X.
           02  FILLER   PICTURE X(2).
           02  NUMOFPASI  PIC X(3).
           02  MSGL    COMP  PIC  S9(4).
           02  MSGF    PICTURE X.
           02  FILLER REDEFINES MSGF.
             03 MSGA    PICTURE X.
           02  FILLER   PICTURE X(2).
           02  MSGI  PIC X(50).
       01  JOB4MAPO REDEFINES JOB4MAPI.
           02  FILLER PIC X(12).
           02  FILLER PICTURE X(3).
           02  FLGHTNUMC    PICTURE X.
           02  FLGHTNUMH    PICTURE X.
           02  FLGHTNUMO  PIC X(8).
           02  FILLER PICTURE X(3).
           02  ROUTEC    PICTURE X.
           02  ROUTEH    PICTURE X.
           02  ROUTEO  PIC X(3).
           02  FILLER PICTURE X(3).
           02  ROUTETOC    PICTURE X.
           02  ROUTETOH    PICTURE X.
           02  ROUTETOO  PIC X(3).
           02  FILLER PICTURE X(3).
           02  DEPARTC    PICTURE X.
           02  DEPARTH    PICTURE X.
           02  DEPARTO  PIC X(8).
           02  FILLER PICTURE X(3).
           02  DEPARTATC    PICTURE X.
           02  DEPARTATH    PICTURE X.
           02  DEPARTATO  PIC X(4).
           02  FILLER PICTURE X(3).
           02  AIRCRAFTC    PICTURE X.
           02  AIRCRAFTH    PICTURE X.
           02  AIRCRAFTO  PIC X(4).
           02  FILLER PICTURE X(3).
           02  TOTALSTC    PICTURE X.
           02  TOTALSTH    PICTURE X.
           02  TOTALSTO  PIC X(3).
           02  FILLER PICTURE X(3).
           02  AVAILBSTC    PICTURE X.
           02  AVAILBSTH    PICTURE X.
           02  AVAILBSTO  PIC X(3).
           02  FILLER PICTURE X(3).
           02  BOOKEDSTC    PICTURE X.
           02  BOOKEDSTH    PICTURE X.
           02  BOOKEDSTO  PIC X(3).
           02  FILLER PICTURE X(3).
           02  FLSTATUSC    PICTURE X.
           02  FLSTATUSH    PICTURE X.
           02  FLSTATUSO  PIC X(1).
           02  FILLER PICTURE X(3).
           02  ACTIONC    PICTURE X.
           02  ACTIONH    PICTURE X.
           02  ACTIONO  PIC X(1).
           02  FILLER PICTURE X(3).
           02  NUMOFPASC    PICTURE X.
           02  NUMOFPASH    PICTURE X.
           02  NUMOFPASO  PIC X(3).
           02  FILLER PICTURE X(3).
           02  MSGC    PICTURE X.
           02  MSGH    PICTURE X.
           02  MSGO  PIC X(50).
