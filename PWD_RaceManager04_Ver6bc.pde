/* * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * 
* PINEWOOD DERBY RACE MANAGER 4-Lane                                              Version 6.2  6/27/2024 *
* Created by: W. van Leeuwen (Billv923@outlook.com)                                                      *
*                                                                                                        *
* This sketch provides the race management features that work in conjunction with the author's Arduino   *
* UNO microcontroller based pinewood derby 4-lane timer running software package PWD_ETTimer04-Ver6.ino. *
* It provides for: (1) importing the user's race roster and generating the race plan, (2) controlling    *
* the timer hardware during the race, (3) saving the race results and creating the race results and      *
* standings reports at completion of the race. Race plans are generated using the "Partial Perfect-N"    *
* (PPN) concept where all racers run once on each lane and against different racers each time as         *
* determined by the number of racers in the group.                                                       *
*                                                                                                        *
* NOTE: This program requires the user to provide a roster file in comma-separated values (.csv) format  *
*       containing the racer names and car numbers. The program will use the roster file to create a     *
*       race plan using the PPN Table. Refer to the user manual for the required roster data file format.*
* * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * */
   
  import processing.serial.*;                        //Use the serial library
  import static javax.swing.JOptionPane.*;           //Use the option box dialog library

//Variables
  int PageSelect = 1;                                //1=Setup page, 2=Race page, 3=View/Print page
  int Num_Lanes = 4;                                 //Number of lanes
  int h, i, j, k, n, x, y;                           //Working integer variables
  int L1, L2, L3, L4;                                //Working Lane car number variables
  int R1, R2, R3, R4;                                //Working Racer Number variables
  int Pl;                                            //Working Racer Place variable
  int Rx = 250;                                      //Default Background color Red value
  int Gx = 250;                                      //Default Background color Green value
  int Bx = 150;                                      //Default Background color Blue value
  int Ry = 140;                                      //Racing Screen Background color Red value
  int Gy = 200;                                      //Racing Screen Background color Green value
  int By = 230;                                      //Racing Screen Background color Blue value
  int Rz = 170;                                      //Result Screen Background color Red value
  int Gz = 250;                                      //Result Screen Background color Green value
  int Bz = 150;                                      //Result Screen Background color Blue value
  int Rw = 230;                                      //Times Screen Background color Red value
  int Gw = 220;                                      //Times Screen Background color Green value
  int Bw = 180;                                      //Times Screen Background color Blue value
  int Yr, Mo, Day, Hr, Min;                          //Integer variables for creating date-time based filename
  int Race_State = 0;                                //0=Not Ready, 1=Ready, 2=Racing, 3=Finished, 4=Complete
  int HeatNum = 0;                                   //Heat (race) number
  int Racers;                                        //Total number of racers in roster
  int MaxRacers = 50;                                //Maximum number of racers allowed
  int Max_Heats = 50;                                //Maximum number of heats allowed
  int Heat_Number = 0;                               //Heat number selected/displayed
  int [] Place = new int[4];                         //Array for storing lane finish order
  int [] Car = new int[4];                           //Array for storing car assignment to lanes
  int Total_Heats;                                   //Total number of heats in the race plan
  int Index1 = -1;                                   //Variable - Table row index pointer
  int Index2 = -1;                                   //Variable - Table row index pointer
  int Alltime_Index = 0;                             //Alltime fastest times table index
  int Itime1, Itime2;                                //Integer time variables used to calculate total time
  int [] kar = new int[50];                          //Temp array used to check repeat car numbers
  int lf = 10;                                       //ASCII Line feed
  int ScaleFactor = 25;                              //Pinewood car scale factor (1/25 scale)
  boolean RosterFile_Selected = false;               //Denotes when user has selected a Roster file to use
  boolean RosterLoadedflag = false;                  //Denotes when user has loaded a roster file
  boolean Errorflag1 = false;                        //Denotes when an error  has been detected
  boolean Errorflag2 = false;                        //Denotes when an error  has been detected
  boolean PlanCreatedflag = false;                   //Denotes when user has created a race plan
  boolean ComPort_Avail = false;                     //Denotes when com port is available. Default to false
  boolean ComSelectedflag = false;                   //Denotes when com port has been selected
  boolean Rerunflag = false;                         //Used to indicate when Rerun Button is to be active
  boolean NextHeatflag = true;                       //Used to indicate when Next Heat button is to be active
  boolean RaceCompflag = false;                      //Used to indicate when all heats have been completed
  boolean AllHeatsRanflag = false;                   //Used to indicate when all heats have been ran
  boolean [] Mask = new boolean[4];                  //Array for storing lane mask status
  boolean [] Heat_Comp = new boolean[50];            //Array for storing completion state (true/false) of each heat
  boolean Gaterelflag = false;                       //Gate release flag
  boolean RaceResultsAvailflag = false;              //Denotes when race results are available
  boolean ResultsReportCreated = false;              //Denotes when race results report has been generated
  boolean StandingsAvailflag = false;                //Denotes when race standings are available
  boolean GrpStdngsAvailflag = false;                //Denotes when group standings are available
  boolean Sortflag;                                  //Used in standings table sort routines
  boolean Throwoutflag;                              //Set to TRUE when worst time is to be thrown out
  boolean KmhFlag;                                   //Set to TRUE when speed is diaplayed in Km/h
  float [] Time = new float[4];                      //Array for storing current lane time values
  float [] Speed = new float[4];                     //Array for storing current lane speed values
  float Time1, Time2, Time3, Time4;                  //Variables for temp storage of time values
  float Speed1, Speed2;                              //Variable used in speed calculations
  float Tracklength;                                 //Track length in feet
  float Value;                                       //Floating point variable
  String RP_Text1 = "|Lane| Name                     |  Car# |"; //Race plan report header text
  String RP_Text2 = "-----------------------------------------"; //Race plan report header text
  String RP_Text3;                                   //Results Rpt header string
  String RP_Text3a = "|Lane| Name                     |  Car# |Place|  Time  |"; //Results Rpt header text
  String RP_Text3b = "  MPH  |";                     //Results Rpt MPH header text
  String RP_Text3c = " Km/h  |";                     //Results Rpt Kmh header text
  String RP_Text4 = "----------------------------------------------------------------"; //Report header text
  String RP_Text5;                                   //Standings Rpt header string
  String RP_Text5a = "|Pos.| Car#| Name                   |     Group     | Avg Time |Avg "; //Standings Rpt header text
  String RP_Text5b = "MPH |";                        //Standings Rpt MPH header text
  String RP_Text5c = "Km/h|";                        //Standings Rpt Kmh header text
  String RP_Text6 = "-------------------------------------------------------------------------"; //Standings Rpt header text
  String RP_Title;                                   //String variable for Report title
  String RP_Header = "";                             //String variable for Race Plan header text
  String Roster_Filename = "";                       //String variable for the User's Roster data file name
  String Filename1;                                  //String variable for the Race Plan file name in rtf format
  String Filename2;                                  //String variable for the Race Results file name in csv format
  String Filename3;                                  //String variable for the Overall Race Standing file name in csv format
  String Filename4;                                  //String variable for the Group Race Standing file name in csv format
  String Filename5;                                  //String variable for the Race Results report file namein rtf format
  String Filename6;                                  //String variable for the Race Standings report file namein rtf format
  String Filename7;                                  //Used to store file path/name of the today's fastest times
  String File_Path;                                  //String variable for the default file path
  String COMx, COMlist = "";                         //COM Port check/select routine variables
  String Portname = "";                              //COM Port name variable
  String Str1 = "";                                  //Working string variable
  String Str2 = "";                                  //Working string variable
  String Str3 = "";                                  //Working string variable
  String Name;                                       //Working string variable
  String N1, N2, N3, N4;                             //Lane Name assignment variables
  String NF1, NF2, NF3, NF4;                         //Lane First Name assignment variables
  String NL1, NL2, NL3, NL4;                         //Lane Last Name assignment variables
  String prompt = "";                                //Variable used for storing popup message text
  String inString = "";                              //Input string from serial port
  String Time_String = "";                           //String variable for temp storage of time values
  String Date_String1;                               //String variable of date/time value used in file name
  String Date_String2;                               //String variable of date/time value used in report headers
  String Date_String3;                               //String variable of date value used in Fastest Track Times table
  String Msg1 = "";                                  //String variable to hold lane sensor error message
  String Msg1a = "Lane sensor(s)";
  String Msg1b = " not ready. Fix problem & click Timer Reset";
  String Msg2 = "Gate (Start) switch not ready, Fix problem & click Timer Reset";
  String Msg3 = "Click Next Heat or Rerun Heat to prep for next race";
  String Msg4 = "Click Next Heat button to prep for next race";
  String Msg5 = "Click Timer Reset to run a practice heat or Next Heat button to prep for first official heat";
  String Msg6 = "Remote RESET detected";
  String Msg12 = "NOTICE: A maximum of three lanes can be masked at a time.\nIf you want to mask this lane, you must unmask an other lane first.";
  String Msg13 = "Race setup has not yet been completed.\nGo to Setup Page and complete setup.";
  String Msg14 = "RACE COMPLETE\nSelect Results page to view/print results\nRestart program to run a new race";
  String parmFilename="User_Parameters.csv";         //String variable user modifiable parameters file
  String parmFilepath = "";                          //Used to store file path/name of the user parameters file
  String timesFilepath;                              //Used to store file path/name of the track's All-time fastest times
  PFont font;                                        //Set font
  Table PPN_Table;                                   //Define table named 'PPN_Table'
  Table Roster;                                      //Define table named 'Roster'
  Table Raceplan;                                    //Define table named 'Raceplan'
  Table Results;                                     //Define table named 'Results'
  Table Standings;                                   //Define table named 'Standings'
  Table AllTime_Fastest_Times;                       //Define table named 'AllTime_Fastest_Times'
  Table Todays_Fastest_Times;                        //Define table named 'Todays_Fastest_Times'
  Table Parmtable;                                   //Define table named 'Parmtable'
  PImage logo;                                       //Define an image variable as 'logo'
  Serial myPort;                                     //Set the Serial port name to myPort
  PrintWriter RP_output;                             //Create an output variable for writing to the Race Plan file

//*********************************************************************************************************
void setup() {
  size(1200, 700);                                   //Set display area in pixels
  logo = loadImage("BillV_Logo.png");                //Load "Bill V's Derby Timers" Logo
  
  /* * * * * * * * * * * * * * * * * * * * * * DEFAULT PARAMETERS * * * * * * * * * * * * * * * * * * * * * * */
  RP_Title = "User Selectable Title Goes Here";      //Default Racing Page title
  Throwoutflag = false;                              //Denotes when worst time is to be thrown out
  Tracklength = 32.0;                                //Length of track in feet
  KmhFlag = false;                                   //True=Speed in Km/h, False=Speed in MPH
  ScaleFactor = 25;                                  //Pinewood car scale factor (1/25 scale)
  // Default path for reports/roster (set by setup.sh or use sketch folder)
  File_Path = sketchPath("") + "/";                 // PWD_SETUP_LINE
  /* * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * */
  
  //Create unique date-time based file name so that a new file is created each time the program is run.
  //This will prevent previous files from being accidentally overwritten. Note that by default the file
  //is saved to the same folder/directory that contains this sketch.
  Yr = year();                                       //Get year value from PC clock
  Mo = month();                                      //Get month value from PC clock
  Day = day();                                       //Get day value from PC clock
  Hr = hour();                                       //Get hour value from PC clock
  Min = minute();                                    //Get minute value from PC clock
  Date_String1 = nf(Yr,4)+nf(Mo,2)+nf(Day,2)+nf(Hr,2)+nf(Min,2);
  Date_String2 = nf(Mo,2)+"/"+nf(Day,2)+"/"+nf(Yr,4)+"  "+nf(Hr,2)+":"+nf(Min,2);
  Date_String3 = nf(Mo,2)+"/"+nf(Day,2)+"/"+nf(Yr,4);
  Filename1 = File_Path + "Race_Plan_"+Date_String1+".doc";
  Filename2 = File_Path + "Race_Results_"+Date_String1+".csv";
  Filename3 = File_Path + "Race_Standings_Overall_"+Date_String1+".csv";
  Filename4 = File_Path + "Race_Standings_Group_"+Date_String1+".csv";
  Filename5 = File_Path + "Race_Results_Rpt_"+Date_String1+".doc";
  Filename6 = File_Path + "Race_Standings_Rpt_"+Date_String1+".doc";
  Filename7 = File_Path + "Todays_Fastest_Times_" + Date_String1 + ".csv";
  
  //Initialize the user modifiable parameters table. The table is used to import user modifiable parameters
  Parmtable = new Table();                  //Name the new table
  Parmtable.addColumn("PARAMETER");         //Add a column named PARAMETER for parameter name
  Parmtable.addColumn("VALUE");             //Add a column named VALUE for parameter valuee
  
  //Initialize the all-time fastest track times table. The table is used to store the 5 fastest track times
  AllTime_Fastest_Times = new Table();      //Name the new table
  AllTime_Fastest_Times.addColumn("Car#");  //And define the data collumns
  AllTime_Fastest_Times.addColumn("Name");
  AllTime_Fastest_Times.addColumn("Time");
  AllTime_Fastest_Times.addColumn("Speed");
  AllTime_Fastest_Times.addColumn("Lane");
  AllTime_Fastest_Times.addColumn("Date");
  
  //Initialize the current race event fastest track times table.
  //The table is used to store the 5 fastest track times of the current race event
  Todays_Fastest_Times = new Table();       //Name the new table
  Todays_Fastest_Times.addColumn("Car#");   //And define the data collumns
  Todays_Fastest_Times.addColumn("Name");
  Todays_Fastest_Times.addColumn("Time");
  Todays_Fastest_Times.addColumn("Speed");
  Todays_Fastest_Times.addColumn("Lane");
  Todays_Fastest_Times.addColumn("Date");
  
  //Load user parameters
  parmFilepath = File_Path + parmFilename;
  File Filename = new File(parmFilepath);
  RP_Text3 = RP_Text3a + RP_Text3b;                  //Preset results report header with MPH lable
  RP_Text5 = RP_Text5a + RP_Text5b;                  //Preset standings report header with MPH lable
  if (Filename.exists()) {
    Parmtable = loadTable(parmFilepath, "header");   //Load user parameters table
    RP_Title = Parmtable.getString(0, "VALUE");      //Get report title
    Throwoutflag = boolean(Parmtable.getInt(1, "VALUE")); //Get Throwout flag state
    Tracklength = Parmtable.getFloat(2, "VALUE");    //Get Track length
    Str1 = Parmtable.getString(3, "VALUE");          //Get speed setting (KMH or MPH)
    if (Str1.equals("KMH")) {                        //Check for Km/h speed setting
      KmhFlag = true;                                //Preset flag to true
      RP_Text3 = RP_Text3a + RP_Text3c;              //Set race results report header with Km/h lable
      RP_Text5 = RP_Text5a + RP_Text5c;              //Set standings report header with Km/h lable
    }
    ScaleFactor = Parmtable.getInt(4, "VALUE");      //Get car scale factor
  }
  else {
    prompt = "          * * * WARNING * * *\nUser Parameter File: Parameters.csv\nNot Found. Default values will be used";
    showMessageDialog(null,prompt);                  //Display warning message
  }
  
  //Load All-time Fastest Times table
  timesFilepath = File_Path + "data/Alltime_Fastest_Times.csv"; //Set the table file path
  File timeFile = new File(timesFilepath);           //Define the file
  if (timeFile.exists()) {                           //Check if file exists
    AllTime_Fastest_Times = loadTable(timesFilepath, "header"); //Load Fastest Times table from file
  }
  else {
    prompt = "          * * * WARNING * * *\nFile: Alltime_Fastest_Times.csv not Found.\nWe will start with a clean slate";
    showMessageDialog(null,prompt);                  //Display warning message
  }
  
  //Create the Raceplan table (4 lanes)
  Raceplan = new Table();                            //Name the new table
  Raceplan.addColumn("Heat", Table.INT);             //Add a column for Heat number
  Raceplan.addColumn("L1Car", Table.STRING);         //Add a column for Lane1 Car Number
  Raceplan.addColumn("L1First", Table.STRING);       //Add a column for Lane1 first name
  Raceplan.addColumn("L1Last", Table.STRING);        //Add a column for Lane1 last name
  Raceplan.addColumn("L2Car", Table.STRING);         //Add a column for Lane2 Car Number
  Raceplan.addColumn("L2First", Table.STRING);       //Add a column for Lane2 first name
  Raceplan.addColumn("L2Last", Table.STRING);        //Add a column for Lane2 last name
  Raceplan.addColumn("L3Car", Table.STRING);         //Add a column for Lane3 Car Number
  Raceplan.addColumn("L3First", Table.STRING);       //Add a column for Lane3 first name
  Raceplan.addColumn("L3Last", Table.STRING);        //Add a column for Lane3 last name
  Raceplan.addColumn("L4Car", Table.STRING);         //Add a column for Lane4 Car Number
  Raceplan.addColumn("L4First", Table.STRING);       //Add a column for Lane4 first name
  Raceplan.addColumn("L4Last", Table.STRING);        //Add a column for Lane4 last name
  
  //Create the Results table. The table is used to store data from each heat
  Results = new Table();                             //Name the new table
  Results.addColumn("Heat", Table.INT);              //Add a column for Heat number
  Results.addColumn("L1Car", Table.STRING);          //Add a column for Lane1 Car Number
  Results.addColumn("L1Place", Table.INT);           //Add a column for Lane1 finish order
  Results.addColumn("L1Time", Table.FLOAT);          //Add a column for Lane1 time
  Results.addColumn("L1Speed", Table.FLOAT);         //Add a column for Lane1 speed
  Results.addColumn("L2Car", Table.STRING);          //Add a column for Lane2 Car Number
  Results.addColumn("L2Place", Table.INT);           //Add a column for Lane2 finish order
  Results.addColumn("L2Time", Table.FLOAT);          //Add a column for Lane2 time
  Results.addColumn("L2Speed", Table.FLOAT);         //Add a column for Lane2 speed
  Results.addColumn("L3Car", Table.STRING);          //Add a column for Lane3 Car Number
  Results.addColumn("L3Place", Table.INT);           //Add a column for Lane3 finish order
  Results.addColumn("L3Time", Table.FLOAT);          //Add a column for Lane3 time
  Results.addColumn("L3Speed", Table.FLOAT);         //Add a column for Lane3 speed
  Results.addColumn("L4Car", Table.STRING);          //Add a column for Lane4 Car Number
  Results.addColumn("L4Place", Table.INT);           //Add a column for Lane4 finish order
  Results.addColumn("L4Time", Table.FLOAT);          //Add a column for Lane4 time
  Results.addColumn("L4Speed", Table.FLOAT);         //Add a column for Lane4 speed
  
  //Create Standings stable. Used to record race standings of each car at race completion
  Standings = new Table();                           //Name the new table
  Standings.addColumn("Position", Table.INT);        //Add a column named Position (Position standing based on Time)
  Standings.addColumn("CarNo", Table.STRING);        //Add a column named CarNo
  Standings.addColumn("Driver", Table.STRING);       //Add a column named Driver (Driver name)
  Standings.addColumn("Group", Table.STRING);        //Add a column named Group (Group name)
  Standings.addColumn("TotalTime", Table.FLOAT);     //Add a column named TotalTime (Sum of all race times)
  Standings.addColumn("HeatsRan", Table.INT);        //Add a column named HeatsRan (Number of Heats ran)
  Standings.addColumn("AvgTime", Table.FLOAT);       //Add a column named AvgTime (Avg. Time = TotalTime/HeatsRan)
  Standings.addColumn("AvgSpeed", Table.FLOAT);      //Add a column named AvgSpeed (Avg. Speed = Avg. Time/TrackLength)
  Standings.addColumn("FastTime", Table.FLOAT);      //Add a column named FastTime (Fastest time ran)
  Standings.addColumn("SlowTime", Table.FLOAT);      //Add a column named SlowTime (Slowest time ran)
  Standings.addColumn("IntTime", Table.INT);         //Add a column named IntTime (Total time in Integer format)
  
  //Load the PPN table
  PPN_Table = loadTable("PPN_Table-4.csv", "header"); //Load 4-lane PPN table from file

  //Set the font. The font must be located in the sketch's "data" directory to load successfully
  font = loadFont("ArialNarrow-Bold-48.vlw");
  textFont(font, 60);
  PageSelect = 1;                                    //Set selection to Setup page
  Init_Setup_Page();                                 //Call subroutine to initialize the setup page
  
} //End of "Setup" routine

