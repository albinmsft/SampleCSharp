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