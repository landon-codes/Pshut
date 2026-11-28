module pshut::database;
import std::encoding::json;
import std::collections::object;
import std::io;
import pshut;

excuse FAILED_TO_READ_DATABASE;
excuse DATABASE_MALFORMED;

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

		if (path::exists(databasePath))
		{
			// Tries to check if the file is in a valid format.
			String fileContent = (String)file::load(tmem, databasePath)!!;

			if (fileContent != "") return;

			(void)tools::create_dir(databasePath.parent());
			file::save(databasePath, "[]")!!;
		}
		else
		{
			// Writes an empty json file.
			(void)tools::create_dir(databasePath.parent());
			file::save(databasePath, "[]")!!;
		}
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

fn bool? database_contains_app(String appName)
{
	@pool()
	{
		Object*? databaseContent = read_database(tmem);

		if (try databaseContent)
		{
			for (int i = 0; i < databaseContent.len(); i++)
			{
				Object* currentApp     = databaseContent.get_at(i);
				String? currentAppName = currentApp.get_string("Name");

				if (try currentAppName)
				{
					if (appName == currentAppName) return true;
				}
				else
				{
					return DATABASE_MALFORMED~;
				}
			}

			// Runs only if no application with the given name has been found
			return false;
		}
	};

	return FAILED_TO_READ_DATABASE~;
}

fn void? add_entry(String appName, String appDirectory)
{
	@pool()
	{
		Object* databaseContent = read_database(tmem)!;

		if (database_contains_app(appName)!) return;

		Object* applicationEntry = object::new_obj(tmem);
		applicationEntry.set("Name", appName);
		applicationEntry.set("Installation Directory", appDirectory);
		applicationEntry.set("Date Installed", tools::get_current_date(tmem));

		databaseContent.push_object(applicationEntry);
		write_database(databaseContent)!;

		io::printn("Database updated.");
	};
}

fn void remove_entry(String appName)
{
	// DEBUG
	io::printfn("App name: %s", appName);

	@pool()
	{
		Object* databaseContent = read_database(tmem)!!;

		if (!database_contains_app(appName)!!) return;

		for (int i = 0; i < databaseContent.len(); i++)
		{
			Object* currentEntry = databaseContent.get_at(i);

			if (currentEntry.get_string("Name")!! == appName)
			{
				databaseContent.array.remove_at(i);

				// DEBUG
				io::printfn("Entry removed at index %d", i);

				break;
			}
		}

		write_database(databaseContent)!!;

		io::printn("Database updated.");
	};
}