//*********************************************************************************************************
void draw() {  //Note: Things aren't displayed on the screen until the draw loop completes.
  if (ComPort_Avail && PageSelect==2 ) {
    if (inString.indexOf("NRD") >= 0) {              //Check for receipt of 'Not Ready' state message
      Race_State = 0;                                //Set the race state to 0 (0=not ready)
      Set_Race_State();                              //and call subroutine to display the race state
      if (Heat_Number > 0) {                         //Don't allow if no heats have been ran yet
        NextHeatflag = false;                        //Disable Next Heat button
        Draw_NextHeat_Button();                      //Call subroutine to update Next Heat button display
      }
      Rerunflag = false;                             //Set Rerunflag to disable Rerun Heat button
      Draw_RerunHeat_Button();                       //Call subroutine to update Rerun Heat button display
      inString = "";                                 //Clear 'Not Ready' message once processed
    }
    if (inString.indexOf("RDY") >= 0) {              //Check for receipt of 'Ready' state from timer
      Race_State = 1;                                //Set the race state to 1 (1=ready)
      Set_Race_State();                              //Call subroutine to display the race state
      Clear_Data();                                  //Call subroutine to clear data from text boxes
      Clear_Msgbox();                                //Call subroutine to initialize/clear Message box
      if (Heat_Number > 0) {                         //Don't allow if no heats have been ran yet
        NextHeatflag = false;                        //Disable Next Heat button
        Draw_NextHeat_Button();                      //Call subroutine to update Next Heat button display
      }
      Rerunflag = false;                             //Toggle the Rerunflag
      Draw_RerunHeat_Button();                       //Call subroutine to update Rerun Heat button
      inString = "";                                 //Clear 'Ready' message once processed
    }
    if (inString.indexOf("RAC") >= 0) {              //Check for receipt of 'Racing' state
      Race_State = 2;                                //Set the race state to 2 (2=racing)
      Set_Race_State();                              //and call subroutine to display the race state
      inString = "";                                 //Clear 'Racing' message once processed
    }
    if (inString.indexOf("FIN") >= 0) {              //Check for receipt of 'Finished' state
      Race_State = 3;                                //Set the race state to 3 (3=finished)
      Set_Race_State();                              //and call subroutine to display the race state
      if (Heat_Number == 0) {                        //Check if practice heat
        Disp_Message(5);                             //Call subroutine to display initial start up message
        Rerunflag = false;                           //Toggle the Rerunflag to FALSE
      }
      else {
        Disp_Message(3);                             //Call subroutine to display Next/Rerun Heat message
        Rerunflag = true;                            //Toggle the Rerunflag to TRUE
      }
      Draw_RerunHeat_Button();                       //Call subroutine to update Rerun Heat button
      NextHeatflag = true;                           //Enable Next Heat button
      Draw_NextHeat_Button();                        //Call subroutine to update Next Heat button display
      inString = "";                                 //Clear 'Finished' message once processed
    }
    if (inString.indexOf("GSW") >= 0) {              //Check for receipt of Gate Switch error code
      Disp_Message(2);                               //Call subroutine to display Gate Switch error message
      inString = "";                                 //Clear error message once processed
    }
    if (inString.indexOf("TRK") >= 0) {              //Check for receipt of Track Sensor error code
      i = inString.length() - 2;                     //Get length of inString minus cr/lf characters
      Str1 = inString.substring(4, i);               //Extract lane sensor numbers from inString
      Msg1 = Msg1a + Str1 + Msg1b;                   //Construct the error message to display
      Disp_Message(1);                               //Call subroutine to display track sensor error message
      inString = "";                                 //Clear error message once processed
    }
    if (inString.indexOf("RST") >= 0) {              //Check for receipt of Remote RESET message
      for (i=0; i<Num_Lanes; i++) {                  //Loop through all 4 lanes
        Mask[i] = false;                             //and set its Mask flag to false
      }
      Set_Mask_State();                              //Refresh display with lane mask states
      Disp_Message(6);                               //Call subroutine to display Remote Reset message
      inString = "";                                 //Clear message once processed
    }
    if (inString.indexOf("Time") >= 0) {             //Check for receipt of Race times
      Time_String = inString;                        //and save it to a temp holding variable
      //Note: This string has the following format: "Time: a-b.bbbb c-d.dddd e-f.ffff g-h.hhhh"
      //      where a, c, e & g are the Lane1 thru 4 finish order and
      //            b.bbbb, d.dddd, f.ffff & h.hhhh are the Lane 1 thru 4 finish times respectively
      Str1 = Time_String.substring(6, 7);            //Extract finish order string for Lane1
      Place[0] = int(Str1);                          //and convert it to an integer
      Str1 = Time_String.substring(8, 14);           //Extract race time string for Lane1
      Time[0] = float (Str1);                        //and convert it to a floating point number
      Str1 = Time_String.substring(15, 16);          //Extract finish order string for Lane2
      Place[1] = int(Str1);                          //and convert it to an integer
      Str1 = Time_String.substring(17, 23);          //Extract race time string for Lane2
      Time[1] = float (Str1);                        //and convert it to a floating point number
      Str1 = Time_String.substring(24, 25);          //Extract finish order string for Lane3
      Place[2] = int(Str1);                          //and convert it to an integer
      Str1 = Time_String.substring(26, 32);          //Extract race time string for Lane3
      Time[2] = float (Str1);                        //and convert it to a floating point number
      Str1 = Time_String.substring(33, 34);          //Extract finish order string for Lane4
      Place[3] = int(Str1);                          //and convert it to an integer
      Str1 = Time_String.substring(35, 41);          //Extract race time string for Lane4
      Time[3] = float (Str1);                        //and convert it to a floating point number
      inString = "";                                 //Clear Race times string once processed
    
      //Write the time values into their respective text boxes on the screen
      Clear_Data();                                  //Call subroutine to clear any data from text boxes
      textSize(55);                                  //Set text size to 55 pixels
      textAlign(CENTER);                             //Set text alignment to center
      fill(255);                                     //Set text color to white
      for (i=0; i<Num_Lanes; i++) {                  //Loop through all lanes
        if (!Mask[i]) {                              //If lane mask is NOT set
          Str1=nf(Time[i],1,4);                      //Convert so it won't round to 3 decimal places
          if (Time[i] != 9.9999) text(Str1,180+i*280,270); //Check for a valid time value and write if so
          else text("- - - - -",185+i*280,265);      //Or write dashes into the time text box
        }
      }
      //Write the finish order values into their respective text boxes on the screen if valid
      textSize(130);                                 //Set text size to 130 pixels
      for (i=0; i<Num_Lanes; i++) {                  //Loop through all lanes
        if (Time[i] != 9.9999) text(Place[i],180+i*280,205); //Write Place value if it is valid
      }
      //Calculate & display speed values
      textSize(55);                                  //Set text size to 55 pixels
      for (i=0; i<Num_Lanes; i++) {                  //Loop through all lanes
        if (Time[i]!=9.9999 && Tracklength>1.0) {
          if (KmhFlag) Speed[i] = Tracklength/Time[i]*1.097 * ScaleFactor; //Calculate speed in Kmh
          else Speed[i] = Tracklength/Time[i]*0.682 * ScaleFactor; //Calculate speed in MPH
        }
        else Speed[i] = 0.0;
        if (!Mask[i]) {                              //If lane mask is NOT set
          Str1=nf(Speed[i],0,1);                     //Convert to xxx.x format
          if (Speed[i] != 0.0) text(Str1,180+i*280,330); //Check for a valid speed value and write if so
          else text("- - - -",185+i*280,325);        //Or write dashes into the speed text box
        }
      }
      if (Heat_Number > 0) {                         //Do only if a valid heat number
        //Write finish order, time & speed values to the Results table
        Index1 = Heat_Number-1;
        Results.setInt(Index1, "L1Place", Place[0]); //Save Lane1 finish order to the Results table
        Results.setFloat(Index1, "L1Time", Time[0]); //Save Lane1 time to the Results table
        Results.setFloat(Index1, "L1Speed", Speed[0]); //Save Lane1 speed to the Results table
        Results.setInt(Index1, "L2Place", Place[1]); //Save Lane2 finish order to the Results table
        Results.setFloat(Index1, "L2Time", Time[1]); //Save Lane2 time to the Results table
        Results.setFloat(Index1, "L2Speed", Speed[1]); //Save Lane2 speed to the Results table
        Results.setInt(Index1, "L3Place", Place[2]); //Save Lane3 finish order to the Results table
        Results.setFloat(Index1, "L3Time", Time[2]); //Save Lane3 time to the Results table
        Results.setFloat(Index1, "L3Speed", Speed[2]); //Save Lane3 speed to the Results table
        Results.setInt(Index1, "L4Place", Place[3]); //Save Lane4 finish order to the Results table
        Results.setFloat(Index1, "L4Time", Time[3]); //Save Lane4 time to the Results table
        Results.setFloat(Index1, "L4Speed", Speed[3]); //Save Lane4 speed to the Results table
        Heat_Comp[Index1] = true;                    //Set 'Heat Complete' flag for this heat to TRUE
        //Save (re-save) all results to the data file each time new results are available. Note that by default
        //the file is saved to the same folder/directory that contains this sketch.
        saveTable(Results, Filename2);               //Save/resave race results
        RaceResultsAvailflag = true;                 //Set flag to signify race results are available
        //Write results to the AllTime Fastest Times table for consideration
        for (i=0; i<Num_Lanes; i++) {
          Todays_Fastest_Times.addRow();             //Add a row to the table
          AllTime_Fastest_Times.addRow();            //Add a row to the table
          j = Todays_Fastest_Times.getRowCount();    //Point to the current row in the table
          k = AllTime_Fastest_Times.getRowCount();   //Point to the current row in the table
          Todays_Fastest_Times.setInt(j-1, "Car#", Car[i]); //Save the Car#
          AllTime_Fastest_Times.setInt(k-1, "Car#", Car[i]); //Save the Car#
          Str1 = Raceplan.getString(Heat_Number-1, i*3+2); //Get driver first name assigned to the lane
          Str2 = Raceplan.getString(Heat_Number-1, i*3+3); //Get driver last name assigned to the lane
          Str3 = Str1 + " " + Str2;
          Todays_Fastest_Times.setString(j-1, "Name", Str3); //Save the name
          AllTime_Fastest_Times.setString(k-1, "Name", Str3); //Save the name
          Todays_Fastest_Times.setFloat(j-1, "Time", Time[i]); //Save the Time
          AllTime_Fastest_Times.setFloat(k-1, "Time", Time[i]); //Save the Time
          Value = Tracklength/Time[i]*0.682 * ScaleFactor; //Calculate speed in MPH regardles of KmhFlag setting
          Todays_Fastest_Times.setFloat(j-1, "Speed", Value); //Save the Speed
          AllTime_Fastest_Times.setFloat(k-1, "Speed", Value); //Save the Speed
          Todays_Fastest_Times.setInt(j-1, "Lane", i+1); //Save the lane
          AllTime_Fastest_Times.setInt(k-1, "Lane", i+1); //Save the lane
          Todays_Fastest_Times.setString(j-1, "Date", Date_String3); //Save the date
          AllTime_Fastest_Times.setString(k-1, "Date", Date_String3); //Save the date
        }
        Todays_Fastest_Times.sort("Time");              //Re-sort the table by time
        while (Todays_Fastest_Times.getRowCount()>5) {  //Loop while table has more than 5 entries
          j = Todays_Fastest_Times.getRowCount();       //Point to the last row in the table
          Todays_Fastest_Times.removeRow(j-1);          //And remove it
        }
        saveTable(Todays_Fastest_Times, Filename7);     //Save/resave table
        AllTime_Fastest_Times.sort("Time");             //Re-sort the table by time
        while (AllTime_Fastest_Times.getRowCount()>10) { //Loop while table has more than 10 entries
          k = AllTime_Fastest_Times.getRowCount();      //Point to the last row in the table
          AllTime_Fastest_Times.removeRow(k-1);         //And remove it
        }
        saveTable(AllTime_Fastest_Times, timesFilepath); //Save/resave table
      }
      delay(100);                                    //Wait awhile before we loop again
    }                                                //End of Receipt of race times routine
    
    //Test for race completion of all heats
    if (Race_State==3 && RaceCompflag) {             //Do only if race has completed
      showMessageDialog(null,Msg14);                 //Display the race complete message for acknowledgement
      Populate_Standings_Table();                    //Complete the Standings table
      NextHeatflag = false;                          //Disable Next Heat button
      Draw_NextHeat_Button();                        //And update display
      Rerunflag = false;                             //Disable Rerun Heat button
      Draw_RerunHeat_Button();                       //And update display
      Race_State = 4;                                //Set race state to "Complete"
    }
    if (Race_State==3 && AllHeatsRanflag) {          //Do if all heats have been ran
      Str1 = "RERUN HEAT CONFIRM";                   //Set Dialog header
      prompt = "ALL HEATS COMPLETED\nDo you need to rerun any heats?"; //Build the prompt string
      int input = showConfirmDialog(null, prompt, Str1, YES_NO_OPTION); //Prompt user for heat rerun: 0=yes, 1=no
      if (input == 0) {                              //Check if YES is selected and do following
        prompt = "Select the Heat# to run then\n press the RERUN HEAT button";
        showMessageDialog(null,prompt);              //Display the message for acknowledgement
        Race_State = 0;                              //Set race state to "Not Ready"
        Set_Race_State();                            //and call subroutine to display the race state
        NextHeatflag = false;                        //Disable Next Heat button
        Draw_NextHeat_Button();                      //And update display
      }
      else RaceCompflag = true;                      //Set flag if race is complete
    }
    if (Race_State==3 && !RaceCompflag) {            //Do if race is not complete
      AllHeatsRanflag = true;                        //Preset All Heats Ran flag to TRUE
      for (i=0; i<Total_Heats; i++) {                //Loop through all heats
        if (!Heat_Comp[i]) AllHeatsRanflag = false;  //And set flag to FALSE if any heat is not complete
      }
    }
  }
} //End of "draw" loop

/* * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * *
*                                                SUBROUTINES                                               *
* * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * */
void serialEvent(Serial p) {                         //Serial data handling routine
  inString = p.readString();
}

void Init_Setup_Page() {                             //Initialize the Setup page
  background(Rx, Gx, Bx);                            //Clear screen with Setup screen background color
  Draw_Tabs();                                       //Call subroutine to draw tabs
  textAlign(CENTER);                                 //Set text alignment to center
  textSize(40);                                      //Set text size to 40 pixels
  fill(255, 0, 170);                                 //Set Title color
  text("SETUP",600,75);                              //Display Title
  image(logo, 1080, 640);                            //And display it in lower right corner
  textAlign(CENTER);                                 //Set text alignment to center
  textSize(25);                                      //Set text size to 25 pixels
  fill(0);                                           //Set color to black
  text("Use this screen to: (1)Select timer serial port, (2)Import race roster, (3)Create race plan, (4)Update race page title,",600,110);
  text("(5)Select to throw out the worst heat (time) for determining race standings & Average race times.",600,140);
  text("NOTE: The first 3 steps above must be performed in order to start the race.",600,170);
  Draw_SelectCom_Button();                           //Call subroutine to display Check Comms button
  Draw_LoadRoster_Button();                          //Call subroutine to display Load Roster button
  Draw_CreatePlan_Button();                          //Call subroutine to display Create Plan button
  Draw_UpdateTitle_Button();                         //Call subroutine to display Update Header button
  Draw_Throwout_Button();                            //Call subroutine to display Throwout button
  Draw_TrackLength_Button();                         //Call subroutine to display Track Length button
  Draw_SpeedSelect_Button();                         //Call subroutine to display Speed Select button
  Draw_ScaleSelect_Button();                         //Call subroutine to display Scale Select button
  Draw_Reset_Button();                               //Call subroutine to display RESET button
}

void Init_Race_Page() {                              //Initialize the Racing page
  background(Ry, Gy, By);                            //Clear screen with Racing screen background color
  Draw_Tabs();                                       //Call subroutine to draw tabs
  textAlign(CENTER);                                 //Set text alignment to center
  textSize(30);                                      //Set text size to 30 pixels
  fill(255, 0, 170);                                 //Set Title color
  text(RP_Title,600,55);                             //Display Racing Page header - can be updated by end user
  textSize(40);                                      //Set text size to 40 pixels
  fill(0);                                           //Set color to black
  text("Lane 1",180,90);                             //Lane1 legend
  text("Lane 2",460,90);                             //Lane2 legend
  text("Lane 3",740,90);                             //Lane3 legend
  text("Lane 4",1020,90);                            //Lane4 legend
  textSize(30);                                      //Set text size to 30 pixels
  fill(0, 0, 175);                                   //Set text color to blue
  textAlign(LEFT);                                   //Set text alignment to left
  for (i=0; i<Num_Lanes; i++) {
    if (KmhFlag) text("Km/h",265+i*280,323);         //Display lane speed legend
    else text("MPH",265+i*280,323);                  //Display lane speed legend
  }
  fill(245, 255, 0);                                 //Set text color to yellow
  text("Mask",210,377);                              //Lane1 Mask legend
  text("Mask",490,377);                              //Lane2 Mask legend
  text("Mask",770,377);                              //Lane3 Mask legend
  text("Mask",1050,377);                             //Lane4 Mask legend
  fill(Ry, Gy, By);                                  //Set color same as background
  rect(40,465,260,175,10);                           //Draw rectangle for Race Status box
  rect(320,465,840,175,10);                          //Draw rectangle for Race Control box
  rect(320,465,100,175,10);                          //Draw rectangle for Reset Timer box
  fill(0);                                           //Set color back to black
  text("Race Status",100,495);                       //Draw Race Status box legend
  text("Race Control",550,495);                      //Draw Race Control box legend
  text("Messages:",40,677);                          //Draw message box legend
  fill(255, 0, 0);                                   //Set color to Red
  ellipse(370,560,50,50);                            //Draw Reset Button
  textAlign(CENTER);                                 //Set text alignment to center
  textSize(25);                                      //Set text size to 25 pixels
  text("Timer",370,530);                             //Draw Reset Button legend
  text("Reset",370,610);                             //Draw Reset Button legend
  fill(0,0,255);                                     //Set color to Blue
  ellipse(890,560,50,50);                            //Draw Terminate Race button
  text("Terminate",890,530);                         //Draw Terminate Race button legend
  text("Race",890,610);                              //Draw Terminate Race button legend
  fill(0);                                           //Set color back to black
  text("Heat #",1040,515);                           //Draw Heat Box text header
  textSize(20);                                      //Set text size to 15 pixels
  text("(F1) Display brightness   (F2) Display Test",610,630);
  fill(100);                                         //Set rectangle color
  rect(1110,520,30,80);                              //and draw Up/Down increment box
  fill(0,0,255);                                     //Set color to Blue
  triangle(1110, 555, 1140, 555, 1125, 525);         //Draw Up Arrow
  triangle(1110, 565, 1140, 565, 1125, 595);         //Draw Down Arrow
  //Initialize text & message boxes by calling their respective subroutines
  Clear_Data();                                      //Call subroutine to initialize lane time text boxes
  Clear_Msgbox();                                    //Call subroutine to initialize Message box
  Clear_Namebox();                                   //Call subroutine to initialize names & car number boxes
  Draw_Heatbox();                                    //Call subroutine to initialize Heat Count box
  Set_Mask_State();                                  //Call subroutine to set lane masking states
  Set_Race_State();                                  //Call subroutine to initialize Race Status box
  Draw_NextHeat_Button();                            //Call subroutine to draw the Next Heat button
  Draw_RerunHeat_Button();                           //Call subroutine to draw the Rerun Heat button
  Draw_GateRel_Button();                             //Call subroutine to draw the Gate Release button
  if (Heat_Number>0 && PlanCreatedflag) {
    Display_CarDriver();                             //Re-display racer info
    Redisplay_RaceResults();                         //Re-display race results if any
  }
  else Disp_Message(5);                              //Call subroutine to display initial race start message
}

void Init_Results_Page() {                           //Initialize the Results page
  background(Rz, Gz, Bz);                            //Clear screen with Results page background color
  Draw_Tabs();                                       //Call subroutine to draw tabs
  textAlign(CENTER);                                 //Set text alignment to center
  textSize(40);                                      //Set text size to 40 pixels
  fill(255, 0, 170);                                 //Set Title color
  text("RACE RESULTS",600,75);                       //Display Title
  image(logo, 1080, 640);                            //And display it in lower right corner
  textAlign(CENTER);                                 //Set text alignment to center
  textSize(25);                                      //Set text size to 25 pixels
  fill(0);                                           //Set color to black
  text("Use this screen to view & print the race documents.",600,120);
  Draw_ViewRoster_Button();                          //Call subroutine to draw the View Roster button
  Draw_ViewPlan_Button();                            //Call subroutine to draw the View Race Plan button
  Draw_ViewRace_Results_Button();                    //Call subroutine to draw the View Race Results button
  Draw_View_Standings_Button();                      //Call subroutine to draw the View Standings button
  Draw_Exit_Button();                                //Call subroutine to draw the Exit button
}

void Init_TrackTimes_Page() {                        //Initialize the Track Times page
  //Draw tables & legends
  background(Rw, Gw, Bw);                            //Clear screen with Track Times background color
  Draw_Tabs();                                       //Call subroutine to draw tabs
  image(logo, 1080, 640);                            //And display it in lower right corner
  textAlign(CENTER);                                 //Set text alignment to center
  fill(0);                                           //Set color to black
  textSize(40);                                      //Set text size to 40 pixels
  text("FASTEST TRACK TIMES",600,70);                //Display Title
  textSize(30);                                      //Set text size to 30 pixels
  text("Today's Fastest Track Times",600,120);       //Display Table Title
  text("Top 10 All-Time Fastest Track Times",600,400); //Display Table Title
  fill(Rw, Gw, Bw);
  for (i=0; i<5; i++) {                              //Loop through 10 rows
    rect(150,150+i*40,50,40);                        //Draw grid for Position field
    rect(150,435+i*40,50,40);                        //Draw grid for Position field
    rect(200,150+i*40,100,40);                       //Draw grid for Car# field
    rect(200,435+i*40,100,40);                       //Draw grid for Car# field
    rect(300,150+i*40,280,40);                       //Draw grid for Name field
    rect(300,435+i*40,280,40);                       //Draw grid for Name field
    rect(580,150+i*40,130,40);                       //Draw grid for Time field
    rect(580,435+i*40,130,40);                       //Draw grid for Time field
    rect(710,150+i*40,120,40);                       //Draw grid for Speed field
    rect(710,435+i*40,120,40);                       //Draw grid for Speed field
    rect(830,150+i*40,60,40);                        //Draw grid for Lane field
    rect(830,435+i*40,60,40);                        //Draw grid for Lane field
    rect(890,150+i*40,160,40);                       //Draw grid for Date field
    rect(890,435+i*40,160,40);                       //Draw grid for Date field
  }
  rect(1050,435,40,200);                             //Draw Up/Down arrow box
  fill(0,0,255);                                     //Set color to Blue
  triangle(1070, 435, 1090, 475, 1050, 475);         //Draw Up Arrow
  triangle(1070, 635, 1050, 595, 1090, 595);         //Draw Down Arrow
  textSize(20);                                      //Set text size to 20 pixels
  fill(0);                                           //Set color to black
  for (i=0; i<2; i++) {
    text("Pos",175,145+i*285);                       //Draw header for Position column
    text("Car#",250,145+i*285);                      //Draw header for Car# column
    text("Name",440,145+i*285);                      //Draw header for Name column
    text("Time (Sec)",645,145+i*285);                //Draw header for Time column
    if (KmhFlag) text("Speed Km/h",770,145+i*285);   //Draw Km/h header for Speed column
      else text("Speed MPH",770,145+i*285);          //Or draw MPH header for Speed column
    text("Lane",860,145+i*285);                      //Draw header for Lane No. column
    text("Date",970,145+i*285);                      //Draw header for Date column
  }
  //Fill All-time table with data
  textSize(25);                                      //Set text size to 25 pixels
  k = AllTime_Fastest_Times.getRowCount();           //Get number of entries in the table
  n = Alltime_Index;                                 //Get entry index to the table
  j = 5;                                             //Preset number of fastest times to 5
  if (k<5) j=k;                                      //Reset number of fastest times to number available
  if (k>0) {                                         //Do only if there's data in the table
    for (i=0; i<j; i++) {                            //Loop through avalable rows
      textAlign(CENTER);                             //Set text alignment to center
      text(i+1+n,175,465+i*40);                      //Draw Pos# for Fastest table
      Str1 = AllTime_Fastest_Times.getString(i+n, "Car#"); //Get Car# from table
      text(Str1,250,465+i*40);                       //And draw it
      Value = AllTime_Fastest_Times.getFloat(i+n, "Time"); //Get time from table
      Str1=nf(Value,1,4);                            //Convert so it won't round to 3 decimal places
      text(Str1,645,465+i*40);                       //And draw it
      Value = AllTime_Fastest_Times.getFloat(i+n, "Speed"); //Get speed from table (MPH)
      if (KmhFlag) Value = Value * 1.609;            //Convert from MPH to Km/h if KmhFlag is set
      Str1=nf(Value,1,2);                            //Round to 2 decimal places
      text(Str1,770,465+i*40);                       //And draw it
      k = AllTime_Fastest_Times.getInt(i+n, "Lane"); //Get Lane# from table
      text(k,860,465+i*40);                          //And draw it
      Str1 = AllTime_Fastest_Times.getString(i+n, "Date"); //Get Date from table
      text(Str1,970,465+i*40);                       //And draw it
      textAlign(LEFT);                               //Set text alignment to left
      Str1 = AllTime_Fastest_Times.getString(i+n, "Name"); //GetName from table
      text(Str1,310,465+i*40);                       //And draw it
    }
  }
  //Fill Toyay's table with data
  k = Todays_Fastest_Times.getRowCount();            //Get number of entries in the table
  j = 5;                                             //Preset number of fastest times to 5
  if (k<5) j=k;                                      //Reset number of fastest times to number available
  if (k>0) {                                         //Do only if there's data in the table
    for (i=0; i<j; i++) {                            //Loop through avalable rows
      textAlign(CENTER);                             //Set text alignment to center
      text(i+1,175,180+i*40);                        //Draw Pos# for Fastest table
      Str1 = Todays_Fastest_Times.getString(i, "Car#"); //Get Car# from table
      text(Str1,250,180+i*40);                       //And draw it
      Value = Todays_Fastest_Times.getFloat(i, "Time"); //Get time from table
      Str1=nf(Value,1,4);                            //Convert so it won't round to 3 decimal places
      text(Str1,645,185+i*40);                       //And draw it
      Value = Todays_Fastest_Times.getFloat(i, "Speed"); //Get speed from table (MPH)
      if (KmhFlag) Value = Value * 1.609;            //Convert from MPH to Km/h if KmhFlag is set
      Str1=nf(Value,1,2);                            //Round to 2 decimal places
      text(Str1,770,180+i*40);                       //And draw it
      k = Todays_Fastest_Times.getInt(i, "Lane");    //Get Lane# from table
      text(k,860,180+i*40);                          //And draw it
      Str1 = Todays_Fastest_Times.getString(i, "Date"); //Get Date from table
      text(Str1,970,180+i*40);                       //And draw it
      textAlign(LEFT);                               //Set text alignment to left
      Str1 = Todays_Fastest_Times.getString(i, "Name"); //GetName from table
      text(Str1,310,180+i*40);                       //And draw it
    }
  }
  //Draw clear table buttons
  fill(200);                                         //Set rectangle color
  rect(30,220,80,60,10);                             //Draw rectangle
  rect(30,505,80,60,10);                             //Draw rectangle
  textSize(25);                                      //Set text size to 25 pixels
  textAlign(CENTER);                                 //Set text alignment to center
  fill(0);                                           //Set text color to black
  //if (!RosterLoadedflag || PlanCreatedflag) fill(150); //Set text color to grey (Disabled)
  text("Clear",70,245);                              //Display "Create" inside text box top
  text("Table",70,275);                              //Display "Plan" inside text box bottom
  text("Clear",70,530);                              //Display "Create" inside text box top
  text("Table",70,560);                              //Display "Plan" inside text box bottom
}

