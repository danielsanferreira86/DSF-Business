BEGIN;
SET LOCAL TIME ZONE 'UTC';

DO $$
DECLARE
    item record;
    actual text;
    detail text;
    native_code text := 'DSF_' || replace(gen_random_uuid()::text, '-', '') || 'A';
    fixture_id uuid;
    expected_name text := 'A' || chr(231) || chr(227) || 'o';
BEGIN
    IF current_database() <> 'dsf_business_test'
        OR current_user <> 'dsf_test_migrator'
        OR session_user <> current_user
        OR inet_server_port() IS DISTINCT FROM 5432
        OR inet_server_addr() IS NULL
        OR inet_server_addr() NOT IN ('127.0.0.1'::inet, '::1'::inet)
        OR EXISTS (
            SELECT 1
            FROM pg_roles
            WHERE rolname = current_user
                AND (
                    rolsuper
                    OR rolcreatedb
                    OR rolcreaterole
                    OR rolbypassrls
                    OR rolreplication
                )
        ) THEN
        RAISE EXCEPTION 'Wrong target';
    END IF;
    IF (
        SELECT count(*)
        FROM core.historico_script
        WHERE categoria = 1 AND resultado = 2
    ) <> 25 OR EXISTS (
        SELECT 1
        FROM core.implantacao
    ) THEN
        RAISE EXCEPTION 'Unexpected TEST baseline';
    END IF;

    FOR item IN SELECT * FROM (VALUES
        (1, 'ascii', 'Az_09', false, false, 'ok'),
        (2, 'min', '_', false, false, 'ok'),
        (3, 'limite', 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA', false, false, 'ok'),
        (4, 'excesso', 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA', false, false, 'length'),
        (5, 'ausente', NULL, false, false, 'null'),
        (6, 'vazio', '', false, false, 'check'),
        (7, 'inicial', ' A', false, false, 'check'),
        (8, 'intermediario', 'A B', false, false, 'check'),
        (9, 'final', 'A ', false, false, 'check'),
        (10, 'hifen', 'A-B', false, false, 'check'),
        (11, 'acento', 'A' || chr(231), false, false, 'check'),
        (12, 'unicode', 'D' || chr(383) || 'F_A', false, false, 'check'),
        (13, 'largura', chr(65313), false, false, 'check'),
        (14, 'controle', 'A' || chr(9) || 'B', false, false, 'check'),
        (15, 'nul', NULL, false, false, 'nulbyte'),
        (16, 'reservado0', 'DSF_', false, true, 'check'),
        (17, 'reservado1', 'DSf_', false, true, 'check'),
        (18, 'reservado2', 'DsF_', false, true, 'check'),
        (19, 'reservado3', 'Dsf_', false, true, 'check'),
        (20, 'reservado4', 'dSF_', false, true, 'check'),
        (21, 'reservado5', 'dSf_', false, true, 'check'),
        (22, 'reservado6', 'dsF_', false, true, 'check'),
        (23, 'reservado7', 'dsf_', false, true, 'check'),
        (24, 'nativo_minusculo', 'dsf_A', true, true, 'check'),
        (25, 'nativo_sem_prefixo', 'PERFIL', true, true, 'check'),
        (26, 'nativo', native_code, true, true, 'ok'),
        (27, 'duplicado', native_code, true, true, 'duplicate'),
        (28, 'sufixo_caixa', left(native_code, length(native_code)-1) || 'a', true, true, 'ok')
    ) AS v(id, caso, codigo, nativo, protegido, esperado) ORDER BY id LOOP
        actual := 'ok';
        fixture_id := gen_random_uuid();
        BEGIN
            INSERT INTO cadastro.tipo_documento (uuid, codigo, nome, nativo, protegido, criado_em_utc, permite_pessoa_fisica, permite_pessoa_juridica, exige_pais_emissor, exige_estado_emissor, exige_orgao_emissor, exige_data_emissao, exige_data_validade, estrategia_validacao, estrategia_unicidade)
            VALUES (fixture_id, CASE WHEN item.caso = 'nul' THEN convert_from(decode('410042','hex'),'UTF8')
                ELSE item.codigo END, expected_name, item.nativo, item.protegido, CURRENT_TIMESTAMP, true, true, false, false, false, false, false, 'TEST', 1);
            IF NOT EXISTS (SELECT 1 FROM cadastro.tipo_documento WHERE uuid = fixture_id AND nome COLLATE "C" = expected_name
                AND codigo COLLATE "C" = item.codigo) THEN RAISE EXCEPTION 'Readback mismatch'; END IF;
        EXCEPTION
            WHEN check_violation OR unique_violation THEN
                GET STACKED DIAGNOSTICS detail = CONSTRAINT_NAME;
                IF SQLSTATE = '23514' AND detail = 'ck_tipo_documento_prefixo' THEN actual := 'check';
                ELSIF SQLSTATE = '23505' AND detail = 'ux_tipo_documento_codigo_global' THEN actual := 'duplicate';
                ELSE RAISE; END IF;
            WHEN not_null_violation THEN
                GET STACKED DIAGNOSTICS detail = COLUMN_NAME;
                IF detail <> 'codigo' THEN RAISE; END IF;
                actual := 'null';
            WHEN string_data_right_truncation THEN actual := 'length';
            WHEN character_not_in_repertoire THEN actual := 'nulbyte';
        END;
        IF actual <> item.esperado THEN RAISE EXCEPTION 'Unexpected outcome in %: %', item.caso, actual; END IF;
        RAISE NOTICE 'CATALOGO|%|%', item.caso, actual;
    END LOOP;
END $$;
ROLLBACK;
SELECT 'DSF_RESULT|TS115|catalogo_verificado';
SELECT 'DSF_ROLLBACK|TS115';
