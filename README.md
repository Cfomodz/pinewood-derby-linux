# Pinewood Derby 4-Lane Timer (Linux-compatible)

Arduino UNO–based 4-lane Pinewood Derby timer and Race Manager software. This setup is compatible with **Linux**, Windows, and macOS.

Based on Bill V's Derby Timers (PWD04 Timer04 User Manual Ver C25). The Race Manager (`PWD_RaceManager04_Ver6bc.pde`) has been adjusted for Linux: portable default paths, Linux serial port names, and path handling for roster/reports.

---

## Quick setup (interactive script)

From the project root, run:

```bash
./setup.sh
```

The script will:

1. **Detect your OS** (Linux, macOS, or Windows/Git Bash) and suggest an OS-appropriate default folder for race rosters and reports (e.g. `~/Race_Documents` on Linux, `~/Documents/Race_Documents` on macOS).
2. **Prompt for the path** — press Enter to accept the suggestion, type a path, or type `skip` to keep using the sketch folder as default.
3. **Patch the Race Manager** (`PWD_RaceManager04_Ver6bc.pde`) so the default `File_Path` in the sketch is set to your chosen directory (so reports and parameters load/save there until you import a roster from elsewhere).
4. **Create the `data/` directory** if missing and copy `PPN_Table-4.csv` into it if present in the project root.
5. **Optionally install Processing** — on Linux, you can let the script download and extract Processing 4 (portable) to e.g. `~/processing`; on macOS/Windows it prints the download link.
6. **Linux only:** offer to add your user to the `dialout` group for USB serial access (so the Race Manager can open the timer port without root).

You can re-run `./setup.sh` anytime to change the default path or install Processing.  
On Linux, the optional Processing download uses `curl` and `unzip` (install with your package manager if missing).

---

## Linux setup

### 1. Arduino UNO firmware (timer unit)

- Install the **Arduino IDE** or use **PlatformIO** with an AVR/Arduino UNO environment.
- Install libraries (via Arduino Library Manager or PlatformIO):
  - `Wire` (usually built-in)
  - **Adafruit LED Backpack** (`Adafruit_LEDBackpack`)
  - **Adafruit GFX** (`Adafruit_GFX`)
- Open `PWD_ETTimer04-C25.ino`, select board **Arduino UNO**, choose the correct **Port** (e.g. `/dev/ttyACM0` or `/dev/ttyUSB0`), then upload.

**Serial port on Linux:** The timer appears as a USB serial device, typically:

- `/dev/ttyACM0` (Arduino UNO’s built-in USB)
- or `/dev/ttyUSB0` (if using a USB–serial adapter)

To allow access without root:

```bash
sudo usermod -aG dialout $USER
```

Log out and back in (or reboot) for the group change to take effect.

### 2. Race Manager (Processing)

- Install **Processing** from [processing.org](https://processing.org) (Version 4.x recommended).
- Put the Race Manager sketch in a folder named `PWD_RaceManager04_Ver6bc` (same name as the `.pde` file, without the extension).
- Required layout:
  - `PWD_RaceManager04_Ver6bc.pde`
  - `Roster_Template.csv`, `User_Parameters.csv`
  - `data/` folder containing: `ArialNarrow-Bold-48.vlw`, `BillV_Logo.png`, `PPN_Table-4.csv`
- Open `PWD_RaceManager04_Ver6bc.pde` in Processing and run (Play button).

**Linux-specific behavior:**

- **Default file path:** The program uses the sketch folder as the default path (no need to edit a Windows path in the code).
- **Serial port:** When you click “Select Com”, you will see Linux port names (e.g. `a = /dev/ttyACM0`). Choose the letter for your timer’s port.
- **Reports:** Race plans and results are saved as `.doc` (RTF-style) and `.csv`. Open them with LibreOffice, OpenOffice, or any text editor; `launch()` in Processing will use your system’s default application (e.g. `xdg-open` on Linux).

### 3. Optional: view reports from the shell

```bash
# Example: open the latest race results report (name will vary by date/time)
xdg-open "Race_Results_Rpt_YYYYMMDDHHMM.doc"
# Or with LibreOffice
libreoffice "Race_Results_Rpt_YYYYMMDDHHMM.doc"
```

---

## Quick reference (all platforms)

| Step        | What to do |
|------------|------------|
| Timer firmware | Upload `PWD_ETTimer04-C25.ino` to Arduino UNO; install Adafruit LED Backpack + GFX. |
| Race Manager    | Run `PWD_RaceManager04_Ver6bc.pde` in Processing; ensure `data/` and CSV files are in place. |
| First run       | On Setup tab: (1) Select serial port, (2) Import roster, (3) Create plan, (4) Set title/track length. |
| Running a race  | Connect timer via USB → Racing tab → Next Heat → run heats; results and reports are generated as you go. |

---

## Files in this repo

| File / folder           | Purpose |
|-------------------------|--------|
| `PWD_ETTimer04-C25.ino` | Arduino UNO timer firmware. |
| `PWD_RaceManager04_Ver6bc.pde` | Processing Race Manager (Linux/Windows/macOS). |
| `data/`                 | Font, logo, PPN table (must sit in `data/` next to the `.pde`). |
| `User_Parameters.csv`    | Report title, track length, throw-out, speed units, scale. |
| `Roster_Template.csv`   | Template for racer roster (LastName, FirstName, CarNo, Group). |
| `PWD04_Timer04_UserManual_VerC25.pdf` | Full user manual. |
| `setup.sh`                            | Interactive setup: default path, Processing install, dialout (Linux). |

---

## Troubleshooting (Linux)

- **“Serial port is not available” / permission denied**  
  Add your user to the `dialout` group (see above) and log out/in.

- **No serial ports in “Select Com”**  
  Connect the timer over USB; try another cable/port. Check with `ls /dev/ttyACM* /dev/ttyUSB*` (with timer plugged in).

- **Reports don’t open when clicking View/Print**  
  Ensure a default application is set for `.doc` (e.g. `xdg-mime default libreoffice-writer.desktop application/msword` or your preferred app). You can always open the saved files from the sketch or roster folder manually.

- **Roster or reports in the wrong folder**  
  When you import a roster, the program saves reports to the **same directory as that roster file**. Use a dedicated folder (e.g. `~/Race_Documents`) and choose a roster from there.

---

For full wiring, operation, and race rules, see **PWD04_Timer04_UserManual_VerC25.pdf**.