void Draw_Tabs() {
  noStroke();                                        //Turn off shape border line
  fill(200);                                         //Set color to gray
  rect(0,0,1200,30);                                 //Draw top border
  fill(Rx, Gx, Bx);                                  //Set color to Setup Screen
  rect(20,5,100,25,10,10,0,0);                       //Draw Setup Screen tab
  fill(Ry, Gy, By);                                  //Set color to Racing Screen
  rect(120,5,100,25,10,10,0,0);                      //Draw Racing Screen tab
  fill(Rz, Gz, Bz);                                  //Set color to Results Screen
  rect(220,5,100,25,10,10,0,0);                      //Draw Results Screen tab
  fill(Rw, Gw, Bw);                                  //Set color to Track Times Screen
  rect(320,5,100,25,10,10,0,0);                      //Draw Track Times Screen tab
  textAlign(CENTER);                                 //Set text alignment to center
  textSize(15);                                      //Set text size to 15 pixels
  fill(0);                                           //Set Text color to black
  text("Setup",70,23);                               //Write text for Setup screen tab
  text("Racing",170,23);                             //Write text for Racing screen tab
  text("Results",270,23);                            //Write text for Results screen tab
  text("Track Times",370,23);                        //Write text for Track Times tab
  stroke(0);                                         //Turn on shape border line
}

void mouseClicked() {                                //Mouse Click handling routine
  //This routine is called when the mouse button is clicked. Mouse X & Y coordinates are tested to see
  //if the mouse pointer is over any of the clickable buttons
  x = mouseX;                                        //Get mouse X-coordinate
  y = mouseY;                                        //Get mouse Y-coordinate
  //Test for Tab Select
  if ((x>20) && (x<120) && (y>5) && (y<30)) {        //Setup tab clicked?
    PageSelect = 1;                                  //Set screen selection to Setup page
    Init_Setup_Page();                               //Call subroutine to initialize the setup page
  }
  if ((x>120) && (x<220) && (y>5) && (y<30)) {       //Racing tab clicked?
    PageSelect = 2;                                  //Set screen selection to Racing page
    Init_Race_Page();                                //Call subroutine to initialize the racing page
  }
  if ((x>220) && (x<320) && (y>5) && (y<30)) {       //Racing tab clicked?
    PageSelect = 3;                                  //Set screen selection to Results page
    Init_Results_Page();                             //Call subroutine to initialize the Results page
  }
  if ((x>320) && (x<420) && (y>5) && (y<30)) {       //Track Times tab clicked?
    PageSelect = 4;                                  //Set screen selection to Track Times page
    Init_TrackTimes_Page();                          //Call subroutine to initialize the Track Times page
  }
  if (PageSelect==1) {                               //Do if Setup page is selected
    //Test for Select Comm button click
    if ((x>50) && (x<130) && (y>200) && (y<260)) {   //Select Comm button clicked?
      if (!ComPort_Avail) Select_Comm();             //Call subroutine to select com port
      if (ComPort_Avail) {                           //Do if COM port available
        myPort.write("C");                           //Send the letter C for comm check request
        myPort.write(lf);                            //followed by a line-feed
        fill(Rx, Gx, Bx);                            //Set color to setup screen background
        noStroke();                                  //Disable object draw outline
        rect(140,200,450,60);                        //Clear any previous com check messages
        stroke(0);                                   //Enable object draw outline
        i = millis() + 2000;                         //Get CPU time + 2 seconds
        while (millis() < i) {                       //Loop for max of 2 seconds
          if (inString.indexOf("@") >= 0) {          //Did timer send acknowledge?
            textSize(23);                            //Set text size to 23 pixels
            textAlign(LEFT);                         //Set text alignment to left
            fill(0);                                 //Set text color to black
            text("Comm Check OK on Port: " + Portname, 150, 235);
            ComSelectedflag = true;                  //Set Com Select flag
            break;                                   //exit the while loop
          }
        }
      }
    }
    //Test for Load Roster button click 
    if ((x>50) && (x<130) && (y>280) && (y<340)) {   //Load Roster button clicked?
      if (!RosterLoadedflag) {                       //Check if roster is loaded
        Load_Roster();                               //Call load roster subroutine
        RosterLoadedflag = true;                     //Set flag to indicate roster is loaded
        Draw_LoadRoster_Button();                    //Call subroutine to redraw load roster button
        Draw_CreatePlan_Button();                    //Call subroutine to redraw Create Plan button
        Draw_Reset_Button();                         //Call subroutine to redraw Reset button
      }
      else {
        prompt = "Roster already loaded.\nPlease select RESET if you want to start over.";
        showMessageDialog(null,prompt);              //Display the prompt for acknowledgement
      }
    }
    //Test for Create Plan button click
    if ((x>50) && (x<130) && (y>360) && (y<420)) {   //Create Plan button clicked?
      if (RosterLoadedflag && !PlanCreatedflag) {    //Check if roster is loaded & race plan created
        Create_RacePlan();                           //Call Create Race Plan subroutine
        PlanCreatedflag = true;                      //Set flag to indicate race plan has been created
        Draw_CreatePlan_Button();                    //Call subroutine to redraw Create Plan button
      }
      else if (!RosterLoadedflag) {                  //Do if roster not loaded
        prompt = "Roster has not been loaded.\nPlease load a roster first";
        showMessageDialog(null,prompt);              //Display the prompt for acknowledgement
      }
      else if (PlanCreatedflag) {
        prompt = "Looks like a roster has already been created.\nPlease select RESET if you want to start over.";
        showMessageDialog(null,prompt);              //Display the prompt for acknowledgement
      }
    }
    //Test for Update Title button click
    if ((x>50) && (x<130) && (y>520) && (y<580)) {   //Update Title button clicked?
      Str1 = showInputDialog("Enter the Race Page title below");
      if (Str1!=null) RP_Title = Str1;               //Update title
      Draw_UpdateTitle_Button();                     //Call subroutine to redraw update title button
      Parmtable.setString(0, "VALUE", RP_Title);     //Save title
      saveTable(Parmtable, parmFilename);            //Save table...Saved in same folder as this sketch
    }
    //Test for Throwout button click
    if ((x>600) && (x<680) && (y>200) && (y<260)) {  //Throwout button clicked?
      Throwoutflag = !Throwoutflag;
      if (Throwoutflag) {
        Str1 = "WORST HEAT THROW-OUT CONFIRMATION";  //Set Dialog header
        prompt = "This option will throw out the worst time\nfor the Standings & Avg. time calculations.\nAre you sure?";
        int input = showConfirmDialog(null, prompt, Str1, YES_NO_OPTION); //Prompt user to confirm throw out option: 0=yes, 1=no
        if (input != 0) {                            //Check if YES is not selected and do following
          Throwoutflag = false;                      //Turn off throw out option
        }
      }
      Draw_Throwout_Button();                        //Call subroutine to redraw update title button
      if (Throwoutflag) Parmtable.setInt(1, "VALUE", 1); //Save Throwout flag state
      else Parmtable.setInt(1, "VALUE", 0);          //Save Throwout flag state
      saveTable(Parmtable, parmFilename);            //Save table...Saved in same folder as this sketch
    }
    //Test for Track Length button click
    if ((x>600) && (x<680) && (y>280) && (y<340)) {   //Track Length button clicked?
      prompt = "Enter track length in feet from\nstart line to finish line (e.g. xx.xxx)"; //Set prompt
      Str1 = showInputDialog(prompt);                //Prompt user for number of Auto-print copies
      if (Str1 != null) {                            //Check if entry got canceled
        if (float(Str1) != float(Str1)) {            //Check if entry is not a number (=NaN)
          prompt = "Not A valid entry";
          showMessageDialog(null,prompt);            //Display the prompt for acknowledgement
        }
        else {
          Value = float(Str1);                       //Convert to floating point value
          if (Value>1.0 && Value<500.0) {            //Check for valid track length
            Tracklength  = Value;                    //Update track length
            Draw_TrackLength_Button();               //Call subroutine to update track length display
            Parmtable.setFloat(2, "VALUE", Tracklength); //Save track length value
            saveTable(Parmtable, parmFilename);      //Save table...Saved in same folder as this sketch
          }
          else {
            prompt = "Track length out of bounds.\nMust be between 1.0 and 500.0 feet.";
            showMessageDialog(null,prompt);          //Display the prompt for acknowledgement
          }
        }
      }
    }
    //Test for Speed Select button click
    if ((x>600) && (x<680) && (y>360) && (y<420)) {  //Speed Select button clicked?
      KmhFlag = !KmhFlag;
      Draw_SpeedSelect_Button();                     //Call subroutine to redraw Speed Select button
      if (KmhFlag) {
        Parmtable.setString(3, "VALUE", "KMH");      //Save speed selection
        RP_Text3 = RP_Text3a + RP_Text3c;            //Set race results report header with Km/h lable
        RP_Text5 = RP_Text5a + RP_Text5c;            //Set standings report header with Km/h lable
      }
      else {
        Parmtable.setString(3, "VALUE", "MPH");      //Save speed selection
        RP_Text3 = RP_Text3a + RP_Text3b;            //Set race results report header with MPH lable
        RP_Text5 = RP_Text5a + RP_Text5b;            //Set standings report header with MPH lable
      }
      saveTable(Parmtable, parmFilename);            //Save table...Saved in same folder as this sketch
    }
    //Test for Scale Select button click
    if ((x>600) && (x<680) && (y>440) && (y<500)) {  //Scale Select button clicked?
      prompt = "Enter scale factor: 1 inch = xx inches\nTypical for pinewood cars is 25\nValid range: 1 to 100"; //Set prompt
      Str1 = showInputDialog(prompt);                //Prompt user for number of Auto-print copies
      if (Str1 != null) {                            //Check if entry got canceled
        i = int(Str1);                               //Convert to integer
        if (i>0 && i<100) {                          //Check for valid range
          ScaleFactor = i;                           //And update scale factor if valid
          Draw_ScaleSelect_Button();                 //Call subroutine to update display
          Parmtable.setInt(4, "VALUE", ScaleFactor); //Save Scale Factor value
          saveTable(Parmtable, parmFilename);        //Save table...Saved in same folder as this sketch
        }
      }
    }
    //Test for Setup Page RESET button click
    if ((x>50) && (x<130) && (y>620) && (y<680)) {   //Print Plan button clicked?
      Heat_Number = 0;                               //Reset Heat Number index pointer
      Roster.clearRows();                            //Remove all rows from the Roster table
      Raceplan.clearRows();                          //Remove all rows from the Race Plan table
      Standings.clearRows();                         //Remove all rows from the Standings table
      RosterLoadedflag = false;                      //Set flag to indicate roster has been cleared
      Draw_LoadRoster_Button();                      //Call subroutine to redraw load roster button
      PlanCreatedflag = false;                       //Set flag to indicate race plan has been cleared
      Draw_CreatePlan_Button();                      //Call subroutine to redraw Create Plan button
      Draw_UpdateTitle_Button();                     //Call subroutine to redraw Update header button
      textSize(20);                                  //Set text size to 20 pixels
      textAlign(LEFT);                               //Set text alignment to left
      fill(Rx, Gx, Bx);                              //Set text color background
      noStroke();                                    //Disable drawing of rectangle outline
      rect(145,270,450,160);                        //Erase displayed text messages
      stroke(0);                                     //Enable drawing of rectangle outline
      RosterFile_Selected = false;                   //Reset Roster Selected flag
      prompt = "Ready to load new roster";
      showMessageDialog(null,prompt);                //Display the prompt for acknowledgement
    }
  }
  if (PageSelect==2) {                               //Do if Racing page is selected
    //Test for racing page RESET button and send the reset command to the Arduino if so.
    if ((x>345) && (x<395) && (y>535) && (y<585)) {
      if (ComPort_Avail) {                           //Do only if COM port available
        myPort.write("R");                           //Send the letter R
        myPort.write(lf);                            //followed by a line-feed
        NextHeatflag = true;                         //Enable Next heat button (in case it was disabled)
        Draw_NextHeat_Button();                      //And update display
      }
      else {                                         //Do if serial port not available
        prompt = "Serial port has not yet been selected.\nGo to Setup Page and select the timer port.";
        showMessageDialog(null,prompt);              //Display Dialog
      }
    }
    //Test for Next Heat select button and perform necessary actions
    if ((x>445) && (x<525) && (y>530) && (y<590)) {
      if (ComPort_Avail && PlanCreatedflag) {        //Check if setup complete to run a race
        if (NextHeatflag) {                          //Only allow if Next heat flag is TRUE
          for (i=0; i<Max_Heats; i++) {              //Loop through all heats
            if (!Heat_Comp[i]) {                     //Check for the first un-ran heat
              Heat_Number = i + 1;                   //And set the heat number
              break;                                 //Exit of the 'for' loop
            }
          }
          if (Heat_Number>Max_Heats) Heat_Number--;  //Limit Heat Number to max heats
          Display_CarDriver();                       //Display car & driver info for the current heat
          Draw_Heatbox();                            //Redisplay new heat value
          myPort.write("R");                         //Send the Reset command to Arduino to ready the timer
          myPort.write(lf);                          //followed by a line-feed
        }
      }
      else {
        showMessageDialog(null,Msg13);               //Display error message dialog
      }
    }
    //Test for Rerun Heat select button and toggle Rerunflag
    if ((x>565) && (x<645) && (y>530) && (y<590)) {
      if (Rerunflag) {                               //Only allow if Rerun flag is TRUE
        Str1 = "RERUN SELECT";                       //Set Dialog header
        prompt = "RERUN CURRENTLY SELECTED HEAT\nAre you sure?";   //Build the prompt string
        int input = showConfirmDialog(null, prompt, Str1, YES_NO_OPTION); //Prompt user for heat rerun: 0=yes, 1=no
        if (input == 0) {                            //Check if YES is selected and do following
          myPort.write("R");                         //Send the Reset command to Arduino to ready the timer
          myPort.write(lf);                          //followed by a line-feed
        }
      }
    }
    //Test for Gate Release button (Not implemented in this version)
    if ((x>685) && (x<765) && (y>530) && (y<590)) {
      prompt = "Gate Release feature not\nimplemented in this version.";
      showMessageDialog(null,prompt);                //Display Dialog
    }
    //Test for Terminate Race button and set Terminate flag if so.
    if ((x>865) && (x<915) && (y>535) && (y<585)) {
      Str1 = "TERMINATE RACE SELECT";                //Set Dialog header
      if (Race_State<4 && PlanCreatedflag) {         //Do only if race is not already complete
        prompt = "TERMINATE RACE\nAre you sure?\nAll heats have not yet completed."; //Build the prompt string
        int input = showConfirmDialog(null, prompt, Str1, YES_NO_OPTION); //Prompt user for race termination: 0=yes, 1=no
        if (input == 0) {                            //Check if YES is selected and do following
          Populate_Standings_Table();                //Complete the Standings table
          prompt = "RACE TERMINATED\nResults have been saved\nRestart program to run a new race";
          showMessageDialog(null,prompt);            //Display Dialog
          if (!ResultsReportCreated && RaceResultsAvailflag) { //Do if race results report not yet created
            CreateRaceResultsReport();               //Call subroutine to create race results report;
          }
          exit();
        }
      }
      else {
        prompt = "EXIT PROGRAM\nAre you sure?";      //Build the prompt string
        int input = showConfirmDialog(null, prompt, Str1, YES_NO_OPTION); //Prompt user for race exit: 0=yes, 1=no
        if (input == 0) {                            //Check if YES is selected and do following
          prompt = "Restart program to run a new race";
          showMessageDialog(null,prompt);            //Display Dialog
          exit();
        }
      }
    }
    //Test for Up Arrow button and increment Heat Number value by one if so.
    if ((x>1110) && (x<1140) && (y>525) && (y<555)) {
      if (ComPort_Avail && PlanCreatedflag) {        //Check if setup complete to run a race
        Heat_Number++;                               //Increment Heat Number
        if (Heat_Number > Total_Heats) Heat_Number--;//Limit Heat Number to total heats
        Display_CarDriver();                         //Display car & driver info for the current heat
        Redisplay_RaceResults();                     //Display time & finish order info
        Draw_Heatbox();                              //and redisplay new heat value
      }
      else {
        showMessageDialog(null,Msg13);               //Display error message dialog
      }
    }
    //Test for Down Arrow button and decrement Heat Number value by one if so.
    if ((x>1110) && (x<1140) && (y>565) && (y<595)) {
      if (ComPort_Avail && PlanCreatedflag) {        //Check if setup complete to run a race
        Heat_Number--;                               //Decrement Heat Number
        if (Heat_Number < 1) Heat_Number = 1;        //but don't let it get less than 1
        Display_CarDriver();                         //Display car & driver info for the current heat
        Redisplay_RaceResults();                     //Display time & finish order info
        Draw_Heatbox();                              //and redisplay new heat value
      }
      else {
        showMessageDialog(null,Msg13);               //Display error message dialog
      }
    }
    //Test for Lane1 mask checkbox and set/reset Lane1 mask flag
    if ((x>160) && (x<200) && (y>345) && (y<385)) {
      if (ComPort_Avail && PlanCreatedflag) {        //Check if setup complete to run a race
        Mask[0] = !Mask[0];                          //Toggle Lane1 mask state
        if (Mask[0] && Mask[1] && Mask[2] && Mask[3]) { //Are more than 3 lanes masked?
          showMessageDialog(null,Msg12);             //Display Dialog
          Mask[0] = false;                           //Clear Lane1 mask flag
        }
        Set_Mask_State();                            //and update the display
        Send_Mask_State();                           //Send mask status to Arduino
      }
      else {
        showMessageDialog(null,Msg13);               //Display error message dialog
      }
    }
    //Test for Lane2 mask checkbox and set/reset Lane2 mask flag
    if ((x>440) && (x<480) && (y>345) && (y<385)) {
      if (ComPort_Avail && PlanCreatedflag) {        //Check if setup complete to run a race
        Mask[1] = !Mask[1];                          //Toggle Lane2 mask state
        if (Mask[0] && Mask[1] && Mask[2] && Mask[3]) { //Are more than 3 lanes masked?
          showMessageDialog(null,Msg12);             //Display Dialog
          Mask[1] = false;                           //Clear Lane2 mask flag
        }
        Set_Mask_State();                            //and update the display
        Send_Mask_State();                           //Send mask status to Arduino
      }
      else {
        showMessageDialog(null,Msg13);               //Display error message dialog
      }
    }
    //Test for Lane3 mask checkbox and set/reset Lane3 mask flag
    if ((x>720) && (x<760) && (y>345) && (y<385)) {
      if (ComPort_Avail && PlanCreatedflag) {        //Check if setup complete to run a race
        Mask[2] = !Mask[2];                          //Toggle Lane3 mask state
        if (Mask[0] && Mask[1] && Mask[2] && Mask[3]) { //Are more than 3 lanes masked?
          showMessageDialog(null,Msg12);             //Display Dialog
          Mask[2] = false;                           //Clear Lane3 mask flag
        }
        Set_Mask_State();                            //and update the display
        Send_Mask_State();                           //Send mask status to Arduino
      }
      else {
        showMessageDialog(null,Msg13);               //Display error message dialog
      }
    }
    //Test for Lane4 mask checkbox and set/reset Lane4 mask flag
    if ((x>1000) && (x<1040) && (y>345) && (y<385)) {
      if (ComPort_Avail && PlanCreatedflag) {        //Check if setup complete to run a race
        Mask[3] = !Mask[3];                          //Toggle Lane4 mask state
        if (Mask[0] && Mask[1] && Mask[2] && Mask[3]) { //Are more than 3 lanes masked?
          showMessageDialog(null,Msg12);             //Display Dialog
          Mask[3] = false;                           //Clear Lane4 mask flag
        }
        Set_Mask_State();                            //and update the display
        Send_Mask_State();                           //Send mask status to Arduino
      }
      else {
        showMessageDialog(null,Msg13);               //Display error message dialog
      }
    }
  }
  if (PageSelect==3) {                               //Do if Results page is selected
    //Test for View Roster button click
    if ((x>50) && (x<180) && (y>150) && (y<220)) {   //View Roster button clicked?
      if (RosterLoadedflag) {                        //Do if Roster is available
        launch(Roster_Filename);                     //Launch Windows command to open the roster
      }
      else {
        prompt = "Roster has not been loaded.\nPlease load a roster first";
        showMessageDialog(null,prompt);              //Display the prompt for acknowledgement
      }
    }
    //Test for View Race Plan button click
    if ((x>50) && (x<180) && (y>260) && (y<330)) {   //View Race Plan button clicked?
      if (PlanCreatedflag) {                         //Do if race plan is available
        launch(Filename1);                           //Launch Windows command to open the race plan
      }
      else {
        prompt = "Race Plan not available.\nPlease create one first";
        showMessageDialog(null,prompt);              //Display the prompt for acknowledgement
      }
    }
    //Test for View Race Results button click
    if ((x>50) && (x<180) && (y>370) && (y<440)) {   //View Race Plan button clicked?
      if (RaceResultsAvailflag) {                    //Do if race results are available
        CreateRaceResultsReport();                   //Call subroutine to create race results report
        launch(Filename5);                           //Launch Windows command to open the race plan
      }
      else {
        prompt = "Race Results not yet available.\nPlease complete the race first";
        showMessageDialog(null,prompt);              //Display the prompt for acknowledgement
      }
    }
    //Test for View Race Standings button click
    if ((x>50) && (x<180) && (y>480) && (y<560)) {   //View Standings button clicked?
      if (StandingsAvailflag) {                      //Do if race standings are available
        launch(Filename6);                           //Launch Windows command to open standings report
      }
      else {
        prompt = "Race Standings not yet available.\nPlease complete all heats of the race first";
        showMessageDialog(null,prompt);              //Display the prompt for acknowledgement
      }
    }
    //Test for Exit button click
    if ((x>50) && (x<180) && (y>600) && (y<680)) {   //Exit button clicked?
      Str1 = "EXIT PROMPT";
      prompt = "EXIT PROGRAM\nAre you sure?";        //Build the prompt string
      int input = showConfirmDialog(null, prompt, Str1, YES_NO_OPTION); //Prompt user for race exit: 0=yes, 1=no
      if (input == 0) {                              //Check if YES is selected and do following
        prompt = "Restart program to run a new race";
        showMessageDialog(null,prompt);              //Display Dialog
        exit();
      }
    }
  }
  if (PageSelect==4) {                               //Do if Fastest Track times page is selected
    if ((x>30) && (x<110) && (y>220) && (y<280)) {   //Clear Today's Fastest Times button clicked?
     if (Todays_Fastest_Times.getRowCount()>0) {
        prompt = "Are you sure?\nThis will clear Today's Fastest Track Time history"; //Build the prompt string
        int input = showConfirmDialog(null, prompt, Str1, YES_NO_OPTION); //Prompt user for race exit: 0=yes, 1=no
        if (input == 0) {                            //Check if YES is selected and do following
          Todays_Fastest_Times.clearRows();          //Clear table
          Init_TrackTimes_Page();                    //Call subroutine to re-draw the track times page
        }
      }
    }
    if ((x>30) && (x<110) && (y>505) && (y<565)) {   //Clear All-time Fastest Times button clicked?
      if (AllTime_Fastest_Times.getRowCount()>0) {
        prompt = "Are you sure?\nThis will clear the All-Time Fastest Track Time history"; //Build the prompt string
        int input = showConfirmDialog(null, prompt, Str1, YES_NO_OPTION); //Prompt user for race exit: 0=yes, 1=no
        if (input == 0) {                            //Check if YES is selected and do following
          AllTime_Fastest_Times.clearRows();         //Clear table
          Init_TrackTimes_Page();                    //Call subroutine to re-draw the track times page
        }
      }
    }
    if ((x>1050) && (x<1090) && (y>435) && (y<475)) { //Top10 Up Arrow button clicked?
      if (Alltime_Index > 0) Alltime_Index--;        //Only decrement index if > 0
      Init_TrackTimes_Page();                        //Call subroutine to re-draw the track times page
    }
    //Test for Top10 Down Arrow button and decrement table index by one if so.
    if ((x>1050) && (x<1090) && (y>595) && (y<635)) { //Top10 Down Arrow button clicked?
      n = AllTime_Fastest_Times.getRowCount();       //Get number of entries in the table
      if (n>5 && Alltime_Index < n-5) {              //Do only if more than 5 entries
        Alltime_Index++;                             //Increment the index
        Init_TrackTimes_Page();                      //Call subroutine to re-draw the track times page
      }
    }
  }
}

