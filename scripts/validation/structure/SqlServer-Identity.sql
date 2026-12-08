IF NOT EXISTS (
    SELECT 1 FROM core.identidade_ambiente
    WHERE id = 1 AND uuid = CONVERT(uniqueidentifier, '$(DsfEnvironmentId)')
)
    THROW 51203, 'Persistent TEST environment identity mismatch', 1;
GO
