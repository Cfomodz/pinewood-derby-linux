/*====================================================================================================*
* PINEWOOD DERBY - 4-Lane Track Timer - Custom design with displays       Version C25.0 - 8 June 2025 *
* Created by: Bill van Leeuwen (email: Billv923@outlook.com) for the Arduino UNO micro-controller     *
*                                                                                                     *
* This program is designed to work either standalone or in conjunction with the author's race         *
* management software running on a PC attached to the Arduino timer via the USB serial port. This     *
* release has been customized to include software to drive four 1" single digit displays that         *
* display the finish sequence and four 4-digit 7-segment displays that display the finish times.      *
*                                                                                                     *
* Time is measured from activation of the start (gate) switch to activation of the finish line sensor *
* of each lane. Each car has 10 seconds to finish the race. If a car doesn't cross the finish line    *
* within 10 seconds, it is assumed that the car had a problem or the lane was not used. In either     *
* case, the value 9.9999 is assigned to the lane time as an error indication for use by the race      *
* management/display software running on the PC.                                                      *
*                                                                                                     *
* This design uses optical sensors (one for each lane) embedded in the track at the finish line to    *
* detect when a car crosses the finish line. Infrared LEDs are mounted above the finish line provide  *
* theinfrared illumination needed by the sensors. A switch connected to the start gate is used to     *
* start the timer.                                                                                    *
*                                                                                                     *
* Refer to the Schematic Diagram, parts list and design notes that accompany this software for wiring *
* of the optical lane sensors, numeric displays, race start switch and reset switch.                  *
* Feel free to contact me at Billv923@outlook.com if you have any questions.                          *
*====================================================================================================*/
//INITIALIZATION
//Include Libraries
#include <SPI.h>               //Serial Peripheral Interface (SPI) library to drive the MAX7219
#include <Wire.h>              //Library used to establish the I2C serial interface
#include <Adafruit_LEDBackpack.h>  //Library used with Adafruit 4-digit numeric displays
#include <Adafruit_GFX.h>      //Used to support Adafruit_LEDBackpack.h library

//Static Definitions
#define Num_Lanes    4         //Number of lanes
#define NotReady     0         //Race State = Not Ready
#define Ready        1         //Race State = Ready
#define Racing       2         //Race State = Racing
#define Finished     3         //Race State = Finished

//Pin Assignments - NOTE: I2C Interface Serial Data (SDA) line & Serial Clock (SCL) lines (Pins A4 & A5)
//are automatically assigned in the Wire.h library
#define fs1                2   //Finish Sensor Lane1   - Digital Input Pin D2
#define fs2                3   //Finish Sensor Lane2   - Digital Input Pin D3
#define fs3                4   //Finish Sensor Lane3   - Digital Input Pin D4
#define fs4                5   //Finish Sensor Lane4   - Digital Input Pin D5
#define gate_sw            8   //Gate Switch (Start)   - Digital Input Pin D8
#define reset_sw           9   //Manual Reset          - Digital Input Pin D9
#define MAX7219_Select    10   //MAX7219 Select (CS)   - Digital Output Pin D10

//Define the MAX7219 Register Addresses
#define Noop_Address       0   //MAX7219 No-Op Register address
#define Digit0_Address     1   //MAX7219 Digit 0 Register address (Lane1 Finish Order)
#define Digit1_Address     2   //MAX7219 Digit 1 Register address (Lane2 Finish Order)
#define Digit2_Address     3   //MAX7219 Digit 2 Register address (Lane3 Finish Order)
#define Digit3_Address     4   //MAX7219 Digit 3 Register address (Lane4 Finish Order)
#define Digit4_Address     5   //MAX7219 Digit 4 Register address (Race State LEDs)
#define DecodeMode_Address 9   //MAX7219 Decode Mode Register address
#define Intensity_Address 10   //MAX7219 Display Intensity Register address
#define ScanLimit_Address 11   //MAX7219 Scan Limit Register address
#define Shutdown_Address  12   //MAX7219 Shutdown Register address
#define DispTest_Address  15   //MAX7219 Display Test Register address

