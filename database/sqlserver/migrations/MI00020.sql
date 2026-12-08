-- MI00020 - Identidade provisionada e contexto transacional de auditoria.
CREATE TABLE core.identidade_ambiente (
    id SMALLINT NOT NULL,
    uuid UNIQUEIDENTIFIER NOT NULL,
    CONSTRAINT pk_identidade_ambiente PRIMARY KEY (id),
    CONSTRAINT ck_identidade_ambiente_singleton CHECK (id = 1)
);

INSERT INTO core.identidade_ambiente (id, uuid)
VALUES (1, @environmentId);

CREATE TABLE auditoria.contexto_transacao (
    correlacao_uuid UNIQUEIDENTIFIER NOT NULL,
    transacao_id BIGINT NOT NULL DEFAULT CURRENT_TRANSACTION_ID(),
    conexao_id INT NOT NULL DEFAULT (@@SPID),
    identidade_tecnica NVARCHAR(128) NOT NULL DEFAULT ORIGINAL_LOGIN(),
    criado_em_utc DATETIMEOFFSET(6) NOT NULL DEFAULT SYSUTCDATETIME(),
    CONSTRAINT pk_contexto_transacao PRIMARY KEY (correlacao_uuid)
);

EXEC(N'CREATE TRIGGER core.tr_imutavel_identidade_ambiente ON core.identidade_ambiente
AFTER UPDATE, DELETE AS
BEGIN
    IF EXISTS (SELECT 1 FROM deleted)
        THROW 51200, ''registro_protegido'', 1;
END;');

EXEC(N'CREATE TRIGGER auditoria.tr_imutavel_contexto_transacao ON auditoria.contexto_transacao
AFTER UPDATE, DELETE AS
BEGIN
    IF EXISTS (SELECT 1 FROM deleted)
        THROW 51200, ''registro_protegido'', 1;
END;');

EXEC(N'CREATE TRIGGER auditoria.tr_imutavel_evento ON auditoria.evento
AFTER UPDATE, DELETE AS
BEGIN
    IF EXISTS (SELECT 1 FROM deleted)
        THROW 51200, ''registro_protegido'', 1;
END;');

EXEC(N'CREATE TRIGGER auditoria.tr_imutavel_evento_detalhe ON auditoria.evento_detalhe
AFTER UPDATE, DELETE AS
BEGIN
    IF EXISTS (SELECT 1 FROM deleted)
        THROW 51200, ''registro_protegido'', 1;
END;');

EXEC(N'CREATE TRIGGER auditoria.tr_contexto_evento ON auditoria.evento
AFTER INSERT AS
BEGIN
    IF EXISTS (
        SELECT 1 FROM inserted i
        LEFT JOIN auditoria.contexto_transacao c ON c.correlacao_uuid = i.correlacao_uuid
        WHERE c.correlacao_uuid IS NULL OR c.transacao_id <> CURRENT_TRANSACTION_ID()
            OR c.conexao_id <> @@SPID OR c.identidade_tecnica <> ORIGINAL_LOGIN()
    ) THROW 51201, ''contexto_auditoria_invalido'', 1;
END;');

EXEC(N'CREATE TRIGGER auditoria.tr_contexto_evento_detalhe ON auditoria.evento_detalhe
AFTER INSERT AS
BEGIN
    IF EXISTS (
        SELECT 1 FROM inserted i
        JOIN auditoria.evento ev ON ev.id = i.evento_id
        LEFT JOIN auditoria.contexto_transacao c ON c.correlacao_uuid = ev.correlacao_uuid
        WHERE c.correlacao_uuid IS NULL OR c.transacao_id <> CURRENT_TRANSACTION_ID()
            OR c.conexao_id <> @@SPID OR c.identidade_tecnica <> ORIGINAL_LOGIN()
    ) THROW 51201, ''contexto_auditoria_invalido'', 1;
END;');

EXEC(N'CREATE TRIGGER auditoria.tr_origem_contexto ON auditoria.contexto_transacao
AFTER INSERT AS
BEGIN
    IF EXISTS (
        SELECT 1 FROM inserted
        WHERE transacao_id <> CURRENT_TRANSACTION_ID() OR conexao_id <> @@SPID
            OR identidade_tecnica COLLATE Latin1_General_100_BIN2 <> ORIGINAL_LOGIN()
            OR DATALENGTH(identidade_tecnica) <> DATALENGTH(ORIGINAL_LOGIN())
    ) THROW 51202, ''origem_auditoria_invalida'', 1;
END;');
