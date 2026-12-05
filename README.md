# Pshut
Pshut is an opinionated application manager for Linux systems.
It is used to install, uninstall, and update user-level applications.

Pshut cannot pull applications from the web, or from repositories.
The app is dependant on the user having the binary for an application.

## How it Works
When you install an app with Pshut, the application copies the application
to a specific directory and automatically generates links to the application
which are saved in `~/.local/bin`.

When saving a folder, Pshut copies the contents of the folder to the applications
directory and searches the root of the folder for any executables (or files
without an extension). Any executables found are automatically added to the path.

When saving a single application, Pshut copies the application to the application
directory and adds that file to the path.

Pshut keeps a log file at `~./local/share/pshut` which keeps track of the installed
applications.

## Installation
You can either build Pshut from the source, or download a pre-compiled binary.
The binary is compiled for `x86_64` systems. If you are using an Arm system, 
you may need to compile the binary yourself.

### Binary Installation
If you choose to install Pshut from a binary, you will follow these steps:
1. Download the pre-compiled binary from the [github](https://github.com/landon-codes/pshut)
release page.
2. Change into the directory where you saved the binary
3. Run `./pshut pshut`

### Self Compilation
If you choose to build pshut from the source, you will need to follow these steps:
1. Download the [C3](https://c3-lang.org) compiler
2. Clone or download the source code
3. Change into the source directory
4. Run `c3c build`
5. Run `./build/pshut build/pshut` (installs Pshut)

## Usage
These are the following commands that Pshut supports:
1. `pshut <application_path>` -> Installs an application
2. `pshut -l` -> Lists the installed applications
3. `pshut -u <application_name>` -> Uninstalls an application
4. `pshut -u <application_path>` -> Updates an application

### Installation Command
This command takes only the path of the application which you want to install.
Pshut writes an entry to the database and tries to detect the name of the 
application from either the name of the folder or file used to install.
Everything else functions as described under [How it Works](#how-it-works).

### List Command
This command reads the database stored at `~/.local/share/pshut` and lists
all the applications written in the database.

### Uninstall Command
The uninstall command takes the name of the application you which to uninstall.
This name is derived from the name of the file or folder that was used to
uninstall the application. Run `pshut -l` to list all the installed applications.

### Update Command
The update command takes the path to a new application. It expects the name of
the file or folder being installed to match that of an application already
installed.

If a matching application is found, Pshut uninstalls the application and
installs the new application given from the path in its place.

## License
This application is under the terms of the MIT license.

## Contributions
Contributions are welcome! Feature suggestions can be given, but it is preferred
that you push some kind of work with your suggestion. Breaking or otherwise large
changes must first be discussed before they are implemented.

Suggestions, pull requests, or issues can be submitted on the [github page](https://github.com/landon-codes/pshut).

## Roadmap
1. Clean and simplify the codebase
2. Implement a help command
3. Implement custom logging options
4. Implement configuration for the application and path directories
5. Implement a system for generating .desktop files

I would like to make Pshut compatible with installing application from links
or GitHub repositories, but I can't think of a suitable method to implement this.
This feature would be a good example for a contribution or suggestion!