//Define the MAX7219 Digit4_Address LED bit assignments
#define Rled 1                 //Red LED (Not Ready) - Bit D0 (Seg G) set
#define Yled 2                 //Yellow LED (Ready)  - Bit D1 (Seg F) set
#define Gled 4                 //Green LED (Racing)  - Bit D2 (Seg E) set
#define Bled 8                 //Blue LED (Finished) - Bit D3 (Seg D) set

//Variable Initialization
boolean Large_Disp = false;    //false if using Adafruit 0.56" displays, true for 1.2" displays
boolean sense_ready;           //False if any lane sensor is obstructed
boolean track_ready;           //False if any lane sensor is obstructed or Gate Switch Open
boolean Lane1_Mask;            //True if lane 1 is masked
boolean Lane2_Mask;            //True if lane 2 is masked
boolean Lane3_Mask;            //True if lane 3 is masked
boolean Lane4_Mask;            //True if lane 4 is masked
boolean finDetectFlag;         //True if one or more racers finished in a given pass
byte regData;                  //Pins D0 - D7 'D' register input data
const int DispInt[4] = {0,3,5,15}; //Selected Display Intensity levels (0 - 15)
int i,j,n;                     //Working variables
int Int_Index;                 //Display intensity select pointer
int lane_place[Num_Lanes];     //Lane finish place array
int Masked_Lanes;              //Number of lanes that are masked
int Active_Lanes;              //Number of active lanes (Total lanes - masked lanes)
int lane;                      //Lane number
int finishOrder;              //Finish order
int fincount;                  //Tallies cars crossing finish line to determine race over
int Racestate;                 //0=NotReady, 1=Ready, 2=Racing, 3=Finished
int Disp_Select;               //Display Select variable
int Disp_Int;                  //Display Intensity setting (0 - 15)
unsigned long Start_Time;      //Race start time (microseconds)
unsigned long Exp_Time;        //Race expiration Time (microseconds)
unsigned long Clk_Time;        //CPU Clock Time (microseconds)
unsigned long lane_time[Num_Lanes]; //Lane time data array (microseconds)
float Time;                    //Time variable used in time calculations (seconds)
char SMsg0[4] = "NRD";         //Serial message - Not Ready
char SMsg1[4] = "RDY";         //Serial message - Ready
char SMsg2[4] = "RAC";         //Serial message - Racing
char SMsg3[4] = "FIN";         //Serial message - Finished
char SMsg4[4] = "GSW";         //Serial message - Gate Switch not ready
char SMsg5[4] = "TRK";         //Serial message - Track Sensor(s) blocked
char Smsg6[4] = "RST";         //Serial message - Manual RESET executed
char Smsg8[4] = "TST";         //Serial message - Display Test in progress
char Smsg9[4] = "DNE";         //Serial message - Display Test Done
String serial_data;            //Serial data string received from PC
String bad_sens = "";          //Message string populated with obstructed lane sensors
String Str1;                   //String variable

//Adafruit 7-segement display definitions (4 lanes)
int Disp_Address[Num_Lanes]={0x70, 0x71, 0x72, 0x73};  //I2C Adafruit Display Addresses
Adafruit_7segment Time_Disp[Num_Lanes];  //Define "Time_Disp[x]" as the Adafruit 7-segment display name

