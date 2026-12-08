
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;

-- MI00021 - Validacao canonica dos parametros e preservacao de valores explicitos.

EXEC(N'CREATE FUNCTION core.parametro_valido(@tipo smallint, @v nvarchar(max)) RETURNS bit AS
BEGIN
    IF @v IS NULL RETURN 0;
    IF @tipo = 4 RETURN 1;
    IF @tipo = 8 RETURN ISJSON(@v);
    IF DATALENGTH(@v) > 300 OR DATALENGTH(@v) <> DATALENGTH(LTRIM(RTRIM(@v))) RETURN 0;
    IF @tipo = 1 AND @v COLLATE Latin1_General_100_BIN2 IN (N''true'', N''false'') RETURN 1;
    IF @tipo = 2 AND CONVERT(varbinary(300), @v) = CONVERT(varbinary(300), CONVERT(nvarchar(100), TRY_CONVERT(int, @v))) RETURN 1;
    IF @tipo = 3 AND CONVERT(varbinary(300), @v) = CONVERT(varbinary(300), CONVERT(nvarchar(100), TRY_CONVERT(decimal(18,4), @v))) RETURN 1;
    IF @tipo = 5 AND CONVERT(varbinary(300), @v) = CONVERT(varbinary(300), CONVERT(nvarchar(10), TRY_CONVERT(date, @v, 23), 23)) RETURN 1;
    IF @tipo = 6 AND CONVERT(varbinary(300), @v) = CONVERT(varbinary(300), CONVERT(nvarchar(8), TRY_CONVERT(time(0), @v, 108), 108)) RETURN 1;
    IF @tipo = 7 AND DATALENGTH(@v) BETWEEN 2 AND 100 RETURN 1;
    RETURN 0;
END;');

ALTER TABLE core.parametro_opcao
ADD CONSTRAINT ck_parametro_opcao_codigo CHECK (DATALENGTH(codigo) BETWEEN 2 AND 100 AND CONVERT(varbinary(100), TRANSLATE(codigo COLLATE Latin1_General_100_BIN2, N'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_', REPLICATE(N'A',37))) = CONVERT(varbinary(100), REPLICATE(N'A',DATALENGTH(codigo)/2)));

ALTER TABLE core.parametro_definicao
ADD CONSTRAINT ck_parametro_definicao_padrao CHECK (
    (valor_padrao IS NULL OR core.parametro_valido(tipo_dado, valor_padrao) = 1)
    AND (sensivel = 0 OR (valor_padrao IS NULL AND valor_minimo IS NULL AND valor_maximo IS NULL))
    AND (valor_minimo IS NULL OR (tipo_dado IN (2, 3) AND core.parametro_valido(tipo_dado, valor_minimo) = 1))
    AND (valor_maximo IS NULL OR (tipo_dado IN (2, 3) AND core.parametro_valido(tipo_dado, valor_maximo) = 1))
);

EXEC(N'CREATE PROCEDURE core.validar_parametros AS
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
        WHERE CASE WHEN d.tipo_dado IN (2,3) THEN TRY_CONVERT(decimal(18,4), d.valor_minimo) END > CASE WHEN d.tipo_dado IN (2,3) THEN TRY_CONVERT(decimal(18,4), d.valor_maximo) END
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
            OR CASE WHEN d.tipo_dado IN (2,3) AND core.parametro_valido(d.tipo_dado, v.valor) = 1 THEN TRY_CONVERT(decimal(18,4), v.valor) END < CASE WHEN d.tipo_dado IN (2,3) THEN TRY_CONVERT(decimal(18,4), d.valor_minimo) END
            OR CASE WHEN d.tipo_dado IN (2,3) AND core.parametro_valido(d.tipo_dado, v.valor) = 1 THEN TRY_CONVERT(decimal(18,4), v.valor) END > CASE WHEN d.tipo_dado IN (2,3) THEN TRY_CONVERT(decimal(18,4), d.valor_maximo) END
    ) THROW 51210, ''parametro_incompativel'', 1;
END;');

EXEC(N'CREATE TRIGGER core.tr_validar_parametro_definicao ON core.parametro_definicao
AFTER INSERT, UPDATE, DELETE AS
BEGIN
    SET NOCOUNT ON;
    EXEC core.validar_parametros;
END;');

EXEC(N'CREATE TRIGGER core.tr_validar_parametro_opcao ON core.parametro_opcao
AFTER INSERT, UPDATE, DELETE AS
BEGIN
    SET NOCOUNT ON;
    EXEC core.validar_parametros;
END;');

EXEC(N'CREATE TRIGGER core.tr_validar_parametro_valor ON core.parametro_valor
AFTER INSERT, UPDATE, DELETE AS
BEGIN
    SET NOCOUNT ON;
    EXEC core.validar_parametros;
END;');

EXEC(N'CREATE TRIGGER core.tr_validar_preferencia_usuario ON core.preferencia_usuario
AFTER INSERT, UPDATE, DELETE AS
BEGIN
    SET NOCOUNT ON;
    EXEC core.validar_parametros;
END;');

EXEC(N'CREATE TRIGGER core.tr_validar_parametro_escopo ON core.parametro_escopo
AFTER INSERT, UPDATE, DELETE AS
BEGIN
    SET NOCOUNT ON;
    EXEC core.validar_parametros;
END;');

EXEC core.validar_parametros;

CREATE UNIQUE INDEX ux_perfil_nativo_global_codigo
ON seguranca.perfil (codigo)
WHERE organizacao_id IS NULL AND nativo = 1;

CREATE TABLE core.perfil_capacidade (
    perfil_implantacao SMALLINT NOT NULL,
    capacidade_id BIGINT NOT NULL,
    CONSTRAINT pk_perfil_capacidade PRIMARY KEY (perfil_implantacao, capacidade_id),
    CONSTRAINT ck_perfil_capacidade_perfil CHECK (perfil_implantacao IN (1, 2, 3)),
    CONSTRAINT fk_perfil_capacidade_capacidade FOREIGN KEY (capacidade_id) REFERENCES core.capacidade (id)
);
EXEC(N'CREATE PROCEDURE core.validar_perfil_capacidade AS
BEGIN
    SET NOCOUNT ON;
    UPDATE core.controle_catalogo_modulo SET versao = versao + 1 WHERE id = 1;
    IF @@ROWCOUNT <> 1 THROW 51190, ''controle_catalogo_ausente'', 1;
    IF EXISTS (
        SELECT 1 FROM core.implantacao_capacidade ic WITH (HOLDLOCK)
        WHERE ic.habilitada = 1
            AND NOT EXISTS (
                SELECT 1 FROM core.configuracao_implantacao cfg WITH (HOLDLOCK)
                JOIN core.perfil_capacidade pc WITH (HOLDLOCK) ON pc.perfil_implantacao = cfg.perfil_implantacao
                WHERE cfg.implantacao_id = ic.implantacao_id AND pc.capacidade_id = ic.capacidade_id
            )
    ) THROW 51211, ''perfil_capacidade_incompativel'', 1;
END;');

EXEC(N'CREATE TRIGGER core.tr_perfil_perfil_capacidade ON core.perfil_capacidade
AFTER INSERT, UPDATE, DELETE AS
BEGIN
    SET NOCOUNT ON;
    EXEC core.validar_perfil_capacidade;
END;');

EXEC(N'CREATE TRIGGER core.tr_perfil_implantacao_capacidade ON core.implantacao_capacidade
AFTER INSERT, UPDATE, DELETE AS
BEGIN
    SET NOCOUNT ON;
    EXEC core.validar_perfil_capacidade;
END;');

EXEC(N'CREATE TRIGGER core.tr_perfil_configuracao_implantacao ON core.configuracao_implantacao
AFTER INSERT, UPDATE, DELETE AS
BEGIN
    SET NOCOUNT ON;
    EXEC core.validar_perfil_capacidade;
END;');

EXEC core.validar_perfil_capacidade;
EXEC(N'CREATE TRIGGER core.tr_proteger_core ON core.modulo AFTER UPDATE, DELETE AS
BEGIN
    IF EXISTS (
        SELECT 1 FROM deleted d
        WHERE d.codigo = ''DSF_CORE'' AND NOT EXISTS (
            SELECT 1 FROM inserted i WHERE i.id = d.id AND i.codigo COLLATE Latin1_General_100_BIN2 = ''DSF_CORE''
                AND DATALENGTH(i.codigo) = 16 AND i.nativo = 1 AND i.obrigatorio = 1 AND i.ativo = 1
        )
    ) THROW 51212, ''core_protegido'', 1;
END;');
