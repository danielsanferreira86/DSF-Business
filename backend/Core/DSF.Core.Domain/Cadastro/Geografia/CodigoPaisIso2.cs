namespace DSF.Core.Domain.Cadastro.Geografia;

public static class CodigoPaisIso2
{
    public static bool EhValido(string? codigo)
    {
        return codigo is { Length: 2 }
            && codigo[0] is >= 'A' and <= 'Z'
            && codigo[1] is >= 'A' and <= 'Z';
    }
}