//=========================================== SETUP ROUTINE ===========================================
void setup() {
//Hardware Setup
  //Initialize Finish Sensors, Gate and Reset Switch pins as inputs & MAX7219_Select pin as an output
  pinMode(fs1,INPUT_PULLUP);                     //Note: Sensor inputs fs1 thru fs6 transition from LOW to
  pinMode(fs2,INPUT_PULLUP);                     //      HIGH when when light beam is interrupted (e.g. car
  pinMode(fs3,INPUT_PULLUP);                     //      crosses finish line)
  pinMode(fs4,INPUT_PULLUP);
  pinMode(gate_sw,INPUT_PULLUP);                 //Gate_sw is normally LOW & transitions to HIGH at race start
  pinMode(reset_sw,INPUT_PULLUP);                //Reset_sw is normally HIGH & transitions to LOW when pressed
  pinMode(MAX7219_Select, OUTPUT);               //Load chip select (CS) for MAX7219 LED display driver
  digitalWrite(MAX7219_Select, HIGH);            //Initialize to default high state
  
//Software Setup
  // Initialize Serial Peripheral Interface (SPI)
  SPI.begin();                                   //initialize SPI
  SPI.setBitOrder(MSBFIRST);                     //This is the bit order for the MAX7219
  SPI.setDataMode(SPI_MODE3);                    //Set SPI to Mode 3
  delay(300);                                    //Wait awhile to ensure all circuits are powered up
  Int_Index = 3;                                 //Preset display intensity index for max brightness

  //Initialize the MAX7219 Display Driver IC (Finish Order displays)
  MAX7219_SPI_Xfer(Shutdown_Address, 0x01);      //Set Shutdown Mode to Off (normal operation)
  MAX7219_SPI_Xfer(DecodeMode_Address, 0x0F);    //Set Decode Mode to On for first 4 digits
  MAX7219_SPI_Xfer(ScanLimit_Address, 0x04);     //Set Scan Limit to first 5 digits (DIG0 - DIG4)
  MAX7219_SPI_Xfer(Intensity_Address, DispInt[Int_Index]); //Set display intensity
  MAX7219_SPI_Xfer(DispTest_Address, 0x00);      //Set to not test (normal) mode

  //Initialize the 4 Adafruit 4-digit time displays
  for (i=0; i<Num_Lanes; i++) {                  //Loop through all 6 displays
    Time_Disp[i] = Adafruit_7segment();          //Identify display as Adafruit 7-segment display
    Time_Disp[i].begin(Disp_Address[i]);         //Assign appropriate display I2C address
    Time_Disp[i].clear();                        //Set the display clear command
    Time_Disp[i].drawColon(false);               //Set the colon off command
    Time_Disp[i].writeDisplay();                 //And send above commands to the display
    Time_Disp[i].setBrightness(DispInt[Int_Index]); //Set display intensity
  }
  
  //Start the serial interface to the PC
  Serial.begin(9600);                            //Enable serial comms to the PC

  initialize();                                  //Call subroutine to initialize the timer
  Racestate = NotReady;                          //Set initial race state to NotReady
  Set_Led_State();                               //Call subroutine to turn on Red LED
  Lane1_Mask = false;                            //Preset Lane1 mask flag to false
  Lane2_Mask = false;                            //Preset Lane2 mask flag to false
  Lane3_Mask = false;                            //Preset Lane3 mask flag to false
  Lane4_Mask = false;                            //Preset Lane4 mask flag to false
  Masked_Lanes = 0;                              //Preset masked lane count to zero
}