void Draw_SelectCom_Button() {
  fill(200);                                         //Set rectangle color
  rect(50,200,80,60,10);                             //Draw rectangle
  textSize(23);                                      //Set text size to 23 pixels
  textAlign(CENTER);                                 //Set text alignment to center
  fill(0);                                           //Set text color to black
  text("Select",90,225);                             //Display "Select" inside text box top
  text("Com",90,255);                                //Display "Com" inside text box bottom
  if (ComSelectedflag) {                             //Do if Com Port already selected
    textAlign(LEFT);                                 //Set text alignment to left
    text("Comm Check OK on Port: " + Portname, 150, 235);
    fill(150);                                       //Set text color to grey (Disabled) if flag = true
  }
}

void Draw_LoadRoster_Button() {
  fill(200);                                         //Set rectangle color
  rect(50,280,80,60,10);                             //Draw rectangle
  fill(0);                                           //Set text color to black
  textSize(23);                                      //Set text size to 23 pixels
  textAlign(CENTER);                                 //Set text alignment to center
  text("Import",90,305);                             //Display "Import" inside text box top
  text("Roster",90,335);                             //Display "Roster" inside text box bottom
  if (RosterLoadedflag) {                            //Do if roster has been imported
    textAlign(LEFT);                                 //Set text alignment to left
    text("Roster Imported.  Total Racers: " + Racers, 150, 315);
    fill(150);                                       //Set text color to grey (Disabled) if flag = true
  }
}

void Draw_CreatePlan_Button() {
  fill(200);                                         //Set rectangle color
  rect(50,360,80,60,10);                             //Draw rectangle
  textSize(23);                                      //Set text size to 23 pixels
  textAlign(CENTER);                                 //Set text alignment to center
  fill(0);                                           //Set text color to black
  if (!RosterLoadedflag || PlanCreatedflag) fill(150); //Set text color to grey (Disabled)
  text("Create",90,385);                             //Display "Create" inside text box top
  text("Plan",90,415);                               //Display "Plan" inside text box bottom
  if (PlanCreatedflag) {
    textSize(23);                                    //Set text size to 23 pixels
    textAlign(LEFT);                                 //Set text alignment to left
    fill(0);                                         //Set text color to black
    text("Race Plan Created.   Total Heats in race: " + Total_Heats, 150, 395);
  }
}

void Draw_UpdateTitle_Button() {
  fill(Rx, Gx, Bx);                                  //Set text color background
  noStroke();                                        //Disable drawing of rectangle outline
  rect(145,520,1050,60);                             //Erase any displayed text
  stroke(0);                                         //Enable drawing of rectangle outline
  fill(200);                                         //Set rectangle color
  rect(50,520,80,60,10);                             //Draw rectangle
  textSize(23);                                      //Set text size to 23 pixels
  textAlign(CENTER);                                 //Set text alignment to center
  fill(0);                                           //Set text color to black
  text("Update",90,545);                             //Display "Update" inside text box top
  text("Title",90,575);                              //Display "Title" inside text box bottom
  textAlign(LEFT);                                   //Set text alignment to left
  text("Current Race Page Title: ", 150, 560);       //Draw text
  fill(255, 0, 170);                                 //Set Title color
  text(RP_Title, 380, 560);                          //Draw the current title
}

void Draw_Throwout_Button() {
  fill(Rx, Gx, Bx);                                  //Set text color background
  noStroke();                                        //Disable drawing of rectangle outline
  rect(685,200,500,60);                              //Erase any displayed text
  stroke(0);                                         //Enable drawing of rectangle outline
  fill(220);                                         //Set rectangle color
  rect(600,200,80,60,10);                            //Draw rectangle
  textSize(23);                                      //Set text size to 23 pixels
  textAlign(CENTER);                                 //Set text alignment to center
  fill(0);                                           //Set text color to black
  text("Click To",640,225);                          //Display button text
  text("Change",640,255);                            //Display button text
  textAlign(LEFT);                                   //Set text alignment to left
  text("Trow out worst time: ", 700, 235);
  if (Throwoutflag) {
    fill(0,255,0);                                   //Set text color to green
    text("Enabled", 900, 235);
  }
  else {
    fill(255,0,0);                                   //Set text color to red
    text("Disabled", 900, 235);
  }
}

void Draw_TrackLength_Button() {
  fill(Rx, Gx, Bx);                                  //Set text color background
  noStroke();                                        //Disable drawing of rectangle outline
  rect(685,280,500,60);                              //Erase any displayed text
  stroke(0);                                         //Enable drawing of rectangle outline
  fill(220);                                         //Set rectangle color
  rect(600,280,80,60,10);                            //Draw rectangle
  textSize(23);                                      //Set text size to 23 pixels
  textAlign(CENTER);                                 //Set text alignment to center
  fill(0);                                           //Set text color to black
  text("Click To",640,305);                          //Display button text
  text("Change",640,335);                            //Display button text
  textAlign(LEFT);                                   //Set text alignment to left
  text("Track Length (Feet): ", 700, 315);           //And display text
  text(Tracklength, 900, 315);
}

void Draw_SpeedSelect_Button() {
  fill(Rx, Gx, Bx);                                  //Set text color background
  noStroke();                                        //Disable drawing of rectangle outline
  rect(685,360,500,60);                              //Erase any displayed text
  stroke(0);                                         //Enable drawing of rectangle outline
  fill(220);                                         //Set rectangle color
  rect(600,360,80,60,10);                            //Draw rectangle
  textSize(23);                                      //Set text size to 23 pixels
  textAlign(CENTER);                                 //Set text alignment to center
  fill(0);                                           //Set text color to black
  text("Click To",640,385);                          //Display button text
  text("Change",640,415);                            //Display button text
  textAlign(LEFT);                                   //Set text alignment to left
  text("Speed Displayed in: ", 700, 395);            //And display text
  if (KmhFlag) text("Km/h", 900, 395);
  else text("MPH", 900, 395);
}

void Draw_ScaleSelect_Button() {
  fill(Rx, Gx, Bx);                                  //Set text color background
  noStroke();                                        //Disable drawing of rectangle outline
  rect(685,440,500,60);                              //Erase any displayed text
  stroke(0);                                         //Enable drawing of rectangle outline
  fill(220);                                         //Set rectangle color
  rect(600,440,80,60,10);                            //Draw rectangle
  textSize(23);                                      //Set text size to 23 pixels
  textAlign(CENTER);                                 //Set text alignment to center
  fill(0);                                           //Set text color to black
  text("Click To",640,465);                          //Display button text
  text("Change",640,495);                            //Display button text
  textAlign(LEFT);                                   //Set text alignment to left
  Str1 = "Vehicle Scale:   1:" + ScaleFactor;        //Build text string
  text(Str1, 700, 475);                              //And display it
}

void Draw_Reset_Button() {
  fill(220);                                         //Set rectangle color
  rect(50,600,80,60,10);                             //Draw rectangle
  textSize(23);                                      //Set text size to 23 pixels
  textAlign(CENTER);                                 //Set text alignment to center
  fill(0);                                           //Set text color to black
  if (!RosterLoadedflag) fill(150);                  //Set text color to grey (Disabled) if no roster isloaded
  text("RESET",90,637);                              //Display "RESET" inside text box
}

void Draw_ViewRoster_Button() {
  fill(200);                                         //Set rectangle color
  rect(50,150,130,70,10);                            //Draw rectangle
  fill(150);                                         //Set text color to grey (Disabled) if flag = false
  if (RosterLoadedflag) {                            //Do if roster is loaded
    fill(0);                                         //Set text color to black
    textAlign(LEFT);                                 //Set text alignment to left
    i = File_Path.length();                          //Get ending string position of File Path
    j = Roster_Filename.length();                    //Get total length of roster file path & filename
    Str1 = Roster_Filename.substring(i, j);          //Extract roster filename
    text(Str1,200,195);                              //Display roster filename
  }
  textSize(23);                                      //Set text size to 23 pixels
  textAlign(CENTER);                                 //Set text alignment to center
  text("View/Print",115,180);                        //Display "Load" inside text box top
  text("Race Roster",115,210);                       //Display "Roster" inside text box bottom
}

