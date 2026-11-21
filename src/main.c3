module pshut;
import std::io;

fn void main(String[] args)
{
	if (args.len < 2)
	{
		io::printn("A file or folder must be provided.");
		return;
	}

	String targetPath = args[1];

	if (file::is_file(targetPath))
	{
		io::printn("The path is a file.");
	}
	else if (file::is_dir(targetPath))
	{
		io::printn("The path is a folder.");
	}
	else
	{
		io::printfn("The file %s does not appear to exist.", targetPath);
	}
}
