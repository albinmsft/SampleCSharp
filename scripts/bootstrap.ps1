New-Item -ItemType Directory -Force -Path agent/src, analysis, scripts, docs, samples-dotnet/src, samples-dotnet/tests, .github/workflows, .vscode | Out-Null

@"
# Node
node_modules/
npm-debug.log*
yarn.lock
pnpm-lock.yaml

# VS Code
.vscode/*.log
.vscode/ipch/

# CodeQL / analysis
analysis/*.sarif
analysis/*.json
analysis/db-*/

# .NET
bin/
obj/
*.user
*.suo

# Env
.env
"@ | Set-Content .gitignore -NoNewline

@"
root = true
[*]
charset = utf-8
end_of_line = lf
indent_size = 2
indent_style = space
insert_final_newline = true
trim_trailing_whitespace = true

[*.cs]
indent_size = 4
"@ | Set-Content .editorconfig -NoNewline

@"
{
  "recommendations": [
    "GitHub.copilot-chat",
    "ms-dotnettools.csdevkit",
    "ms-vscode.vscode-typescript-next"
  ]
}
"@ | Set-Content .vscode/extensions.json -NoNewline

@"
{
  "files.eol": "\n",
  "editor.formatOnSave": true,
  "typescript.tsdk": "agent/node_modules/typescript/lib",
  "dotnet.defaultSolution": "samples-dotnet/Samples.sln"
}
"@ | Set-Content .vscode/settings.json -NoNewline

@"
{
  "name": "securecopilot-agent",
  "version": "0.1.0",
  "private": true,
  "type": "module",
  "scripts": {
    "dev": "tsx watch src/server.ts",
    "start": "node dist/server.js",
    "build": "tsc -p tsconfig.json",
    "lint": "echo \"(add eslint later)\""
  },
  "dependencies": {
    "@copilot-extensions/preview-sdk": "^0.0.0",
    "express": "^4.19.2"
  },
  "devDependencies": {
    "tsx": "^4.16.0",
    "typescript": "^5.6.3"
  }
}
"@ | Set-Content agent/package.json -NoNewline

@"
{
  "compilerOptions": {
    "target": "ES2022",
    "module": "ES2022",
    "moduleResolution": "Node",
    "outDir": "dist",
    "rootDir": "src",
    "strict": true,
    "esModuleInterop": true
  },
  "include": ["src"]
}
"@ | Set-Content agent/tsconfig.json -NoNewline

@"
import express from "express";
import { verifyCopilotRequest, streamingResponse } from "@copilot-extensions/preview-sdk";

const app = express();
app.use(express.json());

app.get("/health", (_req, res) => res.status(200).send("ok"));

app.post("/chat", verifyCopilotRequest(), async (req, res) => {
  const { messages, repo, editorContext } = req.body ?? {};
  const summary = {
    messageCount: (messages ?? []).length,
    fileTargets: editorContext?.files?.map((f: any) => f.path) ?? []
  };
  return streamingResponse(res, [
    { type: "text", text: "👋 SecureCopilot at your service. Phase A is up and running." },
    { type: "text", text: `Files in context: ${summary.fileTargets.join(", ") || "(none)"}` }
  ]);
});

const port = Number(process.env.PORT || 3000);
app.listen(port, () => console.log(`[securecopilot] listening on http://localhost:${port}`));
"@ | Set-Content agent/src/server.ts -NoNewline

@"
PORT=3000
"@ | Set-Content agent/.env.example -NoNewline

@"
# Analysis
This folder will hold Semgrep and CodeQL outputs and helper scripts.
- semgrep.json → raw Semgrep results
- codeql.sarif → CodeQL SARIF output
- converters/ → JSON→SARIF tools (Phase D)
"@ | Set-Content analysis/README.md -NoNewline

# .NET scaffold
dotnet new sln --name Samples -o samples-dotnet | Out-Null
dotnet new classlib -n UnsafeLib -o samples-dotnet/src | Out-Null
dotnet new xunit -n UnsafeLib.Tests -o samples-dotnet/tests | Out-Null
dotnet sln samples-dotnet/Samples.sln add samples-dotnet/src/UnsafeLib.csproj | Out-Null
dotnet sln samples-dotnet/Samples.sln add samples-dotnet/tests/UnsafeLib.Tests.csproj | Out-Null
dotnet add samples-dotnet/tests/UnsafeLib.Tests.csproj package Microsoft.Data.Sqlite | Out-Null

@"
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
        cmd.CommandText = "SELECT Name FROM Users WHERE Name = $name";
        cmd.Parameters.AddWithValue("$name", name);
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
"@ | Set-Content samples-dotnet/src/UnsafeService.cs -NoNewline

@"
using UnsafeLib;
using Xunit;

namespace UnsafeLib.Tests;

public class UnsafeServiceTests
{
    [Fact]
    public void Unsafe_query_can_return_unintended_rows()
    {
        var risky = "alice' OR '1'='1";
        var rows = UnsafeService.FindUsersByName_Unsafe(risky);
        Assert.True(rows.Count > 1);
    }

    [Fact]
    public void Safe_query_returns_only_exact_match()
    {
        var rows = UnsafeService.FindUsersByName_Safe("alice");
        Assert.Equal(new[] { "alice" }, rows);
    }
}
"@ | Set-Content samples-dotnet/tests/UnsafeServiceTests.cs -NoNewline

Write-Host "✅ Phase A scaffolding created."
Write-Host "Next:"
Write-Host "  1) npm --prefix agent install"
Write-Host "  2) npm --prefix agent run dev"
Write-Host "  3) dotnet test samples-dotnet/tests"