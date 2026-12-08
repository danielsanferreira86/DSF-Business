namespace DSF.Core.Domain.Abstractions;

public interface IAuditableEntity
{
    DateTimeOffset CriadoEmUtc { get; }

    long? CriadoPorId { get; }

    DateTimeOffset? AlteradoEmUtc { get; }

    long? AlteradoPorId { get; }
}
