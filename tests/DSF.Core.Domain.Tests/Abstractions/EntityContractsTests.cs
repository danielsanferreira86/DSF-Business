using DSF.Core.Domain.Abstractions;
using DSF.Core.Domain.Entities;
using Xunit;

namespace DSF.Core.Domain.Tests.Abstractions;

public sealed class EntityContractsTests
{
    private sealed class TestEntity : Entity,
        IUuidEntity,
        IVersionedEntity,
        IActivatableEntity,
        IAuditableEntity
    {
        public Guid? Uuid { get; init; }

        public long Versao { get; init; }

        public bool Ativo { get; init; }

        public DateTimeOffset CriadoEmUtc { get; init; }

        public long? CriadoPorId { get; init; }

        public DateTimeOffset? AlteradoEmUtc { get; init; }

        public long? AlteradoPorId { get; init; }
    }

    [Fact]
    public void Uuid_ShouldAcceptNull()
    {
        IUuidEntity entity = new TestEntity();

        Assert.Null(entity.Uuid);
    }

    [Fact]
    public void Uuid_ShouldPreserveValue()
    {
        var uuid = Guid.CreateVersion7();

        IUuidEntity entity = new TestEntity
        {
            Uuid = uuid
        };

        Assert.Equal(uuid, entity.Uuid);
    }

    [Fact]
    public void Version_ShouldPreserveLongValue()
    {
        IVersionedEntity entity = new TestEntity
        {
            Versao = long.MaxValue
        };

        Assert.Equal(long.MaxValue, entity.Versao);
    }

    [Theory]
    [InlineData(true)]
    [InlineData(false)]
    public void ActiveStatus_ShouldPreserveValue(bool ativo)
    {
        IActivatableEntity entity = new TestEntity
        {
            Ativo = ativo
        };

        Assert.Equal(ativo, entity.Ativo);
    }

    [Fact]
    public void Audit_ShouldAcceptTechnicalActor()
    {
        var createdAt = new DateTimeOffset(
            2026, 12, 7, 12, 0, 0, TimeSpan.Zero);

        IAuditableEntity entity = new TestEntity
        {
            CriadoEmUtc = createdAt
        };

        Assert.Equal(createdAt, entity.CriadoEmUtc);
        Assert.Null(entity.CriadoPorId);
        Assert.Null(entity.AlteradoEmUtc);
        Assert.Null(entity.AlteradoPorId);
    }

    [Fact]
    public void Audit_ShouldPreserveMetadata()
    {
        var createdAt = new DateTimeOffset(
            2026, 12, 7, 12, 0, 0, TimeSpan.Zero);

        var updatedAt = createdAt.AddHours(1);

        IAuditableEntity entity = new TestEntity
        {
            CriadoEmUtc = createdAt,
            CriadoPorId = 10,
            AlteradoEmUtc = updatedAt,
            AlteradoPorId = 20
        };

        Assert.Equal(createdAt, entity.CriadoEmUtc);
        Assert.Equal(10L, entity.CriadoPorId);
        Assert.Equal(updatedAt, entity.AlteradoEmUtc);
        Assert.Equal(20L, entity.AlteradoPorId);
    }

    [Theory]
    [InlineData(typeof(IUuidEntity))]
    [InlineData(typeof(IVersionedEntity))]
    [InlineData(typeof(IActivatableEntity))]
    [InlineData(typeof(IAuditableEntity))]
    public void Contracts_ShouldExposeReadOnlyProperties(
        Type contract)
    {
        var properties = contract.GetProperties();

        Assert.NotEmpty(properties);

        Assert.All(properties, property =>
        {
            Assert.True(property.CanRead);
            Assert.False(property.CanWrite);
        });
    }
}
