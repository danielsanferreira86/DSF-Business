-- MI00021 - Validacao canonica dos parametros e preservacao de valores explicitos.

CREATE FUNCTION core.parametro_valido(tipo smallint, v text) RETURNS boolean
LANGUAGE plpgsql IMMUTABLE AS $$
BEGIN
    IF v IS NULL THEN RETURN FALSE; END IF;
    CASE tipo
        WHEN 1 THEN RETURN v COLLATE "C" IN ('true','false');
        WHEN 2 THEN RETURN v COLLATE "C" = v::integer::text;
        WHEN 3 THEN RETURN v COLLATE "C" = v::numeric(18,4)::text AND v !~ '[^0-9.\-]';
        WHEN 4 THEN RETURN TRUE;
        WHEN 5 THEN RETURN v ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' AND to_char(v::date, 'YYYY-MM-DD') = v;
        WHEN 6 THEN RETURN v ~ '^([01][0-9]|2[0-3]):[0-5][0-9]:[0-5][0-9]$';
        WHEN 7 THEN RETURN length(v) BETWEEN 1 AND 50 AND v = btrim(v);
        WHEN 8 THEN RETURN json_typeof(v::json) IN ('array','object');
        ELSE RETURN FALSE;
    END CASE;
EXCEPTION WHEN data_exception THEN RETURN FALSE;
END $$;

ALTER TABLE core.parametro_opcao
ADD CONSTRAINT ck_parametro_opcao_codigo CHECK (codigo COLLATE "C" ~ '^[A-Z0-9_]+$');

ALTER TABLE core.parametro_definicao
ADD CONSTRAINT ck_parametro_definicao_padrao CHECK (
    (valor_padrao IS NULL OR core.parametro_valido(tipo_dado, valor_padrao) = TRUE)
    AND (sensivel = FALSE OR (valor_padrao IS NULL AND valor_minimo IS NULL AND valor_maximo IS NULL))
    AND (valor_minimo IS NULL OR (tipo_dado IN (2, 3) AND core.parametro_valido(tipo_dado, valor_minimo) = TRUE))
    AND (valor_maximo IS NULL OR (tipo_dado IN (2, 3) AND core.parametro_valido(tipo_dado, valor_maximo) = TRUE))
);

CREATE FUNCTION core.validar_parametros() RETURNS void LANGUAGE plpgsql AS $$
BEGIN
    UPDATE core.controle_catalogo_modulo SET versao = versao + 1 WHERE id = 1;
    IF NOT FOUND THEN RAISE EXCEPTION 'controle_catalogo_ausente'; END IF;

    IF EXISTS (
        SELECT 1 FROM core.parametro_opcao o
        JOIN core.parametro_definicao d ON d.id = o.parametro_definicao_id
        WHERE d.tipo_dado <> 7
    ) THEN RAISE EXCEPTION USING ERRCODE = 'P0210', MESSAGE = 'parametro_incompativel'; END IF;

    IF EXISTS (
        SELECT 1 FROM core.preferencia_usuario u
        WHERE NOT EXISTS (SELECT 1 FROM core.parametro_escopo s WHERE s.parametro_definicao_id = u.parametro_definicao_id AND s.tipo_escopo = 5)
    ) THEN RAISE EXCEPTION USING ERRCODE = 'P0210', MESSAGE = 'parametro_incompativel'; END IF;

    IF EXISTS (
        SELECT 1 FROM core.parametro_definicao d
        WHERE CASE WHEN d.tipo_dado IN (2,3) THEN CAST(d.valor_minimo AS numeric(18,4)) END > CASE WHEN d.tipo_dado IN (2,3) THEN CAST(d.valor_maximo AS numeric(18,4)) END
    ) THEN RAISE EXCEPTION USING ERRCODE = 'P0210', MESSAGE = 'parametro_incompativel'; END IF;

    IF EXISTS (
        SELECT 1 FROM (
            SELECT id AS definicao, valor_padrao AS valor FROM core.parametro_definicao def WHERE valor_padrao IS NOT NULL
            UNION ALL SELECT parametro_definicao_id, valor FROM core.parametro_valor pv
            UNION ALL SELECT parametro_definicao_id, valor FROM core.preferencia_usuario pu
        ) v JOIN core.parametro_definicao d ON d.id = v.definicao
        WHERE d.sensivel = TRUE OR core.parametro_valido(d.tipo_dado, v.valor) = FALSE
            OR (d.obrigatorio = TRUE AND octet_length(v.valor) = 0)
            OR (d.tipo_dado = 7 AND NOT EXISTS (SELECT 1 FROM core.parametro_opcao o WHERE o.parametro_definicao_id = d.id AND o.ativo = TRUE AND o.codigo COLLATE "C" = v.valor))
            OR CASE WHEN d.tipo_dado IN (2,3) AND core.parametro_valido(d.tipo_dado, v.valor) = TRUE THEN CAST(v.valor AS numeric(18,4)) END < CASE WHEN d.tipo_dado IN (2,3) THEN CAST(d.valor_minimo AS numeric(18,4)) END
            OR CASE WHEN d.tipo_dado IN (2,3) AND core.parametro_valido(d.tipo_dado, v.valor) = TRUE THEN CAST(v.valor AS numeric(18,4)) END > CASE WHEN d.tipo_dado IN (2,3) THEN CAST(d.valor_maximo AS numeric(18,4)) END
    ) THEN RAISE EXCEPTION USING ERRCODE = 'P0210', MESSAGE = 'parametro_incompativel'; END IF;
