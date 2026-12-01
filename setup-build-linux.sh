#!/bin/bash

# Exit immediately if a command exits with a non-zero status.
set -e 

echo

# Check sudo.
#if [[ "$EUID" -ne 0 ]]; then
#  echo "Please run as root." >&2
#  exit 1
#fi

# Colours.

ERROR_COLOUR='\033[0;31m' # Red.
#SUCCESS_COLOUR='\033[0;32m' # Green.
#WARNING_COLOUR='\033[0;33m' # Yellow.
SUB_HEADING_COLOUR='\033[0;34m' # Blue.
#DEBUG_COLOUR='\033[0;35m' # Magenta.
HEADING_COLOUR='\033[0;36m' # Cyan. 
RESET_COLOUR='\033[0m'

# Directories and files.

SCRIPT_NAME=$(basename "$0")

# Arduino CLI.
ARDUINO_CLI_DIR="$HOME/bin" # home/<username>/bin OR ~/bin
ARDUINO_CLI_EXE="$ARDUINO_CLI_DIR/arduino-cli"

# File listing the arduino boards (in the form of FQBN). Cores will be extracted from the FQBN.
BOARDS_FILE="arduino-boards.txt"

# File listing the arduino libraries (in the form of "library_name@version_number").
LIBRARIES_FILE="arduino-libs.txt"

# Sketch directory.
SKETCH_DIR="src" # ./src

# Build directory.
BUILD_DIR="build" # ./build

# Command-line parameters.

CMD_SETUP="-setup"
CMD_CLI="-cli"
ARG_PATH="--path"
CMD_DEPS="-deps"
CMD_BUILD="-build"
CMD_HELP="-help"

# Functions.

install_arduino_cli() {
  local add_to_path=$1
  
  echo -e "${HEADING_COLOUR}...Installing Arduino CLI...${RESET_COLOUR}"
  echo

  pushd $PWD > /dev/null # Save current working directory + suppress the output of pushd.
  cd "$HOME" # Ensure we are in the "home/<username>" directory.
  sudo apt-get --no-install-recommends install -y curl
  curl -fsSL https://raw.githubusercontent.com/arduino/arduino-cli/master/install.sh | sh
  popd > /dev/null # Restore the working directory + suppress the output of popd.
  echo

  # Dynamically obtain the arduino-cli path. Uncomment (and adjust search path) if needed (e.g., if the install location changes frequently).
#  ARDUINO_CLI_DIR=$(find "$HOME" -type f -name "arduino-cli" 2>/dev/null | head -n 1)
#  ARDUINO_CLI_EXE="$ARDUINO_CLI_DIR/arduino-cli"

  if [[ $add_to_path == true ]]; then
    # Add arduino CLI directory to Linux environment path (current session) so it can be executed directly.
    echo ...Adding arduino-cli to the Linux environment path...
    echo

    PATH=$PATH:$ARDUINO_CLI_DIR # $PATH already exported by default.
  fi

  "$ARDUINO_CLI_EXE" version
  echo
}

install_dependencies() {
  echo -e "${HEADING_COLOUR}...Installing and setting up project dependencies...${RESET_COLOUR}"
  echo

  echo ...Installing arduino platforms/cores...
  echo

  "$ARDUINO_CLI_EXE" core update-index

  # Read one line at a time.
  # Ignore blank lines (cat does this by default).
  for board in $(cat "$BOARDS_FILE") ; do
    # Split text which are separated by colon (:) into 1st (first), 2nd (second) and 3rd (third) argument.
    # Carriage return '\r' must also be removed in-case file was created in Windows.
    IFS=':' read -r first second third <<< "${board%$'\r'}"
    core="$first:$second"
    "$ARDUINO_CLI_EXE" core install "$core"
  done

  unset IFS
  
  echo

  echo ...Installing arduino libraries...
  echo

  [[ -e "$LIBRARIES_FILE" ]] || return

  "$ARDUINO_CLI_EXE" lib update-index

  for library in $(cat "$LIBRARIES_FILE") ; do
    "$ARDUINO_CLI_EXE" lib install "${library%$'\r'}"
  done
  
  echo
}

start_setup()
{
  install_arduino_cli true
  install_dependencies
}

start_build() {
  local build_args=("$@") # Here for readability (Redundant as "$@" can be used directly in the function).

  echo -e "${HEADING_COLOUR}...Compiling the project...${RESET_COLOUR}"
  echo

  # Build for multiple boards.
  # Read one line at a time (No spaces or tabs as delimiters).
  for board in $(cat "$BOARDS_FILE") ; do
      # Replace ":" with "-" to create the build sub-folder with the board name.
      build_subdir="${board//:/-}"
      # Compile clean (no cache) and use command line args (2nd onwards) if passed to the script.
      # Carriage return '\r' must be removed in-case file was created in Windows.
      "$ARDUINO_CLI_EXE" compile -b "${board%$'\r'}" "$SKETCH_DIR" --clean --build-path "$BUILD_DIR/$build_subdir" "${build_args[@]}" # "${build_args[@]}" equivalent to "$@"
  done

  echo
}

show_help() {
  echo -e \
  "${HEADING_COLOUR}...Help...${RESET_COLOUR}

  ${SUB_HEADING_COLOUR}Available commands are:${RESET_COLOUR}
  $CMD_SETUP  Install arduino-cli (adds to the Linux environment path) and project dependencies (Arduino cores and libraries).
  $CMD_CLI    Install arduino-cli. Optional flag $ARG_PATH to add arduino-cli to the Linux environment path. 
  $CMD_DEPS   Install project dependencies (Arduino cores and libraries).
  $CMD_BUILD  Compile the project. Add optional arduino-cli flags if desired (e.g., to upload the programme to the board).
  $CMD_HELP   Show available commands.

  ${SUB_HEADING_COLOUR}Usage:${RESET_COLOUR}
  $SCRIPT_NAME <command>
  $SCRIPT_NAME $CMD_SETUP
  $SCRIPT_NAME $CMD_CLI [optional flag]
  $SCRIPT_NAME $CMD_BUILD [optional arduino-cli compile flags]

  ${SUB_HEADING_COLOUR}Examples:${RESET_COLOUR}
  $SCRIPT_NAME $CMD_CLI $ARG_PATH
  $SCRIPT_NAME $CMD_BUILD --port /dev/ttyACM0 --upload
  "
}

# Script.

case "$1" in

"$CMD_SETUP")
  start_setup
  ;;

"$CMD_CLI")
  if [[ $2 == $ARG_PATH ]]; then
    install_arduino_cli true
  else
    install_arduino_cli false
  fi
  ;;

"$CMD_DEPS")
  install_dependencies
  ;;

"$CMD_BUILD")
  start_build "${@:2}"
  ;;

"$CMD_HELP")
  show_help
  ;;

*)
  echo -e "${ERROR_COLOUR}Error: Invalid command.${RESET_COLOUR}"
  echo
  show_help
  ;;

esac

echo -e "${HEADING_COLOUR}...End...${RESET_COLOUR}"
echo