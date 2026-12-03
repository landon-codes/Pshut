module pshut;

import std::io;
import std::io::path;
import std::os::env;
import std::collections::object;
import pshut::database;

excuse APP_NOT_FOUND;

fn void? install_file(Path targetPath, String applicationDirectory, String pathDir)
{
	@pool()
	{
		String fileBaseName    = targetPath.basename();
		String applicationName = tools::get_file_name(targetPath)!;

		// Get's the output directory for the app
		// TODO: Improve error handling
		String outputDirectory = string::tformat("%s/%s", applicationDirectory, applicationName);
		String outputFile      = string::tformat("%s/%s", outputDirectory, fileBaseName);

		tools::copy_app(targetPath, outputFile);

		tools::create_symlink(outputFile, string::tformat("%s/%s", pathDir, fileBaseName))!!;

		database::add_entry(applicationName, outputDirectory)!;
	};
}

fn void? install_folder(Path targetPath, String applicationDirectory, String pathDir)
{
	@pool()
	{
		tools::copy_app(targetPath, applicationDirectory);

		// Create symlinks for binaries.
		PathList executables = tools::get_executables((Path)targetPath)!;
		foreach (exec : executables)
		{
			String outputFile = string::tformat("%s/%s", pathDir, exec);
			String originalFile = string::tformat(
				"%s/%s/%s",
				applicationDirectory,
				((Path)targetPath).basename(),
				exec
			);

			tools::create_symlink(originalFile, outputFile)!!;
		}

		// Tries to get the application name
		String applicationName;
		int pathLength = targetPath.len;
		if (targetPath[pathLength - 1] == '/')
		{
			applicationName = targetPath.parent()!!;
		}
		else
		{
			applicationName = targetPath.basename();
		}

		String installationDirectory = string::tformat("%s/%s", applicationDirectory, applicationName);

		database::add_entry(applicationName, installationDirectory)!!;
	};
}

fn void? install_application(Path targetPath, Path applicationDirectory, Path pathDirectory)
{
	if (file::is_file(targetPath))
	{
		install_file(targetPath, applicationDirectory, pathDirectory)!!;
	}
	else if (file::is_dir(targetPath))
	{
		install_folder((Path)targetPath, applicationDirectory, pathDirectory)!!;
	}
	else
	{
		io::printfn("The file %s does not appear to exist.", targetPath);
		io::printn("\npshut <application_path>");
	}
}

fn void? uninstall_app(String applicationName, String pathDir)
{
	@pool()
	{
		bool databaseContainsApp = database::database_contains_app(applicationName)!;
		if (!databaseContainsApp) return APP_NOT_FOUND~;

		Object* databaseContent = database::read_database(tmem)!;
		Object* applicationEntry;

		// Get's the application
		for (int i = 0; i < databaseContent.len(); i++)
		{
			Object* currentApp = databaseContent.get_at(i);
			if (currentApp.get_string("Name")!! == applicationName) applicationEntry = currentApp;
		}

		Path installationDirectory = (Path)applicationEntry.get_string("Installation Directory")!;
		PathList executables       = tools::get_executables(installationDirectory)!;

		// Removes the apps from the path
		foreach (executable : executables)
		{
			String pathExecutable = string::tformat("%s/%s", pathDir, executable);
			tools::delete_path(pathExecutable, isDir: false);
		}

		// Removes the installed directory
		tools::delete_path(installationDirectory, isDir: true);
		database::remove_entry(applicationName);
	};
}

fn void main(String[] args)
{
	if (args.len < 2)
	{
		io::printn("A file or folder must be provided.");
		return;
	}

	// These paths are hardcoded for now but wil be changed later.
	Path homeDir              = (Path)env::tget_var("HOME")!!;
	Path applicationDirectory = (Path)string::tformat("%s/Apps", homeDir);
	Path pathDir              = (Path)string::tformat("%s/.local/bin", homeDir);

	String command = args[1];

	if (command == "-u" || command == "--uninstall")
	{
		if (args.len < 3)
		{
			io::printn("Please specify which application to uninstall.\n\npshut -u <application_name>");
			return;
		}

		String applicationPath = args[2];

		if (!database::database_contains_app(applicationPath)!!)
		{
			io::printn("That app is not installed.");
			return;
		}

		uninstall_app(applicationPath, pathDir)!!;
	}
	else if (command == "-l" || command == "--list")
	{
		Object* databaseContent = database::read_database(tmem)!!;

		if (databaseContent.len() <= 0)
		{
			io::printn("Nothing is installed.");
			return;
		}

		foreach (entry : databaseContent.array)
		{
			io::printfn("%s", entry.get_string("Name")!!);
		}
	}
	else if (command == "-n" || command == "--new" || command == "--update")
	{
		if (args.len < 3)
		{
			io::printn("Please specify the path for the application used to update.\n\npshut -n <application_name>");
			return;
		}

		// Get the name of the app
		Path appPath   = (Path)args[2];
		String appName = tools::get_app_name(appPath);

		if (!database::database_contains_app(appName)!!)
		{
			io::printn("That app is not installed.\nRun 'pshut -l' to see what applications that are installed.");
			return;
		}

		uninstall_app(appName, pathDir)!!;
		install_application(appPath, applicationDirectory, pathDir)!!;
	}
	else // To install an application.
	{
		// Get's the name of the app
		String appName = tools::get_app_name((Path)command);

		if (database::database_contains_app(appName)!!)
		{
			io::printn("That app is already installed.\n Use `-n` to update it.");
			return;
		}

		install_application((Path)command, applicationDirectory, pathDir)!!;
	}
}