void Draw_ViewPlan_Button() {
  fill(200);                                         //Set rectangle color
  rect(50,260,130,70,10);                            //Draw rectangle
  textSize(23);                                      //Set text size to 23 pixels
  fill(150);                                         //Set text color to grey (Disabled)
  if (PlanCreatedflag) {
    fill(0);                                         //Set text color to black
    textAlign(LEFT);                                 //Set text alignment to left
    Str1 = "Race_Plan_" + Date_String1 + ".doc";     //Build race plan filename
    text(Str1,200,305);                              //Display race plan filename
  }
  textAlign(CENTER);                                 //Set text alignment to center
  text("View/Print",115,290);                        //Display "View/Print" inside text box top
  text("Race Plan",115,320);                         //Display "Plan" inside text box bottom
}

void Draw_ViewRace_Results_Button() {
  fill(200);                                         //Set rectangle color
  rect(50,370,130,70,10);                            //Draw rectangle
  textSize(23);                                      //Set text size to 23 pixels
  fill(150);                                         //Set text color to grey (Disabled)
  if (RaceResultsAvailflag) {
    fill(0);                                         //Set text color to black
    textAlign(LEFT);                                 //Set text alignment to left
    Str1 = "Race_Results_" + Date_String1 + ".doc";  //Build race plan filename
    text(Str1,200,415);                              //Display race plan filename
  }
  textAlign(CENTER);                                 //Set text alignment to center
  text("View/Print",115,400);                        //Display "View/Print" inside text box top
  text("Race Results",115,430);                      //Display "Race Results" inside text box bottom
}

void Draw_View_Standings_Button() {
  fill(200);                                         //Set rectangle color
  rect(50,480,130,80,10);                            //Draw rectangle
  textSize(23);                                      //Set text size to 23 pixels
  fill(150);                                         //Set text color to grey (Disabled)
  if (StandingsAvailflag) {
    fill(0);                                         //Set text color to black
    textAlign(LEFT);                                 //Set text alignment to left
    Str1 = "Race_Standings_" + Date_String1 + ".doc"; //Build race standings filename
    text(Str1,200,528);                              //Display race standings filename
  }
  textAlign(CENTER);                                 //Set text alignment to center
  text("View/Print",115,503);                        //Display "Create" inside text box top
  text("Race",115,528);                              //Display "Overall" inside text box bottom
  text("Standings",115,553);                         //Display "Standings" inside text box bottom
}

void Draw_Exit_Button() {
  fill(255,130,20);                                  //Set rectangle color
  rect(50,600,130,80,10);                            //Draw rectangle
  textSize(23);                                      //Set text size to 23 pixels
  textAlign(CENTER);                                 //Set text alignment to center
  fill(0);                                           //Set text color to black
  text("Exit Pgm",115,623);                          //Display text
  text("For",115,648);                               //Display text
  text("Next Race",115,673);                         //Display "text
}

void Redisplay_RaceResults() {
  //Redisplay time & finish order info for the current selected heat
  Clear_Data();                                      //Call subroutine to clear time & finish order
  if (Heat_Comp[Heat_Number-1]) {                    //Is the selected heat completed?
    //Read times from results table if available
    Index1 = Heat_Number-1;                          //Set the Results table index pointer
    Place[0] = Results.getInt(Index1, "L1Place");    //Get recorded finish order for Lane1
    Time[0] = Results.getFloat(Index1, "L1Time");    //Get recorded time for Lane1
    Speed[0] = Results.getFloat(Index1, "L1Speed");  //Get recorded speed for Lane1
    Place[1] = Results.getInt(Index1, "L2Place");    //Get recorded finish order for Lane2
    Time[1] = Results.getFloat(Index1, "L2Time");    //Get recorded time for Lane2
    Speed[1] = Results.getFloat(Index1, "L2Speed");  //Get recorded speed for Lane2
    Place[2] = Results.getInt(Index1, "L3Place");    //Get recorded finish order for Lane3
    Time[2] = Results.getFloat(Index1, "L3Time");    //Get recorded time for Lane3
    Speed[2] = Results.getFloat(Index1, "L3Speed");  //Get recorded speed for Lane3
    Place[3] = Results.getInt(Index1, "L4Place");    //Get recorded finish order for Lane4
    Time[3] = Results.getFloat(Index1, "L4Time");    //Get recorded time for Lane4
    Speed[3] = Results.getFloat(Index1, "L4Speed");  //Get recorded speed for Lane4
    //Write the finish order values into their respective text boxes on the screen if valid
    textAlign(CENTER);                               //Set text alignment to center
    fill(255);                                       //Set text color to white
    textSize(130);                                   //Set text size to 130 pixels
    for (i=0; i<Num_Lanes; i++) {                    //Loop through all lanes
      if (Time[i] != 9.9999) text(Place[i],180+i*280,205); //Write lane place values
    }
    //Write the time & speed values into their respective text boxes on the screen
    textSize(55);                                    //Set text size to 55 pixels
    for (i=0; i<Num_Lanes; i++) {                    //Loop through all lanes
      Str1=nf(Time[i],1,4);                          //Convert so it won't round to 3 decimal places
      if (Time[i] != 9.9999) text(Str1,180+i*280,270); //Check for a valid time value and write if so
      else text("- - - - -",180+i*280,265);          //Or write dashes into the Lane1 text box
      //Write the speed values into their respective text boxes on the screen
      if (!Mask[i]) {                                //If lane mask is NOT set
        Str1=nf(Speed[i],0,1);                       //Convert to xxx.x format
        if (Speed[i] != 0.0) text(Str1,180+i*280,330); //Check for a valid speed value and write if so
        else text("- - - -",185+i*280,325);          //Or write dashes into the speed text box
      }
    }
  }
}

void Display_CarDriver() {
//Display car & driver info for the current heat including lane mask if active
  Clear_Namebox();                                   //Call subroutine to clear names & car numbers
  fill(0);                                           //Set text color to black
  for (i=0; i<Num_Lanes; i++) {                      //Loop through the lanes
    Car[i] = Raceplan.getInt(Heat_Number-1, i*3+1);  //Get car number assigned to each lane
    Str1 = Raceplan.getString(Heat_Number-1, i*3+2); //Get driver first name assigned to each lane
    Str2 = Raceplan.getString(Heat_Number-1, i*3+3); //Get driver last name assigned to each lane
    if (Car[i] > 0) {                                //Check for not a BYE lane (Is 0 when a BYE lane)
      Mask[i] = false;                               //And set mask flag accordingly
    }
    else {
      Str1 = "BYE Lane";                             //Set driver name to BYE Lane
      Str2 = "";                                     //Set driver last name to null
      Mask[i] = true;                                //And set mask flag accordingly
    }
    textAlign(CENTER);                               //Set text alignment to center
    textSize(35);                                    //Set text size to 35 pixels
    text(Car[i],75+280*i,437);                       //Write the car number
    textSize(25);                                    //Set text size to 25 pixels
    text(Str1,180+280*i,420);                        //Write the driver first name
    text(Str2,180+280*i,450);                        //Write the driver first name
  }
  Set_Mask_State();                                  //Update the display checkbox
  Send_Mask_State();                                 //Send mask status to Arduino
}

void Clear_Namebox() {
  //Draw text boxes with curved corners in which the names and car numbers will be displayed.
  //Note: This will also overwrite (clear) any previous data drawn inside
  fill(200);                                         //Set rectangle color
  for (i=0; i<Num_Lanes; i++) {                      //Loop through all lanes
    rect(85+i*280,395,190,60,10);                    //Draw rectangles for racer name
    ellipse(75+i*280,425,70,50);                     //Draw circle for car number
  }
}

void Draw_Heatbox() {
  //Draw the Heat Count box and current Heat number
  //Note: This will also overwrite (clear) any previous data drawn inside the box
  fill(100);                                         //Set rectangle color
  rect(950,520,160,80);                              //and draw it
  textSize(70);                                      //Set text size to 70 pixels
  textAlign(CENTER);                                 //Set text alignment to center
  fill(255);                                         //Set text color to white
  if (Heat_Number > 0) {
    Str1 = str(Heat_Number) + "/" + str(Total_Heats);//Build the heat number string
  }
  else {
    Str1 = "#/" + str(Total_Heats);                  //Build the heat number string for 0 heats
  }
  text(Str1,1030,585);                               //Display Heat Number & Max Heats
}

void Draw_NextHeat_Button() {
  fill(200);                                         //Set rectangle color
  rect(445,530,80,60,10);                            //Draw rectangle
  textSize(25);                                      //Set text size to 25 pixels
  textAlign(CENTER);                                 //Set text alignment to center
  fill(0);                                           //Set text color to black
  if (!NextHeatflag) fill(150);                      //Set text color to grey (Disabled) if NextHeatflag = FALSE
  if (!ComPort_Avail || !PlanCreatedflag) fill(150); //Set text color to grey if setup incomplete
  text("Next",485,555);                              //Display "Next" inside text box top
  text("Heat",485,585);                              //Display "Heat" inside text box bottom
}

void Draw_RerunHeat_Button() {                       //Subroutine to display the Rerun Heat select button
  fill(200);                                         //Set rectangle color
  rect(565,530,80,60,10);                            //Draw rectangle
  textSize(25);                                      //Set text size to 25 pixels
  textAlign(CENTER);                                 //Set text alignment to center
  fill(0);                                           //Set text color to black
  if (!Rerunflag) fill(150);                         //Set text color to grey (Disabled) if Rerunflag = FALSE
  text("Rerun",605,555);                             //Display "Next" inside text box top
  text("Heat",605,585);                              //Display "Heat" inside text box bottom
}

void Draw_GateRel_Button() {                         //Subroutine to display the Rerun Heat select button
  fill(200);                                         //Set rectangle color
  rect(685,530,80,60,10);                            //Draw rectangle
  textSize(25);                                      //Set text size to 25 pixels
  textAlign(CENTER);                                 //Set text alignment to center
  fill(0);                                           //Set text color to black
  if (!Gaterelflag) fill(150);                       //Set text color to grey (Disabled) if Gaterelflag = FALSE
  text("Gate",725,555);                              //Display "Next" inside text box top
  text("Release",725,585);                           //Display "Heat" inside text box bottom
}

void Set_Mask_State() {
  fill(200);                                         //Set rectangle color
  for (j=0; j<Num_Lanes; j++) {                      //Loop through all lanes
    rect(160+j*280,345,40,40,10);                    //Draw rectangle for Lane mask select boxes
  }
  stroke(255, 0, 0);                                 //Set line color to red
  strokeWeight(5);                                   //Set line weight (thickness)
  for (j=0; j<Num_Lanes; j++) {                      //Loop through all lanes
    if (Mask[j]) {                                   //Check if lane mask is set
      line(167+j*280,365,180+j*280,382);             //Draw check-mark leg 1 if so
      line(180+j*280,382,193+j*280,350);             //Draw check-mark leg 2 if so
    }
  }
  stroke(0);                                         //Reset line color to black (default)
  strokeWeight(1);                                   //Restore line weight to default
}

void Send_Mask_State() {
  myPort.write("U");                                 //Send command to unmask all lanes
  myPort.write(lf);                                  //followed by a line-feed
  delay(50);                                         //Wait a while
  for (i=0; i<Num_Lanes; i++) {                      //Loop through all lanes
    if (Mask[i]) {                                   //Check if lane mask is to be set
      myPort.write("M");                             //If so, send mask prefix
      myPort.write(i+49);                            //and send lane number in ASCII
      myPort.write(lf);                              //followed by a line-feed
    }
  }
}

void Set_Race_State() {
  textAlign(LEFT);                                   //Set text alignment to left
  textSize(25);                                      //Set text size to 25 pixels
  fill(200);                                         //Set color to dim circle & text
  ellipse(80,515,25,25);                             //Draw dimmed circle
  text("Track Not Ready",110,525);                   //Draw dimmed text
  ellipse(80,550,25,25);                             //Draw dimmed circle
  text("Ready",110,560);                             //Draw dimmed text
  ellipse(80,585,25,25);                             //Draw dimmed circle
  text("Racing",110,595);                            //Draw dimmed text
  ellipse(80,620,25,25);                             //Draw dimmed circle
  text("Finished",110,630);                          //Draw dimmed text
  switch (Race_State) {                              //Test the race state
    case 0:                                          //Do the following if it is 0
      fill(255,0,0);                                 //Set color to red
      ellipse(80,515,25,25);                         //Draw red circle
      text("Track Not Ready",110,525);               //Draw red text
      break;
    case 1:                                          //Do the following if it is 1
      fill(245, 255, 0);                             //Set color yellow
      ellipse(80,550,25,25);                         //Draw yellow circle
      text("Ready",110,560);                         //Draw yellow text
      break;
    case 2:                                          //Do the following if it is 2
      fill(0, 180, 0);                               //Set color to dark green
      ellipse(80,585,25,25);                         //Draw green circle
      text("Racing",110,595);                        //Draw green text
      break;
    case 3:                                          //Do the following if it is 3
      fill(0, 0, 200);                               //Set color to blue
      ellipse(80,620,25,25);                         //Draw blue circle
      text("Finished",110,630);                      //Draw blue text
      break;
    default:                                         //Do nothing if it is something else
      //do nothing
      break;
  }
}

void Disp_Message(int Msg_Number) {
  Clear_Msgbox();                                    //Call Clear Message Box subroutine
  textAlign(LEFT);                                   //Set text alignment to left
  textSize(25);                                      //Set text size to 25 pixels
  fill(255);                                         //Set color to white
  switch (Msg_Number) {                              //Get the message number
    case 0:                                          //Do nothing if it is 0
      //do nothing
      break;
    case 1:                                          //Do the following if 1
      text(Msg1,190,677);                            //Display message
      break;
    case 2:                                          //Do the following if 2
      text(Msg2,190,677);                            //Display message
      break;
    case 3:                                          //Do the following if 3
      text(Msg3,190,677);                            //Display message
      break;
    case 4:                                          //Do the following if 4
      text(Msg4,190,677);                            //Display message
      break;
    case 5:                                          //Do the following if 5 (Not yet implemented)
      text(Msg5,190,677);                            //Display message
      break;
    case 6:                                          //Do the following if 6
      text(Msg6,190,677);                            //Display message
      break;
    default:                                         //Do nothing if something else
      //do nothing
      break;
  }
}

void Clear_Data() {
  //Draw text boxes with curved corners in which the lane times and finish order will be displayed.
  //Note: This will also overwrite (clear) any previous data drawn inside
  fill(100);                                         //Set rectangle color
  for (i=0; i<Num_Lanes; i++) {                      //Loop through all 4 lanes
    rect(140+i*280,100,80,115,10);                   //Draw rectangles for lane finish order
    rect(90+i*280,225,180,50,10);                    //Draw rectangles for lane time
    rect(100+i*280,285,160,50,10);                   //Draw rectangles for lane speed
  }
}

void Clear_Msgbox() {
  //Draw rectangle message box in which the error messages will be displayed
  //Note: This will also overwrite (clear) any previous data drawn inside
  fill(100);                                         //Set rectangle color
  rect(180,650,950,40,10);                           //Draw it
}

