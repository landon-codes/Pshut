module pshut::tools;

import std::io::path;
import std::io::file;
import std::os::process;
import std::core::mem;
import std::collections::list;
import std::time;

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

fn void delete_path(String path, bool isDir)
{
	String[] deleteCommand;
	if (isDir)
	{
		deleteCommand = { "rm", path, "-r" };
	}
	else
	{
		deleteCommand = { "rm", path };
	}

	Process proc = process::spawn(deleteCommand)!!;
	defer proc.destroy();

	const sz BUFFER_SIZE = 1024;
	char[BUFFER_SIZE] errorBuffer;
	sz bytesRead         = proc.read_stderr(&errorBuffer, BUFFER_SIZE)!!;

	int exitCode = proc.join()!!;

	if (bytesRead > 0) io::printfn("Errors: %s", (String)errorBuffer[:bytesRead]);
	io::printfn("File deletion exited with code: %d", exitCode);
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

fn String get_app_name(Path filePath)
{
	int pathLen = filePath.len;

	if (filePath[pathLen - 1] == '/')
	{
		return get_file_name((Path)filePath.parent()!!)!!;
	}
	else
	{
		return get_file_name((Path)filePath.basename())!!;
	}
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
