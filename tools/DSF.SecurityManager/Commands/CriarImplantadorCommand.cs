using DSF.Core.Application.Security.Abstractions;
using DSF.SecurityManager.Security;

namespace DSF.SecurityManager.Commands;

internal sealed class CriarImplantadorCommand
{
    private readonly IImplantadorRepository _repository;
    private readonly IPasswordHasher _passwordHasher;

    public CriarImplantadorCommand(
        IImplantadorRepository repository,
        IPasswordHasher passwordHasher)
    {
        _repository = repository;
        _passwordHasher = passwordHasher;
    }

    public async Task<int> ExecuteAsync(
        CancellationToken cancellationToken = default)
    {
        Console.WriteLine();
        Console.WriteLine("CRIACAO DO IMPLANTADOR");
        Console.WriteLine();

        Console.Write("Login: ");
        var login = Console.ReadLine()?.Trim() ?? string.Empty;

        Console.Write("Nome de exibicao: ");
        var nome = Console.ReadLine()?.Trim() ?? string.Empty;

        if (string.IsNullOrWhiteSpace(login) ||
            login.Length > 100 ||
            login.Any(c =>
                !(c is >= 'a' and <= 'z' ||
                  c is >= '0' and <= '9' ||
                  c is '.' or '_' or '-')))
        {
            Console.Error.WriteLine("Login invalido.");
            return 1;
        }

        if (string.IsNullOrWhiteSpace(nome) ||
            nome.Length > 150)
        {
            Console.Error.WriteLine("Nome invalido.");
            return 1;
        }

        var senha = PasswordReader.Read(
            "Senha temporaria: ");

        if (senha.Length < 15 || senha.Length > 128)
        {
            Console.Error.WriteLine(
                "A senha deve possuir entre 15 e 128 caracteres.");

            return 1;
        }

        var confirmacao = PasswordReader.Read(
            "Confirme a senha: ");

        if (!string.Equals(
                senha,
                confirmacao,
                StringComparison.Ordinal))
        {
            Console.Error.WriteLine(
                "As senhas informadas nao correspondem.");

            return 1;
        }

        Console.WriteLine();
        Console.WriteLine($"Login: {login}");
        Console.WriteLine($"Nome: {nome}");
        Console.WriteLine("Perfil: DSF_IMPLANTADOR");
        Console.WriteLine("Situacao: Aguardando ativacao");
        Console.WriteLine("Troca de senha: Obrigatoria");

        Console.WriteLine();
        Console.Write("Confirmar criacao? [S/N]: ");

        if (!string.Equals(
                Console.ReadLine()?.Trim(),
                "S",
                StringComparison.OrdinalIgnoreCase))
        {
            Console.WriteLine("Operacao cancelada.");
            return 2;
        }

        cancellationToken.ThrowIfCancellationRequested();

        var hash = _passwordHasher.HashPassword(senha);

        var usuarioId = await _repository.CriarAsync(
            login,
            nome,
            hash,
            cancellationToken);

        Console.WriteLine();
        Console.WriteLine("[OK] Implantador criado.");
        Console.WriteLine($"Identificador: {usuarioId}");
        Console.WriteLine("[OK] Perfil nativo vinculado.");
        Console.WriteLine("[OK] Transacao confirmada.");
        Console.WriteLine("MFA: Pendente de configuracao.");

        return 0;
    }
}
