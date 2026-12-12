namespace DSF.Core.Application.Security.Abstractions;

public interface IImplantadorRepository
{
    Task<long> CriarAsync(
        string login,
        string nomeExibicao,
        string senhaHash,
        CancellationToken cancellationToken = default);
}
