module pshut;
import std::os::process;
import std::os::env;
import std::core::mem;
import std::io;
import std::collections::list;
import std::time;
import database;

excuse TOO_FEW_ELEMENT;
excuse INVALID_ARGUMENT;

// TODO: Make this function not assume success.
fn void? create_symlink(String file, String destination)
{
	String[] symlinkCommand = { "ln", "-s", file, destination };

	Process proc = process::spawn(symlinkCommand)!;
	defer proc.destroy();

	const sz BUFFER_SIZE = 1024;
	char[BUFFER_SIZE] errorBuffer;
	sz bytesRead         = proc.read_stderr(&errorBuffer, BUFFER_SIZE)!;

	int exitCode = proc.join()!;

	if (bytesRead > 0) io::printfn("Errors: %s", (String)errorBuffer[:bytesRead]);
	io::printfn("Create symlink command finished with code: %d", exitCode);
}

// TODO: Make this function not assume success.
fn void? create_dir(String dir)
{
	String[] mkdirCommand = { "mkdir", "-p", dir };

	Process proc = process::spawn(mkdirCommand)!;
	defer proc.destroy();

	const sz BUFFER_SIZE = 1024;
	char[BUFFER_SIZE] errorBuffer;
	sz bytesRead         = proc.read_stderr(&errorBuffer, BUFFER_SIZE)!;

	int exitCode = proc.join()!;

	if (bytesRead > 0) io::printfn("Errors: %s", (String)errorBuffer[:bytesRead]);
	io::printfn("Create dir command finished with code: %d", exitCode);
}

// TODO: Make this function not assume success.
fn void copy_app(String appPath, String targetOutput)
{
	Path? pathParent = ((Path)targetOutput).parent();
	if (try pathParent)
	{
		create_dir(pathParent)!!;
	}

	String[] copyCommand = { "cp", "-r", appPath, targetOutput };

	Process proc = process::spawn(copyCommand)!!;
	defer proc.destroy();

	const sz BUFFER_SIZE = 1024;
	char[BUFFER_SIZE] errorBuffer;
	sz bytesRead         = proc.read_stderr(&errorBuffer, BUFFER_SIZE)!!;

	int exitCode = proc.join()!!;

	if (bytesRead > 0) io::printfn("Errors: %s", (String)errorBuffer[:bytesRead]);
	io::printfn("Copy command exited with code: %d", exitCode);
}

fn String? get_file_name(Path filePath)
{
	String fileWithExtension = filePath.basename();

	// Find the character where extension begins
	int indexAtExtension  = 0;
	bool missingExtension = true;
	foreach (index, character : fileWithExtension)
	{
		if (character != '.') continue;

		indexAtExtension = (int)index;
		missingExtension = false;
		break;
	}

	// Returns the name of the file if no extension if given.
	if (missingExtension) return fileWithExtension;

	// Throws an error if the `.` is found too early.
	if (indexAtExtension <= 1) return TOO_FEW_ELEMENT~;

	return fileWithExtension[..indexAtExtension - 1];
}

fn PathList? get_executables(Path appDir)
{
	if (!file::is_dir(appDir)) return INVALID_ARGUMENT~;

	List{Path} applications;
	applications.init(mem);

	PathList files = path::ls(tmem, appDir, no_dirs: true, no_symlinks: true, recursive: false)!;

	foreach (file : files)
	{
		if (@ok(file.index_of_char('.'))) continue;

		applications.push(file);
	}

	if (files.len() > 0) return (PathList)applications;

	// Runs if no files are found.
	return NOT_FOUND~;
}

fn String get_current_date(Allocator allocator)
{
	DateTime now = datetime::now().to_local();

	return string::format(allocator, "%04d/%02d/%02d", now.year, now.month.ordinal + 1, now.day);
}

fn void? install_file(Path targetPath, String applicationDirectory, String pathDir)
{
	@pool()
	{
		String fileBaseName    = targetPath.basename();
		String applicationName = get_file_name(targetPath)!;

		// Get's the output directory for the app
		// TODO: Improve error handling
		String outputDirectory = string::tformat("%s/%s", applicationDirectory, applicationName);
		String outputFile      = string::tformat("%s/%s", outputDirectory, fileBaseName);

		copy_app(targetPath, outputFile);

		create_symlink(outputFile, string::tformat("%s/%s", pathDir, fileBaseName))!!;

		database::add_entry(applicationName, outputDirectory)!;
	};
}

fn void? install_folder(Path targetPath, String applicationDirectory, String pathDir)
{
	copy_app(targetPath, applicationDirectory);

	// Create symlinks for binaries.
	PathList executables = get_executables((Path)targetPath)!;
	foreach (exec : executables)
	{
		String outputFile   = string::tformat("%s/%s", pathDir, exec);
		String originalFile = string::tformat("%s/%s/%s", applicationDirectory, ((Path)targetPath).basename(), exec);

		create_symlink(originalFile, outputFile)!!;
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

	database::add_entry(applicationName, targetPath)!!;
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
