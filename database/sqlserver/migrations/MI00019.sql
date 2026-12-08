-- MI00019 - Dependencias, capacidades e ativacao empresarial.
-- A transacao pertence ao migrador.

CREATE TABLE core.controle_catalogo_modulo (
    id SMALLINT NOT NULL,
    versao BIGINT NOT NULL,
    CONSTRAINT pk_controle_catalogo_modulo PRIMARY KEY (id),
    CONSTRAINT ck_controle_catalogo_modulo_id CHECK (id = 1)
);

INSERT INTO core.controle_catalogo_modulo (id, versao)
VALUES (1, 1);

CREATE TABLE core.modulo_capacidade (
    modulo_id BIGINT NOT NULL,
    capacidade_id BIGINT NOT NULL,
    CONSTRAINT pk_modulo_capacidade PRIMARY KEY (modulo_id, capacidade_id),
    CONSTRAINT fk_modulo_capacidade_modulo FOREIGN KEY (modulo_id) REFERENCES core.modulo (id),
    CONSTRAINT fk_modulo_capacidade_capacidade FOREIGN KEY (capacidade_id) REFERENCES core.capacidade (id)
);

EXEC(N'CREATE PROCEDURE core.validar_catalogo_modulo
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE core.controle_catalogo_modulo
    SET versao = versao + 1
    WHERE id = 1;
    IF @@ROWCOUNT <> 1 THROW 51190, ''controle_catalogo_ausente'', 1;

    DECLARE @restantes TABLE (id BIGINT PRIMARY KEY);
    INSERT INTO @restantes (id)
    SELECT DISTINCT modulo_id FROM core.modulo_dependencia WITH (HOLDLOCK);
    WHILE EXISTS (SELECT 1 FROM @restantes)
    BEGIN
        DELETE r FROM @restantes r
        WHERE NOT EXISTS (
            SELECT 1 FROM core.modulo_dependencia d WITH (HOLDLOCK)
            JOIN @restantes pai ON pai.id = d.modulo_requerido_id
            WHERE d.modulo_id = r.id
        );
        IF @@ROWCOUNT = 0 THROW 51191, ''ciclo_modulo_dependencia'', 1;
    END;

    IF EXISTS (
        SELECT 1
        FROM core.implantacao_modulo im WITH (HOLDLOCK)
        JOIN core.modulo m WITH (HOLDLOCK) ON m.id = im.modulo_id
        WHERE im.autorizado = 1 AND m.ativo = 0
    ) THROW 51192, ''modulo_inativo_autorizado'', 1;

    IF EXISTS (
        SELECT 1
        FROM core.implantacao_capacidade ic WITH (HOLDLOCK)
        JOIN core.capacidade c WITH (HOLDLOCK) ON c.id = ic.capacidade_id
        WHERE ic.habilitada = 1 AND c.ativo = 0
    ) THROW 51193, ''capacidade_inativa'', 1;

    IF EXISTS (
        SELECT 1
        FROM core.implantacao_modulo im WITH (HOLDLOCK)
        JOIN core.modulo_capacidade mc WITH (HOLDLOCK) ON mc.modulo_id = im.modulo_id
        WHERE im.autorizado = 1
            AND NOT EXISTS (
                SELECT 1 FROM core.implantacao_capacidade ic WITH (HOLDLOCK)
                WHERE ic.implantacao_id = im.implantacao_id AND ic.capacidade_id = mc.capacidade_id AND ic.habilitada = 1
            )
    ) THROW 51194, ''capacidade_requerida'', 1;

    IF EXISTS (
        SELECT 1
        FROM core.implantacao_modulo im WITH (HOLDLOCK)
        JOIN core.modulo_dependencia d WITH (HOLDLOCK) ON d.modulo_id = im.modulo_id
        WHERE im.autorizado = 1
            AND NOT EXISTS (
                SELECT 1 FROM core.implantacao_modulo r WITH (HOLDLOCK)
                WHERE r.implantacao_id = im.implantacao_id AND r.modulo_id = d.modulo_requerido_id AND r.autorizado = 1
            )
    ) THROW 51195, ''dependencia_autorizada'', 1;

    IF EXISTS (
        SELECT 1
        FROM organizacional.empresa_modulo em WITH (HOLDLOCK)
        JOIN organizacional.empresa e WITH (HOLDLOCK) ON e.id = em.empresa_id
        JOIN organizacional.organizacao o WITH (HOLDLOCK) ON o.id = e.organizacao_id
        WHERE em.habilitado = 1
            AND NOT EXISTS (
                SELECT 1 FROM core.implantacao_modulo im WITH (HOLDLOCK)
                WHERE im.implantacao_id = o.implantacao_id AND im.modulo_id = em.modulo_id AND im.autorizado = 1
            )
    ) THROW 51196, ''empresa_modulo_contratado'', 1;

    IF EXISTS (
        SELECT 1
        FROM organizacional.empresa_modulo em WITH (HOLDLOCK)
        JOIN core.modulo_dependencia d WITH (HOLDLOCK) ON d.modulo_id = em.modulo_id
        WHERE em.habilitado = 1
            AND NOT EXISTS (
                SELECT 1 FROM organizacional.empresa_modulo r WITH (HOLDLOCK)
                WHERE r.empresa_id = em.empresa_id AND r.modulo_id = d.modulo_requerido_id AND r.habilitado = 1
            )
    ) THROW 51197, ''dependencia_empresarial'', 1;
END;');

EXEC(N'CREATE TRIGGER core.tr_catalogo_modulo ON core.modulo
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    EXEC core.validar_catalogo_modulo;
END;');

EXEC(N'CREATE TRIGGER core.tr_catalogo_modulo_dependencia ON core.modulo_dependencia
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    EXEC core.validar_catalogo_modulo;
END;');

EXEC(N'CREATE TRIGGER core.tr_catalogo_modulo_capacidade ON core.modulo_capacidade
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    EXEC core.validar_catalogo_modulo;
END;');

EXEC(N'CREATE TRIGGER core.tr_catalogo_implantacao_modulo ON core.implantacao_modulo
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    EXEC core.validar_catalogo_modulo;
END;');

EXEC(N'CREATE TRIGGER core.tr_catalogo_capacidade ON core.capacidade
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    EXEC core.validar_catalogo_modulo;
END;');

EXEC(N'CREATE TRIGGER core.tr_catalogo_implantacao_capacidade ON core.implantacao_capacidade
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    EXEC core.validar_catalogo_modulo;
END;');

EXEC(N'CREATE TRIGGER organizacional.tr_catalogo_empresa_modulo ON organizacional.empresa_modulo
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    EXEC core.validar_catalogo_modulo;
END;');

EXEC(N'CREATE TRIGGER organizacional.tr_catalogo_empresa ON organizacional.empresa
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    EXEC core.validar_catalogo_modulo;
END;');

EXEC(N'CREATE TRIGGER organizacional.tr_catalogo_organizacao ON organizacional.organizacao
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    EXEC core.validar_catalogo_modulo;
END;');

EXEC core.validar_catalogo_modulo;
