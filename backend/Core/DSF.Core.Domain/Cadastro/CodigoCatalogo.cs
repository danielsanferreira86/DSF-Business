namespace DSF.Core.Domain.Cadastro;

public static class CodigoCatalogo
{
    public static bool EhValidoParaTipo(string? codigo, bool nativo) => EhValido(codigo, nativo, 50);

    public static bool EhValidoParaUnidadeMedida(string? codigo, bool nativo) => EhValido(codigo, nativo, 10);

    private static bool EhValido(string? codigo, bool nativo, int limite)
    {
        if (string.IsNullOrEmpty(codigo) || codigo.Length > limite)
        {
            return false;
        }

        foreach (char caractere in codigo)
        {
            if (!char.IsAsciiLetterOrDigit(caractere) && caractere != '_')
            {
                return false;
            }
        }

        return nativo
            ? codigo.StartsWith("DSF_", StringComparison.Ordinal)
            : !codigo.StartsWith("DSF_", StringComparison.OrdinalIgnoreCase);
    }
}
