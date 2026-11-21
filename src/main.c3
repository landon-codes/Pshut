module pshut;
import std::os::process;
import std::os::env;
import std::core::mem;
import std::io;

excuse TOO_FEW_ELEMENT;

// TODO: Make this function not assume success.
fn void? create_dir(String dir)
{
	String[] mkdirCommand = { "mkdir", "-p", dir };

	Process proc = process::spawn(mkdirCommand)!!;
	defer proc.destroy();

	const sz BUFFER_SIZE = 1024;
	char[BUFFER_SIZE] errorBuffer;
	sz bytes_read        = proc.read_stderr(&errorBuffer, BUFFER_SIZE)!;

	int exit_code = proc.join()!;

	if (bytes_read > 0) io::printfn("Errors: %s", (String)errorBuffer[:bytes_read]);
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
	sz bytes_read        = proc.read_stderr(&errorBuffer, BUFFER_SIZE)!!;

	int exit_code = proc.join()!!;

	if (bytes_read > 0) io::printfn("Errors: %s", (String)errorBuffer[:bytes_read]);

	io::printfn("Copy command exited with code: %d", exit_code);
}

fn String? get_file_name(Path filePath)
{
	String fileWithExtension = filePath.basename();

	// Find the character where extension begins
	int indexAtExtension = 0;
	foreach (index, character : fileWithExtension)
	{
		if (character != '.') continue;

		indexAtExtension = (int)index;
		break;
	}

	if (indexAtExtension <= 1) return TOO_FEW_ELEMENT~;

	return fileWithExtension[..indexAtExtension - 1];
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
		// Get's the output directory for the app
		// TODO: Improve error handling
		String outputDirectory = string::tformat("%s/%s", applicationDirectory, get_file_name((Path)targetPath)!!);
		String outputFile      = string::tformat("%s/%s", outputDirectory, ((Path)targetPath).basename());

		copy_app(targetPath, outputFile);
	}
	else if (file::is_dir(targetPath))
	{
		copy_app(targetPath, applicationDirectory);
	}
	else
	{
		io::printfn("The file %s does not appear to exist.", targetPath);
	}
}
