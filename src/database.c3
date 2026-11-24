module database;
import std::encoding::json;
import std::collections::object;
import std::io;
import pshut;

fn Path? get_database_path(Allocator allocator)
{
	Path homeDir = path::home_directory(allocator)!;
	defer homeDir.free(allocator);

	return (Path)string::format(allocator, "%s/.local/share/pshut/applications.json", homeDir);
}

fn void initialize_database()
{
	@pool()
	{
		Path databasePath = get_database_path(tmem)!!;

		if (path::exists(databasePath)) return;

		// Writes an empty json file.
		(void)pshut::create_dir(databasePath.parent());
		file::save(databasePath, "[]")!!;
	};
}

fn Object*? read_database(Allocator allocator)
{
	initialize_database();

	Object* database;

	@pool()
	{
		// Reads the database file
		String databasePath = get_database_path(tmem)!;
		File databaseFile   = file::open(databasePath, "r")!;
		defer databaseFile.close();

		database = json::load(allocator, &databaseFile)!;
	};

	return database;
}

fn void? write_database(Object* database)
{
	initialize_database();

	@pool()
	{
		String databasePath = get_database_path(tmem)!;
		File databaseFile   = file::open(databasePath, "w")!;
		defer databaseFile.close();

		json::marshal_to(&databaseFile, database, json::JsonIndent.SPACE_3)!;
	};
}

fn void? add_entry(String appName, String appDirectory)
{
	@pool()
	{
		Object* databaseContent = read_database(tmem)!;

		Object* applicationEntry = object::new_obj(tmem);
		applicationEntry.set("Name", appName);
		applicationEntry.set("Installation Directory", appDirectory);
		applicationEntry.set("Date Installed", pshut::get_current_date(tmem));

		databaseContent.push_object(applicationEntry);
		write_database(databaseContent)!;

		io::printn("Database updated.");
	};
}
