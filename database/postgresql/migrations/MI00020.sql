-- MI00020 - Identidade provisionada e contexto transacional de auditoria.
CREATE TABLE core.identidade_ambiente (
    id SMALLINT NOT NULL,
    uuid UUID NOT NULL,
    CONSTRAINT pk_identidade_ambiente PRIMARY KEY (id),
    CONSTRAINT ck_identidade_ambiente_singleton CHECK (id = 1)
);

INSERT INTO core.identidade_ambiente (id, uuid)
VALUES (1, @environmentId);

CREATE TABLE auditoria.contexto_transacao (
    correlacao_uuid UUID NOT NULL,
    transacao_id BIGINT NOT NULL DEFAULT txid_current(),
    conexao_id INTEGER NOT NULL DEFAULT pg_backend_pid(),
    identidade_tecnica VARCHAR(128) NOT NULL DEFAULT session_user,
    criado_em_utc TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_contexto_transacao PRIMARY KEY (correlacao_uuid)
);

CREATE FUNCTION auditoria.rejeitar_mutacao() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION USING ERRCODE = 'P0200', MESSAGE = 'registro_protegido';
END $$;

CREATE TRIGGER tr_imutavel_identidade_ambiente
BEFORE UPDATE OR DELETE ON core.identidade_ambiente
FOR EACH ROW EXECUTE FUNCTION auditoria.rejeitar_mutacao();

CREATE TRIGGER tr_imutavel_contexto_transacao
BEFORE UPDATE OR DELETE ON auditoria.contexto_transacao
FOR EACH ROW EXECUTE FUNCTION auditoria.rejeitar_mutacao();

CREATE TRIGGER tr_imutavel_evento
BEFORE UPDATE OR DELETE ON auditoria.evento
FOR EACH ROW EXECUTE FUNCTION auditoria.rejeitar_mutacao();

CREATE TRIGGER tr_imutavel_evento_detalhe
BEFORE UPDATE OR DELETE ON auditoria.evento_detalhe
FOR EACH ROW EXECUTE FUNCTION auditoria.rejeitar_mutacao();

CREATE FUNCTION auditoria.validar_contexto_evento() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM auditoria.contexto_transacao c
        WHERE c.correlacao_uuid = NEW.correlacao_uuid
            AND c.transacao_id = txid_current() AND c.conexao_id = pg_backend_pid()
            AND c.identidade_tecnica = session_user
    ) THEN RAISE EXCEPTION USING ERRCODE = 'P0201', MESSAGE = 'contexto_auditoria_invalido'; END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER tr_contexto_evento
BEFORE INSERT ON auditoria.evento
FOR EACH ROW EXECUTE FUNCTION auditoria.validar_contexto_evento();

CREATE FUNCTION auditoria.validar_contexto_evento_detalhe() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM auditoria.contexto_transacao c
        JOIN auditoria.evento ev ON ev.correlacao_uuid = c.correlacao_uuid
        WHERE ev.id = NEW.evento_id
            AND c.transacao_id = txid_current() AND c.conexao_id = pg_backend_pid()
            AND c.identidade_tecnica = session_user
    ) THEN RAISE EXCEPTION USING ERRCODE = 'P0201', MESSAGE = 'contexto_auditoria_invalido'; END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER tr_contexto_evento_detalhe
BEFORE INSERT ON auditoria.evento_detalhe
FOR EACH ROW EXECUTE FUNCTION auditoria.validar_contexto_evento_detalhe();

CREATE FUNCTION auditoria.validar_origem_contexto() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.transacao_id <> txid_current() OR NEW.conexao_id <> pg_backend_pid()
        OR NEW.identidade_tecnica <> session_user THEN
        RAISE EXCEPTION USING ERRCODE = 'P0202', MESSAGE = 'origem_auditoria_invalida';
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER tr_origem_contexto
BEFORE INSERT ON auditoria.contexto_transacao
FOR EACH ROW EXECUTE FUNCTION auditoria.validar_origem_contexto();
