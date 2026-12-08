using DSF.Core.Domain.Entities;
using Xunit;

namespace DSF.Core.Domain.Tests.Entities;

public sealed class EntityTests
{
    private sealed class TestEntity : Entity
    {
        public TestEntity(long id)
        {
            Id = id;
        }
    }

    [Fact]
    public void Entity_ShouldBeAbstract()
    {
        Assert.True(typeof(Entity).IsAbstract);
    }

    [Theory]
    [InlineData(0L)]
    [InlineData(1L)]
    [InlineData(150L)]
    [InlineData(long.MaxValue)]
    public void Entity_ShouldPreserveIdentifier(long id)
    {
        var entity = new TestEntity(id);

        Assert.Equal(id, entity.Id);
    }

    [Fact]
    public void Identifier_ShouldBeLong()
    {
        var property = typeof(Entity)
            .GetProperty(nameof(Entity.Id));

        Assert.NotNull(property);
        Assert.Equal(typeof(long), property.PropertyType);
    }

    [Fact]
    public void IdentifierSetter_ShouldBeProtected()
    {
        var property = typeof(Entity)
            .GetProperty(nameof(Entity.Id));

        Assert.NotNull(property);
        Assert.NotNull(property.SetMethod);
        Assert.True(property.SetMethod.IsFamily);
        Assert.False(property.SetMethod.IsPublic);
    }
}
