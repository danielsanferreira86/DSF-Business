namespace DSF.Core.Domain.Enumerations;

public enum OrigemAuditoria : short
{
    Usuario = 1,
    Automatica = 2,
    Atualizacao = 3,
    Migracao = 4,
    Integracao = 5,
    Sincronizacao = 6,
    BancoDireto = 7,
    Implantacao = 8
}
