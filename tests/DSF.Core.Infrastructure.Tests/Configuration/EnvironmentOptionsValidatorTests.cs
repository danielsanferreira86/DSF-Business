using DSF.Core.Infrastructure.Configuration.Options;
using DSF.Core.Infrastructure.Configuration.Validators;
using Xunit;

namespace DSF.Core.Infrastructure.Tests.Configuration;

public sealed class EnvironmentOptionsValidatorTests
{
    private readonly EnvironmentOptionsValidator _validator =
        new();

    [Theory]
    [InlineData("Development")]
    [InlineData("Test")]
    [InlineData("Staging")]
    [InlineData("Production")]
    public void RecognizedEnvironment_ShouldSucceed(
        string environment)
    {
        var options = new EnvironmentOptions
        {
            Name = environment,
            Enabled = true
        };

        Assert.True(
            _validator.Validate(null, options).Succeeded);
    }

    [Theory]
    [InlineData("")]
    [InlineData(" ")]
    [InlineData("Unknown")]
    [InlineData("DEV")]
    [InlineData("development")]
    public void InvalidEnvironment_ShouldFail(
        string environment)
    {
        var options = new EnvironmentOptions
        {
            Name = environment,
            Enabled = true
        };

        Assert.True(
            _validator.Validate(null, options).Failed);
    }

    [Theory]
    [InlineData("Development")]
    [InlineData("Test")]
    [InlineData("Staging")]
    [InlineData("Production")]
    public void DisabledEnvironment_ShouldFail(
        string environment)
    {
        var options = new EnvironmentOptions
        {
            Name = environment,
            Enabled = false
        };

        Assert.True(
            _validator.Validate(null, options).Failed);
    }
}
