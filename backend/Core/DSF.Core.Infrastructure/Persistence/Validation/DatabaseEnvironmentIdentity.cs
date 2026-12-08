namespace DSF.Core.Infrastructure.Persistence.Validation;

internal sealed class DatabaseEnvironmentIdentity
{
    public short Id { get; set; }

    public Guid Uuid { get; set; }

    public string? Banco { get; set; }

    public string? IdentidadeAutenticada { get; set; }

    public string? IdentidadeEfetiva { get; set; }
}