//======================================== MAIN LOOP ============================================
void loop() {
  //READ & PROCESS INCOMING SERIAL DATA
  if (Serial.available() > 0) {                  //Check for new data line
    serial_data = Serial.readStringUntil('\n');  //and get it if so
    if (serial_data.indexOf("R")>-1) {           //Check for Reset request from PC
      Check_Track();                             //Call Subroutine Check Track Readiness
      if (track_ready){                          //Only reset if Track is ready
        initialize();                            //Reset everything
        Racestate = Ready;                       //Set Racestate to Ready
        Set_Display_Byelane();                   //Set BYE indication for masked lanes
        Set_Led_State();                         //Turn on Yellow LED
        Serial.println(SMsg1);                   //Send Ready state message to PC
      } 
      else {
        Racestate = NotReady;                    //Set Racestate to NotReady
        Set_Led_State();                         //Turn on Red LED
        Serial.println(SMsg0);                   //Send Not Ready state message to PC
      }
    }
    if (serial_data.indexOf("U")>-1) {           //Check for lane Unmask request
      Masked_Lanes = 0;                          //Clear masked lane count
      Lane1_Mask = false;                        //Clear Lane1 mask flag
      Lane2_Mask = false;                        //Clear Lane2 mask flag
      Lane3_Mask = false;                        //Clear Lane3 mask flag
      Lane4_Mask = false;                        //Clear Lane4 mask flag
    }
    if (serial_data.indexOf("M1")>-1) {          //Check for Lane1 mask request from GPRM
      Lane1_Mask = true;                         //Set to TRUE if so
      ++Masked_Lanes;                            //Increment masked lane count
      Set_Display_Byelane();                     //Set BYE indication for masked lanes
    }
    if (serial_data.indexOf("M2")>-1) {          //Check for Lane2 mask request from GPRM
      Lane2_Mask = true;                         //Set to TRUE if so
      ++Masked_Lanes;                            //Increment masked lane count
      Set_Display_Byelane();                     //Set BYE indication for masked lanes
    }
    if (serial_data.indexOf("M3")>-1) {          //Check for Lane3 mask request from GPRM
      Lane3_Mask = true;                         //Set to TRUE if so
      ++Masked_Lanes;                            //Increment masked lane count
      Set_Display_Byelane();                     //Set BYE indication for masked lanes
    }
    if (serial_data.indexOf("M4")>-1) {          //Check for Lane4 mask request from GPRM
      Lane4_Mask = true;                         //Set to TRUE if so
      ++Masked_Lanes;                            //Increment masked lane count
      Set_Display_Byelane();                     //Set BYE indication for masked lanes
    }
    if (serial_data.indexOf("C")>-1) {           //Check for COM Port check request from PC
      Serial.println("@");                       //Send COM Port check acknowledge message to PC
    }
    if (serial_data.indexOf("B")>-1) {           //Check for Display Brightness request from PC
      if (Racestate != Racing) {                 //And only do if not in middle of a race
        Int_Index = (Int_Index + 1)%4;           //Advance display intensity select to next value Modulo4
        MAX7219_SPI_Xfer(Intensity_Address, DispInt[Int_Index]);  //Set finish order displays intensity
        for (n=0; n<Num_Lanes; n++) {            //Loop through all time displays
          Time_Disp[n].setBrightness(DispInt[Int_Index]); //Set time display intensity
        }
        for (n=0; n<Num_Lanes; n++) {            //Loop thru all displays
          Time_Disp[n].print(8.888,3);           //Send test pattern to display memory w/ 3 decimal accuracy
          Time_Disp[n].writeDisplay();           //And write it to the display
          MAX7219_SPI_Xfer(n+1, 8);              //Turn on displays to check brightness
        }
        delay(1000);                             //Hold displays on for 1 second
        Blank_All_Displays();                    //Then turn them off
      }
    }
    if (serial_data.indexOf("T")>-1) {           //Check for display test check request from PC
      if (Racestate != Racing) {                 //And only do if not in middle of a race
        Disp_Test();                             //Call subroutine to run display test
      }
    }
    serial_data = "";                            //Clear serial data string
  }
 
  //CHECK & PROCESS RACE STATES
  if (digitalRead(reset_sw)==0){                 //Manual timer Reset button pressed?
    Serial.println(Smsg6);                       //Send Manual Reset message to PC
    //Check for Display Test
    Clk_Time = millis() + 2000;                  //Get CPU clock time + 2 seconds
    delay(300);                                  //Insert delay to debounce reset switch
    while (digitalRead(reset_sw)==0){            //Do while reset switch is being held
      if (millis() > Clk_Time) {                 //Has reset switch been held for >2 seconds?
        Disp_Test();                             //Call subroutine to run Display Test if yes
      }
    }
    //Now perform rest of reset functions
    Lane1_Mask = false;                          //Clear Lane1 mask flag in case it was set
    Lane2_Mask = false;                          //Clear Lane2 mask flag in case it was set
    Lane3_Mask = false;                          //Clear Lane3 mask flag in case it was set
    Lane4_Mask = false;                          //Clear Lane4 mask flag in case it was set
    Masked_Lanes = 0;                            //Clear masked lane count in case it was set
    Check_Track();                               //If so, call Check Track subroutine
    if (track_ready){                            //and only do a reset if Track is ready
      initialize();                              //Call initialize function & reset everything
      Racestate = Ready;                         //Set Racestate to Ready
      Set_Led_State();                           //Call subroutine to turn on Yellow LED
      Serial.println(SMsg1);                     //Send Ready state message to PC
    }
    else {                                       //Do this if track is not ready
      Racestate = NotReady;                      //Set Racestate to NotReady
      Set_Led_State();                           //Call subroutine to turn on Red LED
      Serial.println(SMsg0);                     //Send Not Ready state message to PC
    }
    delay(500);                                  //Insert small delay to debounce reset switch
  }
  
  // Transition from Ready to Racing when the Gate switch is tripped
  if (Racestate == Ready && digitalRead(gate_sw)==1) {
    Start_Time = micros();                       //Get start time from CPU clock in microseconds
    Exp_Time = Start_Time + 10000000;            //Set Expiration = Start_Time + 10 seconds (in microseconds)
    Racestate = Racing;                          //Set Racestate to Racing
    finishOrder = 1;                             //Preset finish order to 1
    Serial.println(SMsg2);                       //Send Racing state message to PC
    Set_Led_State();                             //Call subroutine to turn on Green LED
    delay(200);                                  //Wait a while to allow display SW to process
    
    //Finish Loop - Race underway. Check/Wait for everyone to finish
    /*====================================================================================================*
    * NOTE!!!!: The 'while' loop below has been optimized to repeatedly check lane sensors as fast as     *
    * possible by accessing the digital port input register directly via the command 'bitRead(PIND,fsx)'  *
    * instead of the command 'digitalRead()'. This command is specifically tailored to Arduino boards     *
    * using the ATmega8, ATmega168 or ATmega328p chips. If this code is used with an Arduino clone having *
    * a different processing chip, it may not work. If this is the case, replace each occurence of the    *
    * 'bitRead(PIND,fsx)' command with 'digitalRead(fsx)' where x is the lane number.                     *
    *====================================================================================================*/
    Active_Lanes = Num_Lanes-Masked_Lanes;       //Calculate number of active lanes
    while (fincount<Active_Lanes) {              //Loop until all cars have crossed finish line
      Clk_Time = micros();                       //Get the CPU clock time in microseconds
      regData = PIND;                            //Parallel read the D0-D7 data register
      if (lane_place[0]==0) {                    //Check & skip if Lane1 already finished
        if (!Lane1_Mask) {                       //Check & skip if Lane1 is masked
          if (regData & 0x04) {                  //Is Car over Lane1 Finish Line?
            lane_time[0]=Clk_Time;               //Yes...get time
            lane_place[0] = finishOrder;         //Set the finish order for Lane1
            MAX7219_SPI_Xfer(1, lane_place[0]);  //and call routine to write finish sequence to displays
            finDetectFlag = true;                //Set flag to signify a lane state change
            ++fincount;                          //Increment finish count
          }
        }
      }
      if (lane_place[1]==0) {                    //Check & skip if Lane2 already finished
        if (!Lane2_Mask) {                       //Check & skip if Lane2 is masked
          if (regData & 0x08) {                  //Is Car over Lane2 Finish Line?
            lane_time[1]=Clk_Time;               //Yes...get time
            lane_place[1] = finishOrder;         //Set the finish order for Lane2
            MAX7219_SPI_Xfer(2, lane_place[1]);  //and call routine to write finish sequence to displays
            finDetectFlag = true;                //Set flag to signify a lane state change
            ++fincount;                          //Incr finish count
          }
        }
      }  
      if (lane_place[2]==0) {                    //Check & skip if Lane3 already finished
        if (!Lane3_Mask) {                       //Check & skip if Lane3 is masked
          if (regData & 0x10) {                  //Is Car over Lane3 Finish Line?
            lane_time[2]=Clk_Time;               //Yes...get time
            lane_place[2] = finishOrder;         //Set the finish order for Lane3
            MAX7219_SPI_Xfer(3, lane_place[2]);  //and call routine to write finish sequence to displays
            finDetectFlag = true;                //Set flag to signify a lane state change
            ++fincount;                          //Incr finish count
          }
        }
      }
      if (lane_place[3]==0) {                    //Check & skip if Lane4 already finished
        if (!Lane4_Mask) {                       //Check & skip if Lane4 is masked
          if (regData & 0x20) {                  //Is Car over Lane4 Finish Line?
            lane_time[3]=Clk_Time;               //Yes...get time
            lane_place[3] = finishOrder;         //Set the finish order for Lane4
            MAX7219_SPI_Xfer(4, lane_place[3]);  //and call routine to write finish sequence to displays
            finDetectFlag = true;                //Set flag to signify a lane state change
            ++fincount;                          //Incr finish count
          }
        }
      }
      if (finDetectFlag) {                        //Do if one or more lanes finished in this pass
        ++finishOrder;                            //Increment the finish order count for next pass
        finDetectFlag = false;                    //Reset flag
      }
      if (Clk_Time>Exp_Time) break;              //Exit 'while' loop if time has expired
    }
    
    //Race is over or time has expired. Transition from Racing to Finished.
    Racestate=Finished;                          //Set Race state to Finished
    Set_Led_State();                             //Call subroutine to turn on Red LED
    
    //Display Finish Order on large single-digit 7-segment displays
    //for (n=0; n<Num_Lanes; n++) {                 //Loop thru all 4 lanes
    //  if (lane_time[n]>0) {                       //Check for valid lane time
    //    MAX7219_SPI_Xfer(n+1, lane_place[n]);     //and call routine to write finish sequence to displays
    //  }
    //}
    
    //Display Finish Times on Adafruit four-digit 7-segment displays
    for (n=0; n<Num_Lanes; n++) {                //Loop thru all 4 lane times
      if (lane_time[n]>0) {                      //Check for valid lane time
        Time = (float)((lane_time[n]-Start_Time)/1000000.0); //Calc lane time and convert to seconds
        Time_Disp[n].print(Time,3);              //Send time to display memory w/ 3 decimal accuracy
        if (Large_Disp) {                        //Do this if using the Adafruit 1.2" large displays
          Time_Disp[n].writeDigitRaw(2,0x10);    //Set decimal point of selected display
        }
        Time_Disp[n].writeDisplay();             //And write it all to the display
      }
      else {                                     //If not a valid lane time
        Set_Lane_Dashes(n);                      //Call subroutine to write all dashes to the display
      }
    }

    //Send Race Results To PC as one long string (done to simplify processing at the PC)
    //Note: This string has the following format: "Time: a-b.bbbb c-d.dddd e-f.ffff g-h.hhhh"
    //      where a, c, e & g are the Lane1 thru 4 finish order and
    //            b.bbbb, d.dddd, f.ffff & h.hhhh are the Lane1 thru 4 finish times respectively
    Serial.print("Time:");                       //Precede string with "Times" as an identifier
    for (int n=0; n<Num_Lanes; n++) {            //Loop thru all lanes
      Serial.print(" ");                         //Add a space to separate numbers
      Serial.print(lane_place[n]);               //Send lane place
      Serial.print("-");                         //Add a dash to separate numbers
      if (lane_time[n]>0) {                      //Check to see if lane time is valid
        Time = (float)((lane_time[n]-Start_Time)/1000000.0); //Calc lane time and convert to seconds
        Serial.print(Time,4);                    //Print lane time trimmed to 4 places after decimal
      }
      else {
        Serial.print("9.9999");                  //Print all nines if lane time is invalid
      }
    }
    Serial.println("");                          //Send a cr/lf to indicate end of the string
    delay(300);                                  //Wait a while to allow display SW to process times
    Serial.println(SMsg3);                       //Send Finish state message to PC
    delay(100);                                  //Wait a while to allow display SW to process SMsg3
  }                                              //End Racing "if"
}                                                //Loop Back

