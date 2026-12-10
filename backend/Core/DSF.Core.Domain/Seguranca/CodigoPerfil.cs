namespace DSF.Core.Domain.Seguranca;

public static class CodigoPerfil
{
    public static bool EhValido(string? codigo, bool nativo, bool protegido)
    {
        if (codigo is null || codigo.Length is < 1 or > 50)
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
            ? protegido && codigo.StartsWith("DSF_", StringComparison.Ordinal)
            : !codigo.StartsWith("DSF_", StringComparison.OrdinalIgnoreCase);
    }
}
