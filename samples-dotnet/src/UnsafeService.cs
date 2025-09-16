using System.Data;
using Microsoft.Data.Sqlite;

namespace UnsafeLib;

public class UnsafeService
{
    public static List<string> FindUsersByName_Unsafe(string name)
    {
        using var conn = new SqliteConnection("Data Source=:memory:");
        conn.Open();
        Seed(conn);

        using var cmd = conn.CreateCommand();
        cmd.CommandText = $"SELECT Name FROM Users WHERE Name = '{name}'";
        using var reader = cmd.ExecuteReader();

        var result = new List<string>();
        while (reader.Read())
            result.Add(reader.GetString(0));
        return result;
    }

    public static List<string> FindUsersByName_Safe(string name)
    {
        using var conn = new SqliteConnection("Data Source=:memory:");
        conn.Open();
        Seed(conn);

        using var cmd = conn.CreateCommand();
        cmd.CommandText = "SELECT Name FROM Users WHERE Name = ";
        cmd.Parameters.AddWithValue("", name);
        using var reader = cmd.ExecuteReader();

        var result = new List<string>();
        while (reader.Read())
            result.Add(reader.GetString(0));
        return result;
    }

    private static void Seed(SqliteConnection conn)
    {
        using var create = conn.CreateCommand();
        create.CommandText = "CREATE TABLE Users (Name TEXT NOT NULL);";
        create.ExecuteNonQuery();

        using var insert = conn.CreateCommand();
        insert.CommandText = "INSERT INTO Users (Name) VALUES ('alice'), ('bob'), ('charlie');";
        insert.ExecuteNonQuery();
    }
}