/*================================================================================*
  SUBROUTINES & FUNCTIONS
 *================================================================================*/
//Subroutine: Initialize Racing Variables
void initialize() {
  for (int n=0; n<Num_Lanes; n++) {              //Reset lane Place & Times
    lane_place[n] = 0;
    lane_time[n] = 0;
  }
  Blank_All_Displays();                          //Call subroutine to blank all displays
  fincount = 0;                                  //Reset finish count to 0
  Serial.flush();                                //Clear the serial input buffer
  return;
}

//Subroutine: Check Track - Sets 'track_ready' to true or false
void Check_Track() {
  track_ready = true;                            //Default track ready status to true
  sense_ready = true;                            //Default sensor ready status to true
  bad_sens = "";                                 //Clear bad sensor string
  Blank_All_Displays();                          //Call subroutine to blank all displays
  if (digitalRead(gate_sw)==1) {                 //Check if Gate Switch is open
    Serial.println(SMsg4);                       //If so, send Gate Switch not ready message to PC
    track_ready = false;                         //And set track ready status to false
  }
  for (int n=0; n<Num_Lanes; n++) {              //Loop through all 4 lanes and
    if (digitalRead(n+2)==1) {                   //Check if a lane sensor (pins 2-5) is obstructed
      sense_ready = false;                       //If so, set sensor ready status to false
      bad_sens = bad_sens + ", " + (n+1);        //Build string identifying obstructed lane sensors
      Set_Lane_Colon(n);                         //Call subroutine to set the colon for the affected lane
    }
  }
  if (sense_ready == false) {                    //Check if a lane sensor was not ready
    Serial.println(SMsg5 + bad_sens);            //If so, send Lane Sensors not ready message to PC
    track_ready = false;                         //And set track ready status to false
  }
  delay(200);                                    //Wait a while to allow display SW to process messages
}

