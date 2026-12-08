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

CREATE FUNCTION core.validar_catalogo_modulo() RETURNS void
LANGUAGE plpgsql AS $$
BEGIN
    UPDATE core.controle_catalogo_modulo
    SET versao = versao + 1
    WHERE id = 1;
    IF NOT FOUND THEN RAISE EXCEPTION 'controle_catalogo_ausente'; END IF;
    IF EXISTS (
        WITH RECURSIVE caminho(origem, destino) AS (
            SELECT modulo_id, modulo_requerido_id FROM core.modulo_dependencia
            UNION
            SELECT c.origem, d.modulo_requerido_id FROM caminho c
            JOIN core.modulo_dependencia d ON d.modulo_id = c.destino
        )
        SELECT 1 FROM caminho WHERE origem = destino
    ) THEN RAISE EXCEPTION USING ERRCODE = 'P0191', MESSAGE = 'ciclo_modulo_dependencia'; END IF;

    IF EXISTS (
        SELECT 1
        FROM core.implantacao_modulo im
        JOIN core.modulo m ON m.id = im.modulo_id
        WHERE im.autorizado = TRUE AND m.ativo = FALSE
    ) THEN
        RAISE EXCEPTION USING ERRCODE = 'P0192', MESSAGE = 'modulo_inativo_autorizado';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM core.implantacao_capacidade ic
        JOIN core.capacidade c ON c.id = ic.capacidade_id
        WHERE ic.habilitada = TRUE AND c.ativo = FALSE
    ) THEN
        RAISE EXCEPTION USING ERRCODE = 'P0193', MESSAGE = 'capacidade_inativa';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM core.implantacao_modulo im
        JOIN core.modulo_capacidade mc ON mc.modulo_id = im.modulo_id
        WHERE im.autorizado = TRUE
            AND NOT EXISTS (
                SELECT 1 FROM core.implantacao_capacidade ic
                WHERE ic.implantacao_id = im.implantacao_id AND ic.capacidade_id = mc.capacidade_id AND ic.habilitada = TRUE
            )
    ) THEN
        RAISE EXCEPTION USING ERRCODE = 'P0194', MESSAGE = 'capacidade_requerida';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM core.implantacao_modulo im
        JOIN core.modulo_dependencia d ON d.modulo_id = im.modulo_id
        WHERE im.autorizado = TRUE
            AND NOT EXISTS (
                SELECT 1 FROM core.implantacao_modulo r
                WHERE r.implantacao_id = im.implantacao_id AND r.modulo_id = d.modulo_requerido_id AND r.autorizado = TRUE
            )
    ) THEN
        RAISE EXCEPTION USING ERRCODE = 'P0195', MESSAGE = 'dependencia_autorizada';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM organizacional.empresa_modulo em
        JOIN organizacional.empresa e ON e.id = em.empresa_id
        JOIN organizacional.organizacao o ON o.id = e.organizacao_id
        WHERE em.habilitado = TRUE
            AND NOT EXISTS (
                SELECT 1 FROM core.implantacao_modulo im
                WHERE im.implantacao_id = o.implantacao_id AND im.modulo_id = em.modulo_id AND im.autorizado = TRUE
            )
    ) THEN
        RAISE EXCEPTION USING ERRCODE = 'P0196', MESSAGE = 'empresa_modulo_contratado';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM organizacional.empresa_modulo em
        JOIN core.modulo_dependencia d ON d.modulo_id = em.modulo_id
        WHERE em.habilitado = TRUE
            AND NOT EXISTS (
                SELECT 1 FROM organizacional.empresa_modulo r
                WHERE r.empresa_id = em.empresa_id AND r.modulo_id = d.modulo_requerido_id AND r.habilitado = TRUE
            )
    ) THEN
        RAISE EXCEPTION USING ERRCODE = 'P0197', MESSAGE = 'dependencia_empresarial';
    END IF;
END $$;

CREATE FUNCTION core.verificar_catalogo_modulo() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    PERFORM core.validar_catalogo_modulo();
    RETURN NULL;
END $$;

CREATE TRIGGER tr_catalogo_modulo
AFTER INSERT OR UPDATE OR DELETE ON core.modulo
FOR EACH STATEMENT EXECUTE FUNCTION core.verificar_catalogo_modulo();

CREATE TRIGGER tr_catalogo_modulo_dependencia
AFTER INSERT OR UPDATE OR DELETE ON core.modulo_dependencia
FOR EACH STATEMENT EXECUTE FUNCTION core.verificar_catalogo_modulo();

CREATE TRIGGER tr_catalogo_modulo_capacidade
AFTER INSERT OR UPDATE OR DELETE ON core.modulo_capacidade
FOR EACH STATEMENT EXECUTE FUNCTION core.verificar_catalogo_modulo();

CREATE TRIGGER tr_catalogo_implantacao_modulo
AFTER INSERT OR UPDATE OR DELETE ON core.implantacao_modulo
FOR EACH STATEMENT EXECUTE FUNCTION core.verificar_catalogo_modulo();

CREATE TRIGGER tr_catalogo_capacidade
AFTER INSERT OR UPDATE OR DELETE ON core.capacidade
FOR EACH STATEMENT EXECUTE FUNCTION core.verificar_catalogo_modulo();

CREATE TRIGGER tr_catalogo_implantacao_capacidade
AFTER INSERT OR UPDATE OR DELETE ON core.implantacao_capacidade
FOR EACH STATEMENT EXECUTE FUNCTION core.verificar_catalogo_modulo();

CREATE TRIGGER tr_catalogo_empresa_modulo
AFTER INSERT OR UPDATE OR DELETE ON organizacional.empresa_modulo
FOR EACH STATEMENT EXECUTE FUNCTION core.verificar_catalogo_modulo();

CREATE TRIGGER tr_catalogo_empresa
AFTER UPDATE ON organizacional.empresa
FOR EACH STATEMENT EXECUTE FUNCTION core.verificar_catalogo_modulo();

CREATE TRIGGER tr_catalogo_organizacao
AFTER UPDATE ON organizacional.organizacao
FOR EACH STATEMENT EXECUTE FUNCTION core.verificar_catalogo_modulo();

SELECT core.validar_catalogo_modulo();
