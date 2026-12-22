# MT-arduino-cli-scripts

Setup and build scripts leveraging Arduino CLI for compiling and uploading C++ code on Arduino microcontrollers without requiring an IDE. Scripts are available for various operating systems (including Windows and Linux).

## Project setup

Your Arduino C++ source code must be contained in a folder in your projects root directory called `src`, which should contain the main Arduino sketch file `src.ino`.

The following file is also mandatory and must also be present in your projects root directory:

- arduino-boards.txt

This file is used by setup/build scripts to build/compile/upload the project for the defined boards. The required Arduino cores are extracted from the defined boards and installed.

The required content for arduino-boards.txt is the FQBN (Fully Qualified Board Name) of each board. An example is shown below:

``` text
arduino:avr:uno
arduino:renesas_uno:minima
```

The following file is optional and if present, must also be in your projects root directory:

- arduino-libs.txt

This file is used by setup/build scripts to automatically install the defined libraries.

Example content for arduino-libs.txt is shown below:

``` text
MT-arduino-rotary-encoder@1.1.1
MT-arduino-momentary-button@3.0.2
MT-arduino-stepper-driver@3.1.2
```

To prevent Git from tracking the `build` folder created when building the project, you may include the following in your .gitignore:

``` text
build
```

The setup/build scripts can be added to your project using Git Submodules by running the following command:

``` shell
git submodule add https://github.com/Morgritech/MT-arduino-cli-scripts external/mt-arduino-cli-scripts
```

The resulting project folder structure should look like this:

``` text
Project
├─ external
│   └─ mt-arduino-cli-scripts
|       |─ setup-build-linux.sh
│       └─ setup-build-windows.ps1
├─ src
│   ├─ some_other_file.cpp
│   ├─ some_other_file.h
│   └─ src.ino
├─ arduino-boards.txt
├─ arduino-libs.txt
```

If you've cloned a project containing the scripts as a submodule, the files must be brought in by running the following command:

``` shell
git submodule update --init --recursive
```

If the scripts are updated in this repository, you can bring in the updates to your project by running the following commands:

``` shell
git submodule update --remote external/mt-arduino-cli-scripts
git add external/mt-arduino-cli-scripts
git commit -m "Update mt-arduino-cli-scripts submodule to new commit."
```

Anyone who performs a `git pull` on the project after the submodule has been updated as described above must run the following command:

``` shell
git submodule update --recursive
```

## Setup and build scripts

The following sections will assume that the submodule was created exactly as described above, however, you may replace `external/mt-arduino-cli-scripts` in the above and following commands with your desired directory. The commands described in the following sections must be executed in the projects root directory to allow directory paths to resolve correctly.

> [!NOTE]
> Running the scripts to setup your device will install arduino-cli and other dependencies (Arduino cores and libraries) on the device.

Adding arduino-cli to the environment path during setup allows you to run `arduino-cli` commands (if desired) directly without specifying the full path to the arduino-cli executable (i.e, typically `%ProgramFiles%\Arduino CLI` on Windows or `~/bin` on Linux).

When running the scripts to build the project, binaries from the build process will be created in a folder called `build`.

> [!NOTE]
> When running the script to build AND upload the project, only the first board defined in arduino-boards.txt is built and uploaded, and this must be the board connected at the serial port, or the operation may fail.

### Windows

Open a PowerShell terminal, navigate to the project directory, and run the commands in the following sections.

**Setup a Windows device ready to build the project.**

Print help/usage instructions:

``` shell
external\mt-arduino-cli-scripts\setup-build-windows.ps1 -help
```

Setup the project:

This installs arduino-cli, and, arduino cores and libraries.

``` shell
external\mt-arduino-cli-scripts\setup-build-windows.ps1 -setup
```

To optionally add arduino-cli to Windows environment path (current session) during the setup, use the following:

``` shell
external\mt-arduino-cli-scripts\setup-build-windows.ps1 -setup --path
```

**Build and optionally upload the project.**

Build only:

``` shell
external\mt-arduino-cli-scripts\setup-build-windows.ps1 -build
```

Build and upload:

``` shell
external\mt-arduino-cli-scripts\setup-build-windows.ps1 -build --port <serial-port> --upload
```

e.g.;

``` shell
external\mt-arduino-cli-scripts\setup-build-windows.ps1 -build --port COM3 --upload
```

### Linux

Open a terminal, navigate to the project directory, and run the commands in the following sections.

**Setup a Linux device ready to build the project.**

In order for Arduino tools to access the ports (e.g., to upload the programme to a board), your username/log-in name must be added to the dialout group:

``` shell
sudo usermod -a -G dialout <username>
```

Replace `<username>` with your actual username/log-in name. You will need to log-out and back in again for changes to take effect.

Print help/usage instructions:

``` shell
external/mt-arduino-cli-scripts/setup-build-linux.sh -help
```

Setup the project:

This installs arduino-cli, and, arduino cores and libraries.

``` shell
source external/mt-arduino-cli-scripts/setup-build-linux.sh -setup
```

To optionally add arduino-cli to Linux environment path (current session) during the setup, use the following:

``` shell
source external/mt-arduino-cli-scripts/setup-build-linux.sh -setup --path
```

**Build and optionally upload the project.**

Build only:

``` shell
external/mt-arduino-cli-scripts/setup-build-linux.sh -build
```

Build and upload:

``` shell
external/mt-arduino-cli-scripts/setup-build-linux.sh -build --port <serial-port> --upload
```

e.g.;

``` shell
external/mt-arduino-cli-scripts/setup-build-linux.sh -build --port /dev/ttyACM0 --upload
```

### Running arduino-cli directly (Windows or Linux)

Once arduino-cli is installed as described above, the commands can be used directly in the terminal. This can be useful if more functionality is required, beyond what the setup and build scripts provide. See the official [Arduino CLI](https://arduino.github.io/arduino-cli) website for more information.

If you added arduino-cli to your devices environment path:

``` shell
arduino-cli <commands>
```

If you did not add arduino-cli to your devices environment path, the full path must be given with the command.

For windows:

``` shell
"%ProgramFiles%\Arduino CLI\arduino-cli" <commands>
```

For Linux:

``` shell
~/bin/arduino-cli <commands>
```
