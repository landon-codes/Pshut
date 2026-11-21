module pshut;
import std::os::process;
import std::os::env;
import std::core::mem;
import std::io;

// TODO: Make this function not assume success.
fn void copy_app_dir(String appDirPath, String targetOutput)
{
	String[] copyCommand = { "cp", "-r", appDirPath, targetOutput };

	Process proc = process::spawn(copyCommand)!!;
	defer proc.destroy();

	const sz BUFFER_SIZE = 1024;
	char[BUFFER_SIZE] errorBuffer;
	sz bytes_read        = proc.read_stderr(&errorBuffer, BUFFER_SIZE)!!;

	int exit_code = proc.join()!!;

	if (bytes_read > 0) io::printfn("Errors: %s", (String)errorBuffer[:bytes_read]);

	io::printfn("Copy command exited with code: %d", exit_code);
}

fn void main(String[] args)
{
	if (args.len < 2)
	{
		io::printn("A file or folder must be provided.");
		return;
	}

	// This is hardcoded for now but wil be changed later.
	String applicationDirectory = string::tformat("%s/Apps", env::tget_var("HOME")!!);

	String targetPath = args[1];

	if (file::is_file(targetPath))
	{
		io::printn("The path is a file.");
	}
	else if (file::is_dir(targetPath))
	{
		copy_app_dir(targetPath, applicationDirectory);
	}
	else
	{
		io::printfn("The file %s does not appear to exist.", targetPath);
	}
}
