Write-Host ""

# Check admin privileges.
<#
$Identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$Principal = [Security.Principal.WindowsPrincipal]::new($Identity)
if (-not $Principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator))
{
  Write-Error "Please run as administrator."
  Write-Host ""
  exit 1
}
#>

# Check the script is being run from the project root directory (contains the src folder).
if (-not (Test-Path "src")) {
  Write-Error "This script must be run from the project root directory."
  Write-Host ""
  exit 1
}

# Colours.

$ErrorColour = [ConsoleColor]::Red
#$SuccessColour = [ConsoleColor]::Green
#$WarningColour = [ConsoleColor]::Yellow
$SubHeadingColour = [ConsoleColor]::Blue
#$DebugColour = [ConsoleColor]::Magenta
$HeadingColour = [ConsoleColor]::Cyan

# Directories and files.
# Use Join-Path as it handles path separators automatically,
# e.g., "out\arduino.cfg" (Linux) or "out/arduino.cfg" (Windows).

$ScriptName = Split-Path $PSCommandPath -Leaf

# Arduino CLI.
$script:ArduinoCliDir = Join-Path $env:ProgramFiles "Arduino CLI" # C:\Program Files\Arduino CLI
$script:ArduinoCliExe = Join-Path $ArduinoCliDir "arduino-cli.exe"

# File listing the arduino boards (in the form of FQBN). Cores will be extracted from the FQBN.
$BoardsFile = "arduino-boards.txt"

# File listing the arduino libraries (in the form of "library_name@version_number").
$LibrariesFile = "arduino-libs.txt"

# Sketch directory.
$SketchDir = "src" # ./src

# Build directory.
$BuildDir = "build" # ./build

# Command-line parameters.

$CmdSetup = "-setup"
$ArgPath  = "--path"
$CmdBuild = "-build"
$CmdHelp  = "-help"

# Functions.

function Update-ArduinoCliExe {
  # Dynamically obtain the arduino-cli path. Uncomment (and adjust search path) if needed (e.g., if the install location changes frequently).
<#
  $script:ArduinoCliDir = Get-ChildItem `
    "$env:ProgramFiles" `
    -Recurse `
    -Filter "arduino-cli.exe" `
    -ErrorAction SilentlyContinue |
    Select-Object -First 1 -ExpandProperty FullName

  if (-not $ArduinoCliDir) {
    Write-Host "Error: arduino-cli.exe not found." -ForegroundColor $ErrorColour
    Write-Host ""
    exit 1
  }

  $script:ArduinoCliExe = Join-Path $ArduinoCliDir "arduino-cli.exe"
#>
}

function Install-ArduinoCli {
  param([switch]$AddToPath)

  Write-Host "...Installing Arduino CLI..." -ForegroundColor $HeadingColour
  Write-Host ""
  
  winget install --accept-package-agreements -e ArduinoSA.CLI
  Write-Host ""

  Update-ArduinoCliExe

  if ($AddToPath) {
    # Add arduino CLI directory to Windows environment path (current session) so it can be executed directly.
    Write-Host "...Adding Arduino CLI to the Windows environment path..."
    Write-Host ""

    $env:PATH += ";$ArduinoCliDir"
  }

  & $ArduinoCliExe version
  Write-Host ""
}

function Install-Dependencies {

  Update-ArduinoCliExe

  Write-Host "...Installing and setting up project dependencies..." -ForegroundColor $HeadingColour
  Write-Host ""

  Write-Host "...Installing Arduino platforms/cores..."
  Write-Host ""

  & $ArduinoCliExe core update-index

  # Read one line at a time.
  # Split text separated by colon (:).
  foreach ($Board in Get-Content $BoardsFile) {
    # Ignore blank lines.
    if ([string]::IsNullOrWhiteSpace($Board)) { continue }

    $Parts = $Board.Split(':')
    if ($Parts.Count -ge 2) {
      $Core = "$($Parts[0]):$($Parts[1])"
      & $ArduinoCliExe core install $Core
    }
  }

  if (-not (Test-Path $LibrariesFile -PathType Leaf)) { return }

  Write-Host ""

  Write-Host "...Installing Arduino libraries..."
  Write-Host ""

  & $ArduinoCliExe lib update-index

  foreach ($Library in Get-Content $LibrariesFile) {
    if ([string]::IsNullOrWhiteSpace($Library)) { continue }

    & $ArduinoCliExe lib install $Library
  }
  
  Write-Host ""
}

function Start-Setup {
  param([switch]$AddToPath)

  Install-ArduinoCli -AddToPath:$AddToPath
  Install-Dependencies
}

function Start-Build {
  param([string[]]$BuildArgs)

  Update-ArduinoCliExe

  Write-Host "...Compiling the project..." -ForegroundColor $HeadingColour
  Write-Host ""

  # Build for multiple boards.
  # Read one line at a time (No spaces or tabs as delimiters).
  foreach ($Board in Get-Content $BoardsFile) {
    if ([string]::IsNullOrWhiteSpace($Board)) { continue }

    Write-Host "Board: $Board"
    # Replace ":" with "-" to create the build sub-folder with the board name.
    $BuildSubdir = $Board -replace ':','-'
    $BuildPath = Join-Path $BuildDir $BuildSubdir
    # Compile clean (no cache) and use command line args (2nd onwards) if passed to the script.
    & $ArduinoCliExe compile -b $Board $SketchDir --clean --build-path $BuildPath $BuildArgs

    # If upload is required, only build and upload for the first defined board.
    if ($BuildArgs -contains '--upload') { break }
  }

  Write-Host ""
}

function Show-Help {
  Write-Host "...Help..." -ForegroundColor $HeadingColour
  Write-Host ""
  Write-Host "Available commands are:" -ForegroundColor $SubHeadingColour
@"
$CmdSetup  Install arduino-cli (Add optional flag $ArgPath to add it to the Windows environment path) and project dependencies (Arduino cores and libraries).
$CmdBuild  Compile the project. Add optional arduino-cli flags if desired (e.g., to upload the programme to the board).
$CmdHelp   Show available commands.
"@ | Write-Host
  Write-Host ""
  Write-Host "Usage:" -ForegroundColor $SubHeadingColour
@"
$ScriptName <command>
$ScriptName $CmdSetup [optional flag: $ArgPath]
$ScriptName $CmdBuild [optional arduino-cli compile flags]
$CmdHelp
"@ | Write-Host
  Write-Host ""
  Write-Host "Examples:" -ForegroundColor $SubHeadingColour
@"
$ScriptName $CmdSetup
$ScriptName $CmdSetup $ArgPath
$ScriptName $CmdBuild --port COM3 --upload
"@ | Write-Host
  Write-Host ""
}

# Script.

switch ($args[0]) {
  $CmdSetup { Start-Setup -AddToPath ($args.Count -gt 1 -and $args[1] -eq $ArgPath) }
  $CmdBuild { Start-Build -BuildArgs @($args | Select-Object -Skip 1) }
  $CmdHelp { Show-Help }
  default {
    Write-Host "Error: Invalid command." -ForegroundColor $ErrorColour
    Write-Host ""
    Show-Help
    exit 1
  }
}

Write-Host "...End..." -ForegroundColor $HeadingColour
Write-Host ""