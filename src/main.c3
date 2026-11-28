module pshut;

import std::io;
import std::io::path;
import std::os::env;
import pshut::database;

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
			String outputFile   = string::tformat("%s/%s", pathDir, exec);
			String originalFile = string::tformat("%s/%s/%s", applicationDirectory, ((Path)targetPath).basename(), exec);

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

fn void main(String[] args)
{
	if (args.len < 2)
	{
		io::printn("A file or folder must be provided.");
		return;
	}

	// These paths are hardcoded for now but wil be changed later.
	String homeDir              = env::tget_var("HOME")!!;
	String applicationDirectory = string::tformat("%s/Apps", homeDir);
	String pathDir              = string::tformat("%s/.local/bin", homeDir);

	String targetPath = args[1];

	if (file::is_file(targetPath))
	{
		install_file((Path)targetPath, applicationDirectory, pathDir)!!;
	}
	else if (file::is_dir(targetPath))
	{
		install_folder((Path)targetPath, applicationDirectory, pathDir)!!;
	}
	else
	{
		io::printfn("The file %s does not appear to exist.", targetPath);
	}
}
