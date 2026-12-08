-- MI00022 - Contratos numericos e temporais.

CREATE OR REPLACE FUNCTION core.parametro_valido(tipo smallint, v text) RETURNS boolean
LANGUAGE plpgsql IMMUTABLE AS $$
BEGIN
    IF v IS NULL THEN RETURN FALSE; END IF;
    CASE tipo
        WHEN 1 THEN RETURN v COLLATE "C" IN ('true','false');
        WHEN 2 THEN RETURN v COLLATE "C" = v::bigint::text;
        WHEN 3 THEN RETURN v COLLATE "C" ~ '^-?(0|[1-9][0-9]{0,11})([.][0-9]{1,6})?$' AND (left(v, 1) <> '-' OR v::numeric(18,6) <> 0);
        WHEN 4 THEN RETURN TRUE;
        WHEN 5 THEN RETURN v ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' AND to_char(v::date, 'YYYY-MM-DD') = v;
        WHEN 6 THEN RETURN v ~ '^([01][0-9]|2[0-3]):[0-5][0-9]:[0-5][0-9]([.][0-9]{1,6})?$';
        WHEN 7 THEN RETURN length(v) BETWEEN 1 AND 50 AND v = btrim(v);
        WHEN 8 THEN RETURN json_typeof(v::json) IN ('array','object');
        ELSE RETURN FALSE;
    END CASE;
EXCEPTION WHEN data_exception THEN RETURN FALSE;
END $$;

CREATE OR REPLACE FUNCTION core.validar_parametros() RETURNS void LANGUAGE plpgsql AS $$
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
        WHERE CASE WHEN d.tipo_dado IN (2,3) THEN CAST(d.valor_minimo AS numeric(38,6)) END > CASE WHEN d.tipo_dado IN (2,3) THEN CAST(d.valor_maximo AS numeric(38,6)) END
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
            OR CASE WHEN d.tipo_dado IN (2,3) AND core.parametro_valido(d.tipo_dado, v.valor) = TRUE THEN CAST(v.valor AS numeric(38,6)) END < CASE WHEN d.tipo_dado IN (2,3) THEN CAST(d.valor_minimo AS numeric(38,6)) END
            OR CASE WHEN d.tipo_dado IN (2,3) AND core.parametro_valido(d.tipo_dado, v.valor) = TRUE THEN CAST(v.valor AS numeric(38,6)) END > CASE WHEN d.tipo_dado IN (2,3) THEN CAST(d.valor_maximo AS numeric(38,6)) END
    ) THEN RAISE EXCEPTION USING ERRCODE = 'P0210', MESSAGE = 'parametro_incompativel'; END IF;
END $$;

DO $$ BEGIN
    IF EXISTS (SELECT 1 FROM core.parametro_definicao WHERE (valor_minimo IS NOT NULL AND NOT core.parametro_valido(tipo_dado, valor_minimo)) OR (valor_maximo IS NOT NULL AND NOT core.parametro_valido(tipo_dado, valor_maximo))) THEN RAISE EXCEPTION USING ERRCODE = 'P0210', MESSAGE = 'parametro_incompativel'; END IF;
END $$;
SELECT core.validar_parametros();
