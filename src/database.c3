module database;
import std::encoding::json;
import std::collections::object;
import std::io;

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
		File databaseFile = file::open(databasePath, "w")!!;
		defer databaseFile.close()!!;
		databaseFile.write("{}")!!;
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