//Subroutine: Set LED State
void Set_Led_State() {
  switch (Racestate) {
    case 0:                                      //NotReady: Red LED On
      MAX7219_SPI_Xfer(Digit4_Address, Rled);    //Call subroutine to turn on LED
      break;
    case 1:                                      //Ready: Yellow LED On
      MAX7219_SPI_Xfer(Digit4_Address, Yled);    //Call subroutine to turn on LED
      break;
    case 2:                                      //Racing: Green LED On
      MAX7219_SPI_Xfer(Digit4_Address, Gled);    //Call subroutine to turn on LED
      break;
    case 3:                                      //Finished: Blue LED On
      MAX7219_SPI_Xfer(Digit4_Address, Bled);    //Call subroutine to turn on LED
      break;
    default:
      break;
  }
}

//Subroutine: Blank all displays
void Blank_All_Displays() {
  //Blank the Adafruit four-digit 7-segment displays
  for (i=0; i<Num_Lanes; i++) {                  //Loop thru all 4 displays
    Time_Disp[i].clear();                        //Set the display clear command
    Time_Disp[i].drawColon(false);               //Set the colon off command
    Time_Disp[i].writeDisplay();                 //And send above commands to the display
  }
  //Blank the Finish Order displays
  for(i=0; i<Num_Lanes; i++) {                   //Loop thru the 4 MAX7219 display register addresses
    MAX7219_SPI_Xfer(i+1, 0x0F);                 //Call subroutine to send blanking value to displays
  }
}