END $$;

CREATE FUNCTION core.verificar_parametros() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    PERFORM core.validar_parametros();
    RETURN NULL;
END $$;

CREATE TRIGGER tr_validar_parametro_definicao
AFTER INSERT OR UPDATE OR DELETE ON core.parametro_definicao
FOR EACH STATEMENT EXECUTE FUNCTION core.verificar_parametros();

CREATE TRIGGER tr_validar_parametro_opcao
AFTER INSERT OR UPDATE OR DELETE ON core.parametro_opcao
FOR EACH STATEMENT EXECUTE FUNCTION core.verificar_parametros();

CREATE TRIGGER tr_validar_parametro_valor
AFTER INSERT OR UPDATE OR DELETE ON core.parametro_valor
FOR EACH STATEMENT EXECUTE FUNCTION core.verificar_parametros();

CREATE TRIGGER tr_validar_preferencia_usuario
AFTER INSERT OR UPDATE OR DELETE ON core.preferencia_usuario
FOR EACH STATEMENT EXECUTE FUNCTION core.verificar_parametros();

CREATE TRIGGER tr_validar_parametro_escopo
AFTER INSERT OR UPDATE OR DELETE ON core.parametro_escopo
FOR EACH STATEMENT EXECUTE FUNCTION core.verificar_parametros();

SELECT core.validar_parametros();

CREATE UNIQUE INDEX ux_perfil_nativo_global_codigo
ON seguranca.perfil (codigo)
WHERE organizacao_id IS NULL AND nativo = TRUE;

CREATE TABLE core.perfil_capacidade (
    perfil_implantacao SMALLINT NOT NULL,
    capacidade_id BIGINT NOT NULL,
    CONSTRAINT pk_perfil_capacidade PRIMARY KEY (perfil_implantacao, capacidade_id),
    CONSTRAINT ck_perfil_capacidade_perfil CHECK (perfil_implantacao IN (1, 2, 3)),
    CONSTRAINT fk_perfil_capacidade_capacidade FOREIGN KEY (capacidade_id) REFERENCES core.capacidade (id)
);
CREATE FUNCTION core.validar_perfil_capacidade() RETURNS void LANGUAGE plpgsql AS $$
BEGIN
    UPDATE core.controle_catalogo_modulo SET versao = versao + 1 WHERE id = 1;
    IF NOT FOUND THEN RAISE EXCEPTION 'controle_catalogo_ausente'; END IF;
    IF EXISTS (
        SELECT 1 FROM core.implantacao_capacidade ic
        WHERE ic.habilitada = TRUE
            AND NOT EXISTS (
                SELECT 1 FROM core.configuracao_implantacao cfg
                JOIN core.perfil_capacidade pc ON pc.perfil_implantacao = cfg.perfil_implantacao
                WHERE cfg.implantacao_id = ic.implantacao_id AND pc.capacidade_id = ic.capacidade_id
            )
    ) THEN RAISE EXCEPTION USING ERRCODE = 'P0211', MESSAGE = 'perfil_capacidade_incompativel'; END IF;
END $$;
CREATE FUNCTION core.verificar_perfil_capacidade() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    PERFORM core.validar_perfil_capacidade();
    RETURN NULL;
END $$;

CREATE TRIGGER tr_perfil_perfil_capacidade AFTER INSERT OR UPDATE OR DELETE ON core.perfil_capacidade
FOR EACH STATEMENT EXECUTE FUNCTION core.verificar_perfil_capacidade();

CREATE TRIGGER tr_perfil_implantacao_capacidade AFTER INSERT OR UPDATE OR DELETE ON core.implantacao_capacidade
FOR EACH STATEMENT EXECUTE FUNCTION core.verificar_perfil_capacidade();

CREATE TRIGGER tr_perfil_configuracao_implantacao AFTER INSERT OR UPDATE OR DELETE ON core.configuracao_implantacao
FOR EACH STATEMENT EXECUTE FUNCTION core.verificar_perfil_capacidade();

SELECT core.validar_perfil_capacidade();
CREATE FUNCTION core.proteger_core() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF OLD.codigo = 'DSF_CORE' AND (TG_OP = 'DELETE' OR NEW.codigo IS DISTINCT FROM 'DSF_CORE'
        OR NOT NEW.nativo OR NOT NEW.obrigatorio OR NOT NEW.ativo) THEN
        RAISE EXCEPTION USING ERRCODE = 'P0212', MESSAGE = 'core_protegido';
    END IF;
    RETURN NULL;
END $$;
CREATE TRIGGER tr_proteger_core AFTER UPDATE OR DELETE ON core.modulo
FOR EACH ROW EXECUTE FUNCTION core.proteger_core();
