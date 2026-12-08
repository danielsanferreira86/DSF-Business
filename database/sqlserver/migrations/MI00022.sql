
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;

-- MI00022 - Dominios numericos e temporais de parametros.

ALTER TABLE core.parametro_definicao DROP CONSTRAINT ck_parametro_definicao_padrao;

EXEC(N'ALTER FUNCTION core.parametro_valido(@tipo smallint, @v nvarchar(max)) RETURNS bit AS
BEGIN
    IF @v IS NULL RETURN 0;
    IF @tipo = 4 RETURN 1;
    IF @tipo = 8 RETURN ISJSON(@v);
    IF DATALENGTH(@v) > 300 OR DATALENGTH(@v) <> DATALENGTH(LTRIM(RTRIM(@v))) RETURN 0;
    IF @tipo = 1 AND @v COLLATE Latin1_General_100_BIN2 IN (N''true'', N''false'') RETURN 1;
    IF @tipo = 2 AND CONVERT(varbinary(300), @v) = CONVERT(varbinary(300), CONVERT(nvarchar(100), TRY_CONVERT(bigint, @v))) RETURN 1;
    IF @tipo = 3
    BEGIN
        DECLARE @scale int = CASE WHEN CHARINDEX(N''.'', @v) = 0 THEN 0 ELSE LEN(@v) - CHARINDEX(N''.'', @v) END;
        DECLARE @decimal decimal(18,6) = TRY_CONVERT(decimal(18,6), @v);
        DECLARE @canon nvarchar(100) = CONVERT(nvarchar(100), @decimal);
        IF @scale BETWEEN 0 AND 6 AND CONVERT(varbinary(300), @v) = CONVERT(varbinary(300), LEFT(@canon, LEN(@canon) - 6 + @scale - CASE WHEN @scale = 0 THEN 1 ELSE 0 END)) RETURN 1;
    END;
    IF @tipo = 5 AND CONVERT(varbinary(300), @v) = CONVERT(varbinary(300), CONVERT(nvarchar(10), TRY_CONVERT(date, @v, 23), 23)) RETURN 1;
    IF @tipo = 6 AND CONVERT(varbinary(16), LEFT(@v, 8)) = CONVERT(varbinary(16), CONVERT(nvarchar(8), TRY_CONVERT(time(0), LEFT(@v, 8), 108), 108))
        AND (LEN(@v) = 8 OR (LEN(@v) BETWEEN 10 AND 15 AND SUBSTRING(@v, 9, 1) = N''.'' AND CONVERT(varbinary(12), TRANSLATE(SUBSTRING(@v, 10, 6) COLLATE Latin1_General_100_BIN2, N''0123456789'', N''0000000000'')) = CONVERT(varbinary(12), REPLICATE(N''0'', LEN(@v) - 9)))) RETURN 1;
    IF @tipo = 7 AND DATALENGTH(@v) BETWEEN 2 AND 100 RETURN 1;
    RETURN 0;
END;');

EXEC(N'ALTER PROCEDURE core.validar_parametros AS
BEGIN
    SET NOCOUNT ON;
    UPDATE core.controle_catalogo_modulo SET versao = versao + 1 WHERE id = 1;
    IF @@ROWCOUNT <> 1 THROW 51190, ''controle_catalogo_ausente'', 1;

    IF EXISTS (
        SELECT 1 FROM core.parametro_opcao o WITH (HOLDLOCK)
        JOIN core.parametro_definicao d WITH (HOLDLOCK) ON d.id = o.parametro_definicao_id
        WHERE d.tipo_dado <> 7
    ) THROW 51210, ''parametro_incompativel'', 1;

    IF EXISTS (
        SELECT 1 FROM core.preferencia_usuario u WITH (HOLDLOCK)
        WHERE NOT EXISTS (SELECT 1 FROM core.parametro_escopo s WITH (HOLDLOCK) WHERE s.parametro_definicao_id = u.parametro_definicao_id AND s.tipo_escopo = 5)
    ) THROW 51210, ''parametro_incompativel'', 1;

    IF EXISTS (
        SELECT 1 FROM core.parametro_definicao d WITH (HOLDLOCK)
        WHERE CASE WHEN d.tipo_dado IN (2,3) THEN TRY_CONVERT(decimal(38,6), d.valor_minimo) END > CASE WHEN d.tipo_dado IN (2,3) THEN TRY_CONVERT(decimal(38,6), d.valor_maximo) END
    ) THROW 51210, ''parametro_incompativel'', 1;

    IF EXISTS (
        SELECT 1 FROM (
            SELECT id AS definicao, valor_padrao AS valor FROM core.parametro_definicao def WITH (HOLDLOCK) WHERE valor_padrao IS NOT NULL
            UNION ALL SELECT parametro_definicao_id, valor FROM core.parametro_valor pv WITH (HOLDLOCK)
            UNION ALL SELECT parametro_definicao_id, valor FROM core.preferencia_usuario pu WITH (HOLDLOCK)
        ) v JOIN core.parametro_definicao d WITH (HOLDLOCK) ON d.id = v.definicao
        WHERE d.sensivel = 1 OR core.parametro_valido(d.tipo_dado, v.valor) = 0
            OR (d.obrigatorio = 1 AND DATALENGTH(v.valor) = 0)
            OR (d.tipo_dado = 7 AND NOT EXISTS (SELECT 1 FROM core.parametro_opcao o WITH (HOLDLOCK) WHERE o.parametro_definicao_id = d.id AND o.ativo = 1 AND CONVERT(varbinary(max), o.codigo) = CONVERT(varbinary(max), v.valor)))
            OR CASE WHEN d.tipo_dado IN (2,3) AND core.parametro_valido(d.tipo_dado, v.valor) = 1 THEN TRY_CONVERT(decimal(38,6), v.valor) END < CASE WHEN d.tipo_dado IN (2,3) THEN TRY_CONVERT(decimal(38,6), d.valor_minimo) END
            OR CASE WHEN d.tipo_dado IN (2,3) AND core.parametro_valido(d.tipo_dado, v.valor) = 1 THEN TRY_CONVERT(decimal(38,6), v.valor) END > CASE WHEN d.tipo_dado IN (2,3) THEN TRY_CONVERT(decimal(38,6), d.valor_maximo) END
    ) THROW 51210, ''parametro_incompativel'', 1;
END;');

ALTER TABLE core.parametro_definicao
ADD CONSTRAINT ck_parametro_definicao_padrao CHECK (
    (valor_padrao IS NULL OR core.parametro_valido(tipo_dado, valor_padrao) = 1)
    AND (sensivel = 0 OR (valor_padrao IS NULL AND valor_minimo IS NULL AND valor_maximo IS NULL))
    AND (valor_minimo IS NULL OR (tipo_dado IN (2, 3) AND core.parametro_valido(tipo_dado, valor_minimo) = 1))
    AND (valor_maximo IS NULL OR (tipo_dado IN (2, 3) AND core.parametro_valido(tipo_dado, valor_maximo) = 1))
);
IF EXISTS (SELECT 1 FROM core.parametro_definicao WHERE (valor_minimo IS NOT NULL AND core.parametro_valido(tipo_dado, valor_minimo) = 0) OR (valor_maximo IS NOT NULL AND core.parametro_valido(tipo_dado, valor_maximo) = 0)) THROW 51210, 'parametro_incompativel', 1;
EXEC core.validar_parametros;