//Subroutine: Turn on selected Lane Colon. Enter with Display Select
void Set_Lane_Colon(int Disp_Select) {
  Time_Disp[Disp_Select].drawColon(true);        //Set colon command to true
  Time_Disp[Disp_Select].writeDisplay();         //And send command to the display
}

//Subroutine: Turn on selected Lane Dashes. Enter with Display Select
void Set_Lane_Dashes(int Disp_Select) {
  for (int digit=0; digit<4; digit++) {          //Loop thru all 4 digits
    Time_Disp[Disp_Select].writeDigitRaw(digit+int(digit/2), 0x40);  //And set dash (segment G) for each
  }
  Time_Disp[Disp_Select].drawColon(false);       //Set colon command to false just in case it's true
  Time_Disp[Disp_Select].writeDisplay();         //And send above commands to the display
}

//Subroutine: MAX7219_SPI_Xfer
void MAX7219_SPI_Xfer(int MAX_address, int MAX_data) {
  digitalWrite(MAX7219_Select, LOW);             //Enable writing to the IC
  SPI.transfer(MAX_address);                     //Send IC Register 8 bit address
  SPI.transfer(MAX_data);                        //Send IC Register 8 bit value
  digitalWrite(MAX7219_Select, HIGH);            //Latch in the sent data
}

