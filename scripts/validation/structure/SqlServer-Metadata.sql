SET NOCOUNT ON;
IF DB_NAME() <> 'dsf_business_test'
    OR ORIGINAL_LOGIN() <> 'dsf_test_migrator'
    OR SUSER_SNAME() <> 'dsf_test_migrator'
    OR USER_NAME() <> 'dsf_test_migrator'
    OR ISNULL(CONVERT(nvarchar(128), SERVERPROPERTY('InstanceName')), '') <> 'SQLEXPRESS'
    OR IS_SRVROLEMEMBER('sysadmin') <> 0
    OR IS_MEMBER('db_owner') <> 0
    THROW 51000, 'Wrong audit target', 1;
SELECT (
    SELECT
        s.name+'.'+t.name AS [table],
        c.name AS [column],
        CASE y.name
            WHEN 'nvarchar' THEN
                CASE
                    WHEN c.max_length = -1 THEN 'TEXT'
                    ELSE CONCAT('VARCHAR(',
                c.max_length/2, ')')
                END
            WHEN 'varbinary' THEN
                CASE
                    WHEN c.max_length = -1 THEN 'VARBINARY(MAX)'
                    ELSE CONCAT('VARBINARY(',
                c.max_length, ')')
                END
            WHEN 'uniqueidentifier' THEN 'UUID'
            WHEN 'datetimeoffset' THEN
                CASE
                    WHEN c.scale = 6 THEN 'Instante UTC'
                    ELSE CONCAT('DATETIMEOFFSET(',
                c.scale, ')')
                END
            WHEN 'bit' THEN 'BOOLEAN'
            WHEN 'int' THEN 'INTEGER'
            WHEN 'decimal' THEN CONCAT('DECIMAL(',
            c.precision, ',', c.scale, ')')
            ELSE UPPER(y.name)
        END AS type,
        c.is_nullable AS nullable,
        c.is_identity AS [identity],
        c.is_computed AS computed,
        d.definition AS default_expression
    FROM sys.tables t
    JOIN sys.schemas s
        ON s.schema_id = t.schema_id
    JOIN sys.columns c
        ON c.object_id = t.object_id
    JOIN sys.types y
        ON y.user_type_id = c.user_type_id
    LEFT JOIN sys.default_constraints d
        ON d.object_id = c.default_object_id
    WHERE s.name IN ('core', 'cadastro', 'organizacional', 'seguranca', 'auditoria')
    ORDER BY s.name,
        t.name,
        c.column_id FOR JSON PATH,
        INCLUDE_NULL_VALUES
) AS columns_json,
    (
        SELECT
            s.name+'.'+t.name AS [table],
            o.name,
            o.type_desc,
            OBJECT_DEFINITION(o.object_id) AS definition,
            ck.is_disabled,
            ck.is_not_trusted
        FROM sys.objects o
        JOIN sys.tables t
            ON t.object_id = o.parent_object_id
        JOIN sys.schemas s
            ON s.schema_id = t.schema_id
        LEFT JOIN sys.check_constraints ck
            ON ck.object_id = o.object_id
        WHERE s.name IN ('core', 'cadastro', 'organizacional', 'seguranca', 'auditoria')
            AND o.type IN ('PK', 'UQ', 'F', 'C', 'D') FOR JSON PATH, INCLUDE_NULL_VALUES
    ) AS constraints_json,
    (
        SELECT
            s.name+'.'+t.name AS [table],
            i.name,
            i.is_unique,
            i.is_disabled,
            i.filter_definition,
            c.name AS [column],
            ic.key_ordinal,
            ic.is_included_column,
            ic.is_descending_key,
            i.type_desc,
            i.is_primary_key,
            i.is_unique_constraint
        FROM sys.indexes i
        JOIN sys.tables t
            ON t.object_id = i.object_id
        JOIN sys.schemas s
            ON s.schema_id = t.schema_id
        JOIN sys.index_columns ic
            ON ic.object_id = i.object_id
                AND ic.index_id = i.index_id
        JOIN sys.columns c
            ON c.object_id = ic.object_id
                AND c.column_id = ic.column_id
        WHERE s.name IN ('core', 'cadastro', 'organizacional', 'seguranca', 'auditoria') FOR JSON PATH, INCLUDE_NULL_VALUES
    ) AS indexes_json,
    (
        SELECT
            s.name+'.'+t.name AS [table],
            f.name,
            cs.name AS source_column,
            rs.name+'.'+rt.name AS target_table,
            cr.name AS target_column,
            fc.constraint_column_id AS ordinal,
            f.delete_referential_action_desc AS delete_action,
            f.update_referential_action_desc AS update_action,
            f.is_disabled,
            f.is_not_trusted
        FROM sys.foreign_keys f
        JOIN sys.foreign_key_columns fc
            ON fc.constraint_object_id = f.object_id
        JOIN sys.tables t
            ON t.object_id = f.parent_object_id
        JOIN sys.schemas s
            ON s.schema_id = t.schema_id
        JOIN sys.tables rt
            ON rt.object_id = f.referenced_object_id
        JOIN sys.schemas rs
            ON rs.schema_id = rt.schema_id
        JOIN sys.columns cs
            ON cs.object_id = t.object_id
                AND cs.column_id = fc.parent_column_id
        JOIN sys.columns cr
            ON cr.object_id = rt.object_id
                AND cr.column_id = fc.referenced_column_id
        WHERE s.name IN ('core', 'cadastro', 'organizacional', 'seguranca', 'auditoria') FOR JSON PATH, INCLUDE_NULL_VALUES
    ) AS foreign_keys_json,
    (
        SELECT
            codigo_script,
            categoria,
            checksum,
            resultado,
            provedor
        FROM core.historico_script
        ORDER BY id FOR JSON PATH
    ) AS history_json FOR JSON PATH,
    WITHOUT_ARRAY_WRAPPER;
