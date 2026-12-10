BEGIN;
SET LOCAL TIME ZONE 'UTC';

DO $$
DECLARE
    item record;
    actual text;
    detail text;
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
        (1, 'MI', 1, 'MI98765', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'ok'),
        (2, 'SE', 2, 'SE98765', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'ok'),
        (3, 'MT', 3, 'MT98765', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'ok'),
        (4, 'VD', 4, 'VD98765', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'ok'),
        (5, 'wrong_prefix', 3, 'VD98765', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'codigo'),
        (6, 'lower', 3, 'mt98765', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'codigo'),
        (7, 'zero', 3, 'MT00000', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'codigo'),
        (8, 'short', 3, 'MT1234', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'codigo'),
        (9, 'long', 3, 'MT123456', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'length'),
        (10, 'space', 3, 'MT1234 ', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'codigo'),
        (11, 'unicode', 3, 'MT1234'||chr(65297), 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'codigo'),
        (12, 'control', 3, 'MT1234'||chr(9), 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'codigo'),
        (13, 'nul_code', 3, NULL, 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'nulbyte'),
        (14, 'hex0', 3, 'MT98765', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'||chr(70), 'checksum'),
        (15, 'hex1', 3, 'MT98765', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'||chr(120), 'checksum'),
        (16, 'hex2', 3, 'MT98765', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'||chr(233), 'checksum'),
        (17, 'hex3', 3, 'MT98765', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'||chr(65313), 'checksum'),
        (18, 'hex4', 3, 'MT98765', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'||chr(32), 'checksum'),
        (19, 'hex5', 3, 'MT98765', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'||chr(9), 'checksum'),
        (20, 'hex6', 3, 'MT98765', NULL, 'nulbyte'),
        (21, 'short_hash', 3, 'MT98765', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'checksum'),
        (22, 'long_hash', 3, 'MT98765', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'length'),
        (23, 'hex_digits', 3, 'MT98765', '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef', 'ok')
    ) v(id, caso, categoria, codigo, hash, esperado) ORDER BY id LOOP
        actual := 'ok';
        BEGIN
            INSERT INTO core.historico_script (uuid, codigo_script, categoria, provedor, descricao, checksum, versao_aplicacao, iniciado_em_utc, resultado, correlacao_uuid)
            VALUES (gen_random_uuid(), CASE WHEN item.caso='nul_code' THEN convert_from(decode('00','hex'),'UTF8') ELSE item.codigo END,
                item.categoria, 'postgresql', 'Fixture', CASE WHEN item.caso='hex6' THEN convert_from(decode('00','hex'),'UTF8') ELSE item.hash END,
                'TEST', CURRENT_TIMESTAMP, 1, gen_random_uuid());
        EXCEPTION
            WHEN check_violation THEN
                GET STACKED DIAGNOSTICS detail = CONSTRAINT_NAME;
                IF detail='ck_historico_script_codigo' THEN actual := 'codigo';
                ELSIF detail='ck_historico_script_checksum' THEN actual := 'checksum';
                ELSE RAISE; END IF;
            WHEN character_not_in_repertoire THEN actual := 'nulbyte';
            WHEN string_data_right_truncation THEN actual := 'length';
        END;
        IF actual <> item.esperado THEN RAISE EXCEPTION 'History case %: %', item.caso, actual; END IF;
        RAISE NOTICE 'HISTORICO|%|%',item.caso,actual;
    END LOOP;
END $$;
ROLLBACK;
SELECT 'DSF_RESULT|TS118|historico_verificado';
SELECT 'DSF_ROLLBACK|TS118';