//Subroutine: Turn on selected lane mask indication on large single digit display
void Set_Display_Byelane() {
  if (Lane1_Mask) MAX7219_SPI_Xfer(1, 10);       //Set dash character on lane 1 display
  if (Lane2_Mask) MAX7219_SPI_Xfer(2, 10);       //Set dash character on lane 2 display
  if (Lane3_Mask) MAX7219_SPI_Xfer(3, 10);       //Set dash character on lane 3 display
  if (Lane4_Mask) MAX7219_SPI_Xfer(4, 10);       //Set dash character on lane 4 display
}

//Subroutine: Display Test
void Disp_Test() {
  Serial.println(Smsg8);                   //Send Display Test start message to PC
  Blank_All_Displays();                    //Call subroutine to blank all displays
  MAX7219_SPI_Xfer(Digit4_Address, 0);     //Call subroutine to turn off all LEDs
  //Cycle numbers 0 - 9 on large single-digit 7-segment displays
  for (i=0; i<10; i++) {                   //Loop through numbers 0 - 9
    for (n=0; n<Num_Lanes; n++) {          //Loop thru all 4 lanes
      MAX7219_SPI_Xfer(n+1, i);            //And call routine to write value to displays
    }
    delay(500);                            //Cycle at 2 Hz rate
  }
  Blank_All_Displays();                    //Call subroutine to blank all displays
  //Cycle numbers 1.111 - 9.999 on Adafruit 4-digit displays
  for (i=1; i<10; i++) {                   //Loop through numbers 1 - 9
    for (n=0; n<Num_Lanes; n++) {          //Loop thru all 4 lanes
      Time = (float)(i*1.111);             //Derive numeric test pattern
      Time_Disp[n].print(Time,3);          //Send to display memory w/ 3 decimal accuracy
      Time_Disp[n].writeDisplay();         //And write it to the display
    }
    delay(500);                            //Cycle at 2 Hz rate
  }
  Blank_All_Displays();                    //Call subroutine to blank all displays
  //Cycle the 4 LEDs
  MAX7219_SPI_Xfer(Digit4_Address, Rled);  //Call subroutine to turn on red LED
  delay(500);                              //Wait 1/2 second
  MAX7219_SPI_Xfer(Digit4_Address, Yled);  //Call subroutine to turn on yellow LED
  delay(500);                              //Wait 1/2 second
  MAX7219_SPI_Xfer(Digit4_Address, Gled);  //Call subroutine to turn on green LED
  delay(500);                              //Wait 1/2 second
  MAX7219_SPI_Xfer(Digit4_Address, Bled);  //Call subroutine to turn on blue LED
  delay(500);                              //Wait 1/2 second
  Set_Led_State();                         //Call subroutine to set LED to current state
  Serial.println(Smsg9);                   //Send Display Test end message to PC
}