void Load_Roster() {
  selectInput("Select the Roster file to use:", "RosterSelect"); //Open window to select roster file
  while (!RosterFile_Selected) {
    delay(1000); 
  }
  //NOTE: The following routine gets the roster file location so it can save the race docs in the same folder
  // Support both Windows (\) and Linux/macOS (/) path separators
  for (i=Roster_Filename.length()-1; i>0; i--) {     //Loop thru roster filename from end to beginning
    Str1 = Roster_Filename.charAt(i)+" ";            //Get character & add a space to make it a string
    if (Str1.equals("\\ ") || Str1.equals("/ ")) {   //Backslash (Windows) or forward slash (Linux/macOS)
      File_Path = Roster_Filename.substring(0, i+1); //Extract file path from roster filename
      Filename1 = File_Path + "Race_Plan_"+Date_String1+".doc";
      Filename2 = File_Path + "Race_Results_"+Date_String1+".csv";
      Filename3 = File_Path + "Race_Standings_Overall_"+Date_String1+".csv";
      Filename4 = File_Path + "Race_Standings_Group_"+Date_String1+".csv";
      Filename5 = File_Path + "Race_Results_Rpt_"+Date_String1+".doc";
      Filename6 = File_Path + "Race_Standings_Rpt_"+Date_String1+".doc";
      break;                                         //Exit the loop
    }
  }
  //println(File_Path);                              //For debug only
  Roster = loadTable(Roster_Filename, "header");     //Load roster table from file
  Racers = Roster.getRowCount();                     //Get the number of racers in the roster
  if (Racers<2) {                                    //Check for valid roster file
    prompt = "Invalid Roster File - Must have at least 2 racers.\nFix & restart program.";
    showMessageDialog(null,prompt);                  //Display the prompt for acknowledgement
    exit();                                          //And exit the program
  }
  if (Racers>MaxRacers) {                            //Check for valid roster file
    prompt = "Invalid Roster File - Can't have more than 50 racers.\nFix & restart program.";
    showMessageDialog(null,prompt);                  //Display the prompt for acknowledgement
    Racers = MaxRacers;                              //Clear error so program won't crash before exit
    exit();                                          //And exit the program
  }
  Errorflag1 = false;                                //Preset error flag1 to false
  Errorflag2 = false;                                //Preset error flag2 to false
  for (i=0; i<Racers; i++) {                         //Loop through all racers
    kar[i] = Roster.getInt(i,"CarNo");               //Get racer car number
    if (kar[i]<1 || kar[i]>999) Errorflag1 = true;   //And check if valid range & set error flag if not
  }
  for (i=0; i<Racers; i++) {                         //Loop through all racers again
    for (j=i+1; j<Racers; j++) {                     //2nd Loop through the racers
      if (kar[i] == kar[j]) Errorflag2 = true;       //Set error flag if two car numbers are the same
    }
  }
  if (Errorflag1) {                                  //Did error flag 1 get set?
    prompt = "- Invalid Car Number Detected -\nCar numbers must be between 1 and 999.\nFix Roster & restart program.";
    showMessageDialog(null,prompt);                  //Display the prompt for acknowledgement
    exit();                                          //And exit the program
  }
  if (Errorflag2) {                                  //Did error flag 2 get set?
    prompt = "- Repeat Car Numbers Detected -\nNo two Car numbers can be the same.\nFix Roster & restart program.";
    showMessageDialog(null,prompt);                  //Display the prompt for acknowledgement
    exit();                                          //And exit the program
  }
  if (!Errorflag1 && !Errorflag2) {                  //Do if no errors found
    //Initialize the Standings table with names, car numbers and groups from the roster table
    Index1 = -1;                                     //Reset the Table row index
    for (i=0; i<Racers; i++) {                       //Loop through all racers in the Roster
      Str1 = Roster.getString(i, "CarNo");           //Get Car Number
      Str2 = Roster.getString(i, "LastName");        //Get racer last name
      Str3 = Roster.getString(i, "FirstName");       //Get racer last name
      Name = Str3 + " " + Str2;                      //Combine first & last name
      Str3 = Roster.getString(i, "Group");           //Get racer Group assignment
      Standings.addRow();                            //Add new row to the Standings table
      Index1++;                                      //Increment the table row index
      Standings.setString(Index1,"CarNo",Str1);      //Write car number to Standings table
      Standings.setString(Index1,"Driver",Name);     //Write racer name to Standings table
      Standings.setString(Index1,"Group",Str3);      //Write racer Group assignment to Standings table
    }
    //Preset lane masking variables
    for (i=0; i<Num_Lanes; i++) {                    //Loop through all lanes
      Mask[i] = false;                               //and set its Mask flag to false
    }
    //Initialize the Heat Complete status array
    for (i=0; i<Max_Heats; i++) {                    //Loop through entire heat complete status array
      Heat_Comp[i] = false;                          //and set its flag to false
    }
  }
}

void Create_RacePlan() {
  //PART 1: Generate the race plan table
  Index1 = 0;                                        //Preset the PPN table row index pointer
  Index2 = 0;                                        //Preset the Raceplan table row index pointer
  while (Index1 < PPN_Table.getRowCount()) {         //Loop through the PPN_Table rows
    if (Racers == (PPN_Table.getInt(Index1, "Cars"))) {  //And search for a match
      HeatNum = PPN_Table.getInt(Index1, "Heat");    //Get heat number
      R1 = PPN_Table.getInt(Index1, "Lane1");        //Get Racer number for Lane1
      R2 = PPN_Table.getInt(Index1, "Lane2");        //Get Racer number for Lane2
      R3 = PPN_Table.getInt(Index1, "Lane3");        //Get Racer number for Lane3
      R4 = PPN_Table.getInt(Index1, "Lane4");        //Get Racer number for Lane4
      if (R1>0) {                                    //Do if Lane1 is not a BYE lane
        L1 = Roster.getInt(R1-1,"CarNo");            //Get racer car number to be assigned to Lane1
        NF1 = Roster.getString(R1-1,"FirstName");    //Get racer car first name to be assigned to Lane1
        NL1 = Roster.getString(R1-1,"LastName");     //Get racer car last name to be assigned to Lane1
        if (NF1.length()>18) NF1 = NF1.substring(0,18); //Trim first name to 18 characters if too long
        if (NL1.length()>18) NL1 = NL1.substring(0,18); //Trim last name to 18 characters if too long
      }
      else {                                         //Do if Lane1 is a BYE lane
        L1=0;                                        //Set Lane1 car number to 0 if a BYE lane
        NF1 = "BYE";                                 //Set Lane1 first name to "BYE" if a BYE lane
        NL1 = "";                                    //Set Lane1 last name to null
      }
      if (R2>0) {                                    //Do if Lane2 is not a BYE lane
        L2 = Roster.getInt(R2-1,"CarNo");            //Get racer car number to be assigned to Lane2
        NF2 = Roster.getString(R2-1,"FirstName");    //Get racer car first name to be assigned to Lane2
        NL2 = Roster.getString(R2-1,"LastName");     //Get racer car last name to be assigned to Lane2
        if (NF2.length()>18) NF2 = NF2.substring(0,18); //Trim first name to 18 characters if too long
        if (NL2.length()>18) NL2 = NL2.substring(0,18); //Trim last name to 18 characters if too long
      }
      else {                                         //Do if Lane2 is a BYE lane
        L2=0;                                        //Set Lane2 car number to 0 if a BYE lane
        NF2 = "BYE";                                 //Set Lane2 first name to "BYE" if a BYE lane
        NL2 = "";                                    //Set Lane2 last name to null
      }
      if (R3>0) {                                    //Do if Lane3 is not a BYE lane
        L3 = Roster.getInt(R3-1,"CarNo");            //Get racer car number to be assigned to Lane3
        NF3 = Roster.getString(R3-1,"FirstName");    //Get racer car first name to be assigned to Lane3
        NL3 = Roster.getString(R3-1,"LastName");     //Get racer car last name to be assigned to Lane3
        if (NF3.length()>18) NF3 = NF3.substring(0,18); //Trim first name to 18 characters if too long
        if (NL3.length()>18) NL3 = NL3.substring(0,18); //Trim last name to 18 characters if too long
      }
      else {                                         //Do if Lane3 is a BYE lane
        L3=0;                                        //Set Lane3 car number to 0 if a BYE lane
        NF3 = "BYE";                                 //Set Lane3 first name to "BYE" if a BYE lane
        NL3 = "";                                    //Set Lane3 last name to null
      }
      if (R4>0) {                                    //Do if Lane4 is not a BYE lane
        L4 = Roster.getInt(R4-1,"CarNo");            //Get racer car number to be assigned to Lane4
        NF4 = Roster.getString(R4-1,"FirstName");    //Get racer car first name to be assigned to Lane4
        NL4 = Roster.getString(R4-1,"LastName");     //Get racer car last name to be assigned to Lane4
        if (NF4.length()>18) NF4 = NF4.substring(0,18); //Trim first name to 18 characters if too long
        if (NL4.length()>18) NL4 = NL4.substring(0,18); //Trim last name to 18 characters if too long
      }
      else {                                         //Do if Lane4 is a BYE lane
        L4=0;                                        //Set Lane4 car number to 0 if a BYE lane
        NF4 = "BYE";                                 //Set Lane4 first name to "BYE" if a BYE lane
        NL4 = "";                                    //Set Lane4 last name to null
      }
      //Populate the race plan & results table
      Raceplan.addRow();                             //Add a row to the Raceplan table
      Raceplan.setInt(Index2, "Heat", HeatNum);      //Save Heat Number
      Raceplan.setInt(Index2, "L1Car", L1);          //Save Car Number assigned to Lane1 in race plan table
      Raceplan.setString(Index2, "L1First", NF1);    //Save first name assigned to Lane1 in race plan table
      Raceplan.setString(Index2, "L1Last", NL1);     //Save last name assigned to Lane1 in race plan table
      Raceplan.setInt(Index2, "L2Car", L2);          //Save Car Number assigned to Lane2 in race plan table
      Raceplan.setString(Index2, "L2First", NF2);    //Save first name assigned to Lane2 in race plan table
      Raceplan.setString(Index2, "L2Last", NL2);     //Save last name assigned to Lane2 in race plan table
      Raceplan.setInt(Index2, "L3Car", L3);          //Save Car Number assigned to Lane3 in race plan table
      Raceplan.setString(Index2, "L3First", NF3);    //Save first name assigned to Lane3 in race plan table
      Raceplan.setString(Index2, "L3Last", NL3);     //Save last name assigned to Lane3 in race plan table
      Raceplan.setInt(Index2, "L4Car", L4);          //Save Car Number assigned to Lane4 in race plan table
      Raceplan.setString(Index2, "L4First", NF4);    //Save first name assigned to Lane4 in race plan table
      Raceplan.setString(Index2, "L4Last", NL4);     //Save last name assigned to Lane4 in race plan table
      Results.addRow();                              //Add a row to the Results table
      Results.setInt(Index2, "Heat", HeatNum);       //Save Heat Number to results table
      Results.setInt(Index2, "L1Car", L1);           //Save Car Number assigned to Lane1 in results table
      Results.setInt(Index2, "L2Car", L2);           //Save Car Number assigned to Lane2 in results table
      Results.setInt(Index2, "L3Car", L3);           //Save Car Number assigned to Lane3 in results table
      Results.setInt(Index2, "L4Car", L4);           //Save Car Number assigned to Lane4 in results table
      Index2++;                                      //Increment index pointer
    }
    Index1++;                                        //Increment the PPN table index pointer
  }
  Total_Heats = Raceplan.getRowCount();              //Get the Total_Heats value
  
  //PART 2: Generate the race plan text file
  RP_output = createWriter(Filename1);               //Open new text file in which to save Race Plan
  RP_Header = RP_Title + " Race Plan  " + Date_String2;
  RP_output.println(RP_Header);                      //Write header line to the file
  for (i=0; i<Total_Heats; i++) {                    //Cycle through all heats
    RP_output.println("");                           //Insert a blank line
    Str1 = "Heat: "+nf(i+1,2);                       //Build the heat number string
    RP_output.println(Str1);                         //Print the Heat number
    RP_output.println(RP_Text1);                     //Print Header text line 1
    RP_output.println(RP_Text2);                     //Print Header text line 2
    L1 = Raceplan.getInt(i,"L1Car");                 //Get car# for Lane1
    N1 = Raceplan.getString(i,"L1First")+" "+Raceplan.getString(i,"L1Last"); //Get name for Lane1
    Str1 = "|  1 | "+PadText(N1, 25)+"|  "+nf(L1,3)+"  |"; //Build line of text
    RP_output.println(Str1);                         //Print Lane1 racer info
    L2 = Raceplan.getInt(i,"L2Car");                 //Get car# for Lane2
    N2 = Raceplan.getString(i,"L2First")+" "+Raceplan.getString(i,"L2Last"); ///Get name for Lane2
    Str1 = "|  2 | "+PadText(N2, 25)+"|  "+nf(L2,3)+"  |"; //Build line of text
    RP_output.println(Str1);                         //Print Lane2 racer info
    L3 = Raceplan.getInt(i,"L3Car");                 //Get car# for Lane3
    N3 = Raceplan.getString(i,"L3First")+" "+Raceplan.getString(i,"L3Last"); //Get name for Lane3
    Str1 = "|  3 | "+PadText(N3, 25)+"|  "+nf(L3,3)+"  |"; //Build line of text
    RP_output.println(Str1);                         //Print Lane3 racer info
    L4 = Raceplan.getInt(i,"L4Car");                 //Get car# for Lane4
    N4 = Raceplan.getString(i,"L4First")+" "+Raceplan.getString(i,"L4Last"); //Get name for Lane4
    Str1 = "|  4 | "+PadText(N4, 25)+"|  "+nf(L4,3)+"  |"; //Build line of text
    RP_output.println(Str1);                         //Print Lane4 racer info                         //Print Lane4 racer info
    if (i>0 && i+1<Total_Heats && (i+1) % 6 == 0) {  //Have 6 heats been printed?
      RP_output.println(char(12));                   //Insert page break
      RP_output.println(RP_Header);                  //Write header for the next page
    }
  }
  RP_output.flush();                                 //Write the remaining data to the file
  RP_output.close();                                 //Finish & close the file
}
 
String PadText(String Nm, int l) {                   //Enter with text string & desired length
  if (Nm.length()>l) Nm = Nm.substring(0, l);        //Trim if too long
  while (Nm.length() < l) {                          //Do if too short
    Nm = Nm + " ";                                   //Add a space
  }
  return Nm;                                         //And return to calling routine
}

String CenterText(String Strg, int ln) {
  if (Strg.length()>ln) Strg = Strg.substring(0, ln); //Trim if too long
  while (Strg.length() < ln) {                        //Do if too short
    Strg = " " + Strg + " ";                          //Add a space before & after
  }
  if (Strg.length()>ln) Strg = Strg.substring(0, ln); //Trim if too long
  return Strg;                                        //Return centered text to calling routine
}

void RosterSelect(File selection) {                  //Used in roster file selection popup
  if (selection == null) RosterFile_Selected = false;
  else {
    Roster_Filename = selection.getAbsolutePath();
    RosterFile_Selected = true;
  }
}

void Populate_Standings_Table() {
  //Pull race results from Results table and populate the Standings table
  for (i=0; i<Standings.getRowCount(); i++) { //Loop through table to clear out any previously saved data
    Standings.setFloat(i,"TotalTime",0.0);           //Clear TotalTime value
    Standings.setInt(i,"HeatsRan",0);                //Clear HeatsRan value
    Standings.setFloat(i,"AvgTime",0.0);             //Clear AvgTime value
    Standings.setFloat(i,"AvgSpeed",0.0);            //Clear AvgSpeed value
    Standings.setFloat(i,"FastTime",9.9999);         //Preset FastTime value to 9.9999
    Standings.setFloat(i,"SlowTime",0.0);            //Preset SlowTime value to 0.0
    Standings.setInt(i,"IntTime",0);                 //Clear Integer TotalTime value
  }
  for (i=0; i<Results.getRowCount(); i++) {          //Loop through all Results table rows (heats)
    for(j=0; j<Num_Lanes; j++) {                     //Loop through all cars in each row
      n = Results.getInt(i,j*4+1);                   //Get Car number
      Time1 = Results.getFloat(i,j*4+3);             //Get Car time from Results table
      Itime1 = int(Time1 * 10000);                   //Convert to integer for total time calculations
      if ((Time1>0.0) && (Time1<=9.9999)) {          //Do only if car has a valid time
        for (k=0; k<Standings.getRowCount(); k++) {  //Loop through all cars in the Standings table
          if (n == Standings.getInt(k, "CarNo")) {   //Find the car in the Standings table
            Itime2 = Standings.getInt(k, "IntTime"); //Get previously saved integer total time
            Itime2 = Itime2 + Itime1;                //Add next found time to it
            Standings.setInt(k, "IntTime",Itime2);   //And re-save it
            Time2 = Standings.getFloat(k, "FastTime"); //Get previously saved fastest time
            if (Time1 < Time2) {                     //Check if new time is faster
              Standings.setFloat(k, "FastTime",Time1); //And update if so
            }
            Time2 = Standings.getFloat(k, "SlowTime"); //Get previously saved slowest time
            if (Time1 > Time2) {                     //Check if new time is slower
              Standings.setFloat(k, "SlowTime",Time1); //And update if so
            }
            h = Standings.getInt(k, "HeatsRan");     //Get the current heats ran count
            Standings.setInt(k, "HeatsRan", h+1);    //and bump it by 1
            Time2 = (Itime2/(h+1))/10000.0;          //Calculate new average floating point time
            Standings.setFloat(k, "AvgTime",Time2);  //And save it
            if (KmhFlag) Speed1 = Tracklength/Time2*1.097 * ScaleFactor; //Calculate speed in Kmh
            else Speed1 = Tracklength/Time2*0.682 * ScaleFactor; //Calculate Avg. speed in MPH
            Standings.setFloat(k, "AvgSpeed",Speed1); //And save it
          }
        }
      }
    }   
  }
  if (Throwoutflag) {
    for (k=0; k<Standings.getRowCount(); k++) {      //Loop through all cars in the Standings table
      Time1 = Standings.getFloat(k, "SlowTime");     //Get car's slowest time
      Itime1 = int(Time1 * 10000);                   //Convert to integer for throwout time calculations
      Itime2 = Standings.getInt(k, "IntTime");       //Get car's total time in integer format
      Itime2 = Itime2 - Itime1;                      //Subtract slowest time from it
      Standings.setInt(k, "IntTime",Itime2);         //And re-save it
      h = Standings.getInt(k, "HeatsRan");           //Get the current heats ran count
      if (h > 1) {                                   //Do only if 2 or more heats ran
        Time2 = (Itime2/(h-1))/10000.0;              //Calculate new average floating point time
        Standings.setFloat(k, "AvgTime",Time2);      //And save it
        if (KmhFlag) Speed1 = Tracklength/Time2*1.097 * ScaleFactor; //Calculate speed in Kmh
        else Speed1 = Tracklength/Time2*0.682 * ScaleFactor; //Calculate Avg. speed in MPH
        Standings.setFloat(k, "AvgSpeed",Speed1);    //And save it
      }
    }
  }
  Standings.sort("IntTime");                         //Sort table by overall standings (i.e. Total Time)
  for (k=0; k<Standings.getRowCount(); k++) {        //Loop through all cars in the Standings table
    Standings.setInt(k, "Position", k+1);            //Set the position number
    Itime2 = Standings.getInt(k, "IntTime");         //Get the total time in integer format
    Time1 = Itime2/10000.0;                          //Convert back to floating point
    Standings.setFloat(k, "TotalTime",Time1);        //And re-save it as a floating point value
  }
  Standings.removeColumn("IntTime");                 //Remove the IntTime column before saving
  saveTable(Standings, Filename3);                   //Save the sorted Standings table
  
  //Generate Overall Standings Report
  RP_output = createWriter(Filename6);               //Open new text file in which to save Race Standings
  RP_Header = RP_Title + " Overall Race Standings  " + Date_String2;
  RP_output.println(RP_Header);                      //Write header line to the file
  RP_output.println("");                             //Print a blank line
  RP_output.println(RP_Text5);                       //Print Header text line 5
  RP_output.println(RP_Text6);                       //Print Header text line 6
  for (k=0; k<Standings.getRowCount(); k++) {        //Loop through all cars in the Standings table
    j = Standings.getInt(k,"Position");              //Get driver position
    n = Standings.getInt(k, "CarNo");                //Get car#
    Str1 = Standings.getString(k,"Driver");          //Get driver name
    Str2 = Standings.getString(k,"Group");           //Get group
    Time1 = Standings.getFloat(k,"AvgTime");         //Get average time
    Speed1 = Standings.getFloat(k,"AvgSpeed");       //Get average speed
    Str3 = "| "+nf(j,2)+" | "+nf(n,3)+" | "+PadText(Str1, 23)+"|"+CenterText(Str2, 15)+"|  "+nf(Time1,1,3)+"   | "+nf(Speed1,3,2)+" |"; //Build line of text
    RP_output.println(Str3);                         //Print text
  }
  ResultsReportCreated = true;                       //Set flag to signify results report created
  StandingsAvailflag = true;                         //Set standings available flag
  
  //Check table for more than one race group and build Group Standings table if so
  GrpStdngsAvailflag = false;                        //Preset group flag to false
  for (k=0; k<Standings.getRowCount()-1; k++) {      //Loop through all entries in the Standings table
    if (Standings.getString(k, "Group").equals(Standings.getString(k+1, "Group"))) {
      //Do nothing if equal
    }
    else GrpStdngsAvailflag = true;                  //Set group flag to true if more than one group
  }
  if (GrpStdngsAvailflag) {  //If more than one group exists reformat table into Group Standings table
    Standings.sort("Group");                         //Sort table by race group
    Sortflag = true;                                 //Preset flag to ensure at least once through the loop
    while (Sortflag) {                               //Do 'Bubble Sort' while sort flag is true
      Sortflag = false;                              //Set sort flag to false
      for (k=0; k<Standings.getRowCount()-1; k++) {  //Loop through all entries in the Standings table
        if (Standings.getString(k, "Group").equals(Standings.getString(k+1, "Group"))) {
          Time1 = Standings.getFloat(k, "TotalTime");
          if (Time1 > Standings.getFloat(k+1, "TotalTime")) {  //Compare times and swap row data if greater
            x = Standings.getInt(k, "CarNo");
            Name = Standings.getString(k, "Driver");
            Time2 = Standings.getFloat(k, "AvgTime");
            Speed2 = Standings.getFloat(k, "AvgSpeed");
            Time3 = Standings.getFloat(k, "FastTime");
            Time4 = Standings.getFloat(k, "SlowTime");
            j = Standings.getInt(k, "HeatsRan");
            Standings.setInt(k, "CarNo",Standings.getInt(k+1, "CarNo"));
            Standings.setString(k, "Driver",Standings.getString(k+1, "Driver"));
            Standings.setFloat(k, "TotalTime",Standings.getFloat(k+1, "TotalTime"));
            Standings.setFloat(k, "AvgTime",Standings.getFloat(k+1, "AvgTime"));
            Standings.setFloat(k, "AvgSpeed",Standings.getFloat(k+1, "AvgSpeed"));
            Standings.setFloat(k, "FastTime",Standings.getFloat(k+1, "FastTime"));
            Standings.setFloat(k, "SlowTime",Standings.getFloat(k+1, "SlowTime"));
            Standings.setInt(k, "HeatsRan",Standings.getInt(k+1, "HeatsRan"));
            Standings.setInt(k+1, "CarNo", x);
            Standings.setString(k+1, "Driver", Name);
            Standings.setFloat(k+1, "TotalTime", Time1);
            Standings.setFloat(k+1, "AvgTime", Time2);
            Standings.setFloat(k+1, "AvgSpeed", Speed2);
            Standings.setFloat(k+1, "FastTime", Time3);
            Standings.setFloat(k+1, "SlowTime", Time4);
            Standings.setInt(k+1, "HeatsRan", j);
            Sortflag = true;                         //Set so we go through the loop again
          }
        }
      }
    }
    //Add Position number to each car in the Group Standings table
    i=1;                                             //Initialize Position number
    Standings.setInt(0, "Position", i);              //Set the position number for the first row
    for (k=1; k<Standings.getRowCount(); k++) {      //Loop through 2'nd thru last row in the table
      if (Standings.getString(k, "Group").equals(Standings.getString(k-1, "Group"))) {  //Same group as last row?
        i++;                                         //Increment the Position count
      }
      else i=1;                                      //Reset the position number if not the same group
      Standings.setInt(k, "Position", i);            //Set the position number
    }
    saveTable(Standings, Filename4);                 //Save the Group Standings table
    //Generate Group Standings report
    RP_Header = RP_Title + " Group Standings";
    RP_output.println("");
    RP_output.println("");
    RP_output.println(RP_Header);                    //Print header
    RP_output.println("");                           //Print a blank line
    RP_output.println(RP_Text5);                     //Print Header text line 5
    RP_output.println(RP_Text6);                     //Print Header text line 6
    for (k=0; k<Standings.getRowCount(); k++) {      //Loop through all cars in the Standings table
      j = Standings.getInt(k,"Position");            //Get driver position
      n = Standings.getInt(k, "CarNo");              //Get car#
      Str1 = Standings.getString(k,"Driver");        //Get driver name
      Str2 = Standings.getString(k,"Group");         //Get group
      if (k>0) {                                     //Skip if first row
        if (Str2.equals(Standings.getString(k-1,"Group"))) { //Check ig group name is same as last row
          //Do nothing if the same
        }
        else RP_output.println("");                  //Print a blank line to seperate groups
      }
      Time1 = Standings.getFloat(k,"AvgTime");       //Get average time
      Speed1 = Standings.getFloat(k,"AvgSpeed");     //Get average speed
      Str3 = "| "+nf(j,2)+" | "+nf(n,3)+" | "+PadText(Str1, 23)+"|"+CenterText(Str2, 15)+"|  "+nf(Time1,1,3)+"   | "+nf(Speed1,3,2)+" |"; //Build line of text
      RP_output.println(Str3);                       //Print text
    }
  }
  RP_output.flush();                                 //Write the remaining data to the file
  RP_output.close();                                 //Finish & close the file
}

void CreateRaceResultsReport() {                     //Subroutine to create race results report
  RP_output = createWriter(Filename5);               //Open new text file in which to save Race Results Report
  RP_Header = RP_Title + " Race Results  " + Date_String2;
  RP_output.println(RP_Header);                      //Write header line to the file
  for (i=0; i<Total_Heats; i++) {                    //Cycle through all heats
    RP_output.println("");                           //Insert a blank line
    Str1 = "Heat: "+nf(i+1,2);                       //Build the heat number string
    RP_output.println(Str1);                         //Print the Heat number
    RP_output.println(RP_Text3);                     //Print Header text line 3
    RP_output.println(RP_Text4);                     //Print Header text line 4
    L1 = Raceplan.getInt(i,"L1Car");                 //Get car# for Lane1
    N1 = Raceplan.getString(i,"L1First")+" "+Raceplan.getString(i,"L1Last"); //Get racer name for Lane1
    Pl = Results.getInt(i,"L1Place");                //Get Car place for Lane1
    Time1 = Results.getFloat(i,"L1Time");            //Get Car time for Lane1
    Speed1 = Results.getFloat(i,"L1Speed");          //Get Car speed  for Lane1
    Str1 = "|  1 | "+PadText(N1, 25)+"|  "+nf(L1,3)+"  |  "+nf(Pl,1)+"  | "+nf(Time1,1,4)+" | "+nf(Speed1,3,1)+" |"; //Build line of text
    RP_output.println(Str1);                         //Print Lane1 racer info
    L2 = Raceplan.getInt(i,"L2Car");                 //Get car# for Lane2
    N2 = Raceplan.getString(i,"L2First")+" "+Raceplan.getString(i,"L2Last"); //Get racer name for Lane2
    Pl = Results.getInt(i,"L2Place");                //Get Car place for Lane2
    Time1 = Results.getFloat(i,"L2Time");            //Get Car time for Lane2
    Speed1 = Results.getFloat(i,"L2Speed");          //Get Car speed for Lane2
    Str1 = "|  2 | "+PadText(N2, 25)+"|  "+nf(L2,3)+"  |  "+nf(Pl,1)+"  | "+nf(Time1,1,4)+" | "+nf(Speed1,3,1)+" |"; //Build line of text
    RP_output.println(Str1);                         //Print Lane2 racer info
    L3 = Raceplan.getInt(i,"L3Car");                 //Get car# for Lane3
    N3 = Raceplan.getString(i,"L3First")+" "+Raceplan.getString(i,"L3Last"); //Get racer name for Lane3
    Pl = Results.getInt(i,"L3Place");                //Get Car place for Lane3
    Time1 = Results.getFloat(i,"L3Time");            //Get Car time for Lane3
    Speed1 = Results.getFloat(i,"L3Speed");          //Get Car speed for Lane3
    Str1 = "|  3 | "+PadText(N3, 25)+"|  "+nf(L3,3)+"  |  "+nf(Pl,1)+"  | "+nf(Time1,1,4)+" | "+nf(Speed1,3,1)+" |"; //Build line of text
    RP_output.println(Str1);                         //Print Lane3 racer info
    L4 = Raceplan.getInt(i,"L4Car");                 //Get car# for Lane4
    N4 = Raceplan.getString(i,"L4First")+" "+Raceplan.getString(i,"L4Last"); //Get racer name for Lane4
    Pl = Results.getInt(i,"L4Place");                //Get Car place for Lane4
    Time1 = Results.getFloat(i,"L4Time");            //Get Car time for Lane4
    Speed1 = Results.getFloat(i,"L4Speed");          //Get Car speed for Lane4
    Str1 = "|  4 | "+PadText(N4, 25)+"|  "+nf(L4,3)+"  |  "+nf(Pl,1)+"  | "+nf(Time1,1,4)+" | "+nf(Speed1,3,1)+" |"; //Build line of text
    RP_output.println(Str1);                         //Print Lane4 racer info
    RP_output.println(RP_Text4);                     //Print footer text
    if (i>0 && i+1<Total_Heats && (i+1) % 6 == 0) {  //Have 6 heats been printed?
      RP_output.println(char(12));                   //Insert page break
      RP_output.println(RP_Header);                  //Write header for the next page
    }
  }
  RP_output.flush();                                 //Write the remaining data to the file
  RP_output.close();                                 //Finish & close the file
  ResultsReportCreated = true;                       //Set flag to signify results report created
}

void keyPressed() {                                  //Key Press interrupt routine
  if (keyCode==112) {                                //Check if F1 key pressed to select Xmas Tree lamp test
    if (ComPort_Avail && (Race_State<2 || Race_State==5)) { //Allow only if not in a staged or racing state
      myPort.write("B");                             //Send display brightness command to timer
      myPort.write(lf);                              //followed by a line-feed
    }
  }
  if (keyCode==113) {                                //Check if F2 key pressed to select Xmas Tree lamp test
    if (ComPort_Avail && (Race_State<2 || Race_State==5)) { //Allow only if not in a staged or racing state
      myPort.write("T");                             //Send Lamp Test command to timer
      myPort.write(lf);                              //followed by a line-feed
    }
  }
}

void Select_Comm() {
  ComPort_Avail = false;                             //Default COM port available to false
  COMlist = "";                                     //Reset port list (Linux: /dev/ttyUSB0, /dev/ttyACM0, etc.)
    //Check & Open the serial port at 9600 baud and buffer data till linefeed received
  try {                                              //Use the 'try' & 'catch' exception handling process
    i = Serial.list().length;                        //Get the number of open ports
    if (i != 0) {                                    //Do if at least one port is open
      if (i >= 2) {                                  //Do if more than one open port
        //Create a list of found serial ports from which the user can pick (COM on Windows, /dev/... on Linux)
        for (j = 0; j < i; j++) {
          COMlist += char(j+'a') + " = " + Serial.list()[j];
          if (j+1 < i) COMlist += ",  ";
        }
        COMx = showInputDialog("Which serial port is correct? (a,b,..):\n"+COMlist);
        if (COMx == null) ComPort_Avail = false;;
        if (COMx.isEmpty()) ComPort_Avail = false;;
        i = int(COMx.toLowerCase().charAt(0) - 'a') + 1;
      }
      else {
        i = 1;                                       //Single port: use first (index 0)
      }
      Portname = Serial.list()[i-1];                 //Get the selected port name
      myPort = new Serial(this, Portname, 9600);     //Activate serial port at 9600 baud
      myPort.bufferUntil('\n');                      //Buffer until Line Feed appears
      prompt = "Serial port selected: " + Portname;  //Construct message (COM on Windows, /dev/... on Linux)
      showMessageDialog(null,prompt);                //Display the prompt for acknowledgement
      ComPort_Avail = true;                          //Set Com Port avail flag
    }
    else {
      showMessageDialog(null,"No serial ports detected.\nConnect the timer via USB and try again.");
    }
  }
  catch (Exception e) { //Error catch routine. Print the type of error
    showMessageDialog(null,"Serial port is not available\n(may be in use or permission denied; on Linux add user to 'dialout' group)");
    //println("Error:", e);                          //For debug only
    //exit();                                        //For debug only
  }
}
