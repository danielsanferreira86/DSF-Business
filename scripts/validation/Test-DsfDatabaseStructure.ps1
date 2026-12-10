# DSF - structural inventory v0.3.3 - TEST only
param([switch]$RequireSeeds)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
Import-Module (Join-Path $root 'scripts/common/DsfEnvironmentGuard.psm1') -Force
$dir = Join-Path $PSScriptRoot 'structure'
$expected = Get-Content (Join-Path $dir 'ExpectedStructure.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$reviewed = Get-Content (Join-Path $dir 'ReviewedPredicates.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$manifest = Get-Content (Join-Path $root 'database/manifest.json') -Raw | ConvertFrom-Json
if ($manifest.database_revision -cne $expected.revision -or @($manifest.scripts).Count -ne 25) {
    throw 'Unexpected revision'
}
$seen = @();
foreach ($s in $manifest.scripts) {
    if ($s.code -cne ('MI{0:D5}' -f ($seen.Count + 1))) {
        throw 'Invalid sequence'
    };
    foreach ($dep in $s.dependencies) {
        if ($dep -cnotin $seen) {
            throw 'Invalid dependency'
        }
    };
    $seen += $s.code;
    foreach ($p in 'sqlserver', 'postgresql') {
        $entry = $s.providers.$p;
        if ($entry.path -cne "$p/migrations/$($s.code).sql") {
            throw 'Invalid path'
        };
        if ((Get-FileHash (Join-Path $root ('database/' + $entry.path)) -Algorithm SHA256).Hash -ine $entry.sha256) {
            throw 'Invalid checksum'
        }
    }
}
foreach ($v in 'SQLCMDPASSWORD', 'PGPASSWORD', 'PGHOSTADDR', 'PGSERVICE', 'PGOPTIONS', 'PGPASSFILE', 'PGSSLMODE') {
    if (Test-Path "Env:$v") {
        throw "Inherited environment: $v"
    }
}
$reportDir = Join-Path $root '_local/reports/structure';
New-Item -ItemType Directory -Force $reportDir | Out-Null
$report = [ordered]@{
    revision = $expected.revision;
    status = 'incomplete';
    providers = @();
    differences = @();
    semanticReview = 'pending'
}
try {
    foreach ($p in 'sqlserver', 'postgresql') {
        $provider = if ($p -eq 'sqlserver') {
            'SqlServer'
        } else {
            'PostgreSql'
        }
        $server = if ($p -eq 'sqlserver') {
            '.\SQLEXPRESS'
        } else {
            'localhost'
        }
        $port = if ($p -eq 'sqlserver') {
            0
        } else {
            5432
        }
        Assert-DsfExecutionTarget -Provider $provider -Environment Test -Server $server -Database dsf_business_test -Operation Diagnostic -Port $port
        $binding = Get-DsfTestBinding $p
        $identityFile = Join-Path $PSScriptRoot "structure/$p-Identity.sql"
        $cred = Import-Clixml (Join-Path $env:LOCALAPPDATA "DSF/Business/secrets/$p/test-migrator.xml")
        if ($cred -isnot [PSCredential]) {
            throw 'Invalid credential'
        }
        Assert-DsfCredentialIdentity -Environment Test -Role Migrator -UserName $cred.UserName
        try {
            if ($p -eq 'sqlserver') {
                $env:SQLCMDPASSWORD = $cred.GetNetworkCredential().Password;
                $bound = Join-Path $root ('_local/temp/structure-' + [guid]::NewGuid().ToString('N') + '.sql')
                $inputFile = New-DsfSqlcmdInput $bound $identityFile (Join-Path $dir 'SqlServer-Metadata.sql')
                $output = & sqlcmd -S $server -d dsf_business_test -U $cred.UserName -C -b -y 0 -v "DsfEnvironmentId=$binding" -i $inputFile
            }
            else {
                $env:PGPASSWORD = $cred.GetNetworkCredential().Password;
                $output = & psql -X -w -h localhost -p 5432 -d dsf_business_test -U $cred.UserName -qAt -v ON_ERROR_STOP=1 -v "DsfEnvironmentId=$binding" -f $identityFile -f (Join-Path $dir 'PostgreSql-Metadata.sql')
            }
            if ($LASTEXITCODE -ne 0) {
                throw "Metadata query failed: $p"
            }
        } finally {
            Remove-Item Env:SQLCMDPASSWORD, Env:PGPASSWORD -ErrorAction SilentlyContinue;
            $cred = $null
        }
        $raw = ($output -join '').Trim() | ConvertFrom-Json
        # SQL Server returns nested arrays; PostgreSQL returns JSON strings.
        $decoded = @{}
        foreach ($field in 'columns_json', 'history_json', 'constraints_json', 'indexes_json', 'foreign_keys_json') {
            $property = $raw.PSObject.Properties[$field]
            if ($null -eq $property -or $null -eq $property.Value) {
                throw "Missing metadata: $p / $field"
            }
            $value = $property.Value
            if ($value -is [string]) {
                if (-not $value.TrimStart().StartsWith('[')) {
                    throw "Invalid metadata array: $p / $field"
                }
                $value = ConvertFrom-Json -InputObject $value
            } elseif ($value -isnot [array]) {
                throw "Invalid metadata type: $p / $field"
            }
            if ($null -eq $value) {
                $decoded[$field] = @()
            } else {
                $decoded[$field] = @($value)
            }
        }
        $cols = $decoded['columns_json'];
        $history = $decoded['history_json']
        $report.providers += [pscustomobject]@{
            provider = $p;
            columns = $cols;
            history = $history;
            constraints = $decoded['constraints_json'];
            indexes = $decoded['indexes_json'];
            foreignKeys = $decoded['foreign_keys_json']
        }
        $map = @{};
        foreach ($c in $cols) {
            $map[($c.table + '.' + $c.column)] = $c
        }
        foreach ($t in $expected.tables.PSObject.Properties) {
            foreach ($c in $t.Value.PSObject.Properties) {
                $key = $t.Name + '.' + $c.Name;
                $a = $map[$key];
                $expectedType = if ($null -ne $c.Value.providerTypes) {
                    $c.Value.providerTypes.$p
                } else {
                    $c.Value.type
                };
                if ($null -eq $a -or
                    $a.type -cne $expectedType -or
                    $a.nullable -ne $c.Value.nullable -or
                    $a.identity -ne $c.Value.identity) {
                    $report.differences += [pscustomobject]@{
                        provider = $p;
                        key = $key;
                        expected = $c.Value;
                        actual = $a
                    }
                };
                $map.Remove($key)
            }
        }
        foreach ($key in $map.Keys) {
            if ($p -eq 'sqlserver' -and
                $key -ceq 'core.implantacao.singleton_chave' -and
                $map[$key].computed) {
                continue
            };
            $report.differences += [pscustomobject]@{
                provider = $p;
                key = $key;
                actual = $map[$key];
                reason = 'Unexpected column'
            }
        }
        foreach ($s in $manifest.scripts) {
            $rows = @($history | Where-Object {
                $_.codigo_script -ceq $s.code -and $_.resultado -eq 2 -and $_.provedor -ceq $p -and $_.checksum -ceq $s.providers.$p.sha256
            });
            if ($rows.Count -ne 1) {
                $report.differences += [pscustomobject]@{
                    provider = $p;
                    key = $s.code;
                    reason = 'History mismatch'
                }
            }
        }
        $seedHistory = @($history | Where-Object categoria -eq 2)
        foreach ($seed in $manifest.seeds) {
            $matching = @($seedHistory | Where-Object { $_.codigo_script -ceq $seed.code })
            if ($matching.Count -gt 1 -or ($RequireSeeds -and $matching.Count -ne 1) -or
                ($matching.Count -eq 1 -and ($matching[0].checksum -cne $seed.providers.$p.sha256 -or
                    $matching[0].provedor -cne $p -or $matching[0].resultado -ne 2))) {
                throw "Unexpected seed history: $p / $($seed.code)"
            }
        }
        if (@($seedHistory | Where-Object { $_.codigo_script -cnotin $manifest.seeds.code }).Count) {
            throw 'Unknown seed in history'
        }
        if (@($history | Where-Object categoria -eq 1).Count -ne 25) {
            $report.differences += [pscustomobject]@{provider = $p;reason = 'Unexpected history count'}
        }
        Write-Host "$p : $($cols.Count) columns; $($history.Count) history rows"
    }

    # Compare ordered FK mappings without assuming identical constraint names.
    $semantic = @()
    $maps = @{}
    foreach ($providerData in $report.providers) {
        $m = @{}
        foreach ($g in ($providerData.foreignKeys | Group-Object {
            $_.table + '.' + $_.name
        })) {
            $rows = @($g.Group | Sort-Object ordinal)
            $first = $rows[0]
            $signature = $first.table + '(' + (($rows | ForEach-Object {$_.source_column}) -join ',') + ')->' + $first.target_table + '(' + (($rows | ForEach-Object {$_.target_column}) -join ',') + ')'
            if ($m.ContainsKey($signature)) {
                throw "Duplicate FK mapping: $signature"
            }
            $m[$signature] = [pscustomobject]@{
                name = $first.name;
                delete = $first.delete_action;
                update = $first.update_action;
                disabled = $first.is_disabled;
                untrusted = $first.is_not_trusted;
                deferrable = [bool]$first.condeferrable;
                deferred = [bool]$first.condeferred;
                match = $first.confmatchtype
            }
        }
        $maps[$providerData.provider] = $m
    }
    foreach ($key in (@($maps.sqlserver.Keys) + @($maps.postgresql.Keys) | Sort-Object -Unique)) {
        $a = $maps.sqlserver[$key];
        $b = $maps.postgresql[$key]
        $status = 'equivalent'
        if ($null -eq $a -or $null -eq $b) {
            $status = 'divergent'
        }
        elseif ($a.disabled -or
            $b.disabled -or
            $a.untrusted -or
            $b.untrusted -or
            $b.deferrable -or
            $b.deferred -or
            $b.match -ne 's') {
            $status = 'review-required'
        }
        elseif ($a.delete -ne $b.delete -or $a.update -ne $b.update) {
            $status = 'review-required'
        }
        $semantic += [pscustomobject]@{
            category = 'FK';
            key = $key;
            status = $status;
            sqlserver = $a;
            postgresql = $b
        }
    }
    # Coverage counts refer to column mappings and distinct constraints separately.
    $report['fkCoverage'] = @($report.providers | ForEach-Object {
            $d = $_;
            $groups = @($d.foreignKeys | Group-Object {
                $_.table + '.' + $_.name
            })
            $catalog = @($d.constraints | Where-Object {
                $_.type_desc -eq 'FOREIGN_KEY_CONSTRAINT' -or $_.contype -eq 'f'
            })
            $missing = @($catalog | Where-Object {
                ($groups.Name) -cnotcontains ($_.table + '.' + $_.name)
            })
            $extra = @($groups | Where-Object {
                $_.Name -cnotin @($catalog | ForEach-Object {
                    $_.table + '.' + $_.name
                })
            })
            $bad = @($groups | Where-Object {
                $ord = @($_.Group | Sort-Object ordinal | ForEach-Object {
                    [int]$_.ordinal
                });
                ($ord -join ',') -ne ((1 .. $ord.Count) -join ',')
            })
            [pscustomobject]@{
                provider = $d.provider;
                columnMappings = $d.foreignKeys.Count;
                relationships = $groups.Count;
                catalogCount = $catalog.Count;
                missing = $missing;
                extra = $extra;
                invalidOrdinals = $bad;
                complete = ($missing.Count -eq 0 -and $extra.Count -eq 0 -and $bad.Count -eq 0 -and $groups.Count -eq $catalog.Count)
            }
        })
    function Normalize-DsfSimpleExpression($value, $type) {
        if ($null -eq $value) {
            return '<absent>'
        }
        $v = ([string]$value).Trim()
        # Only simple atomic expressions: never strip arbitrary grouping or casts.
        $v = $v -replace '\[([a-z_][a-z_0-9]*)\]', '$1'
        if ($v -match '^\(*\s*(true|false|[0-9]+)\s*\)*$') {
            $v = $Matches[1];
            if ($type -eq 'BOOLEAN') {
                if ($v -in '1', 'true') {
                    return 'true'
                };
                if ($v -in '0', 'false') {
                    return 'false'
                }
            };
            return $v
        }
        if ($v -match '^\(*\s*([a-z_][a-z_0-9]*)\s+IS\s+(NOT\s+)?NULL\s*\)*$') {
            return ($Matches[1] + ' IS ' + $Matches[2] + 'NULL').ToLowerInvariant()
        }
        return $null
    }
    function Get-IndexTerms($predicate, $table) {
        if ([string]::IsNullOrEmpty($predicate)) { return '<absent>' }
        # This grammar only admits conjunctions of atoms. Reject OR, casts and functions.
        if ($predicate -match '[^a-zA-Z0-9_\[\]\(\)=\s]') { return $null }
        $terms = foreach ($atom in (($predicate -replace '[\[\]()]', '') -split '\s+AND\s+')) {
            if ($atom.Trim() -match '^([a-z_][a-z_0-9]*)\s*=\s*(true|false|[0-9]+)$') {
                $column = $Matches[1]
                $literal = $Matches[2]
                if ($expected.tables.$table.$column.type -eq 'BOOLEAN') {
                    if ($literal -in '1', 'true') { $literal = 'true' }
                    elseif ($literal -in '0', 'false') { $literal = 'false' }
                    else { return $null }
                }
                "$column=$literal"
            } elseif ($atom.Trim() -match '^([a-z_][a-z_0-9]*)\s+IS\s+(NOT\s+)?NULL$') {
                ($Matches[1] + ' is ' + $Matches[2] + 'null').ToLowerInvariant()
            } else {
                return $null
            }
        }
        return (($terms | Sort-Object) -join ' and ')
    }
    $a = $report.providers[0];
    $b = $report.providers[1]
    foreach ($c in $a.columns) {
        if ($c.computed) {
            continue
        };
        $other = @($b.columns | Where-Object {
            $_.table -ceq $c.table -and $_.column -ceq $c.column
        })
        if ($other.Count -ne 1) {
            continue
        };
        $d = $other[0]
        if ($null -eq $c.default_expression -and $null -eq $d.default_expression) {
            continue
        }
        $x = Normalize-DsfSimpleExpression $c.default_expression $c.type;
        $y = Normalize-DsfSimpleExpression $d.default_expression $d.type
        $status = if ($null -eq $x -or $null -eq $y) {
            'review-required'
        } elseif ($x -ceq $y) {
            'equivalent'
        } else {
            'divergent'
        }
        $semantic += [pscustomobject]@{
            category = 'DEFAULT';
            key = ($c.table + '.' + $c.column);
            status = $status;
            sqlserver = $c.default_expression;
            postgresql = $d.default_expression
        }
    }
    foreach ($kind in 'PK', 'UNIQUE', 'CHECK', 'INDEX') {
        $am = @{};
        $bm = @{}
        if ($kind -eq 'INDEX') {
            foreach ($g in ($a.indexes | Where-Object {
                -not $_.is_primary_key -and -not $_.is_unique_constraint
            } | Group-Object {
                $_.table + '.' + $_.name
            })) {
                $am[$g.Name] = @($g.Group)
            }
            foreach ($i in $b.indexes) {
                if (-not @($b.constraints | Where-Object {
                    $_.table -ceq $i.table -and $_.name -ceq $i.name -and $_.contype -in 'p', 'u'
                }).Count) {
                    $bm[$i.table + '.' + $i.name] = $i
                }
            }
        } else {
            $st = @{
                PK = 'PRIMARY_KEY_CONSTRAINT';
                UNIQUE = 'UNIQUE_CONSTRAINT';
                CHECK = 'CHECK_CONSTRAINT'
            }[$kind];
            $pt = @{
                PK = 'p';
                UNIQUE = 'u';
                CHECK = 'c'
            }[$kind]
            foreach ($i in $a.constraints | Where-Object {$_.type_desc -eq $st}) {
                $am[$i.table + '.' + $i.name] = $i
            }
            foreach ($i in $b.constraints | Where-Object {$_.contype -eq $pt}) {
                $bm[$i.table + '.' + $i.name] = $i
            }
        }
        foreach ($key in (@($am.Keys) + @($bm.Keys) | Sort-Object -Unique)) {
            $x = $am[$key];
            $y = $bm[$key];
            $status = 'review-required';
            $reason = 'Requires expression or provider-specific review'
            if ($null -ne $x -and
                $null -ne $y -and
                $kind -in 'PK', 'UNIQUE') {
                $rows = @($a.indexes | Where-Object {
                    ($_.table + '.' + $_.name) -ceq $key
                } | Sort-Object key_ordinal)
                if ($y.definition -match '^(PRIMARY KEY|UNIQUE) \(([a-z_0-9, ]+)\)$' -and $rows.Count -gt 0) {
                    $left = ($rows.column -join ',');
                    $right = $Matches[2] -replace ' ', ''
                    if ($left -ceq $right -and $y.convalidated -and -not @($rows | Where-Object {
                        $_.is_disabled -or -not $_.is_unique
                    }).Count) {
                        if ($kind -eq 'PK' -or -not @($rows | Where-Object {
                            $col = $_.column;
                            $tbl = $_.table;
                            @($a.columns | Where-Object {
                                $_.table -ceq $tbl -and $_.column -ceq $col -and $_.nullable
                            }).Count -gt 0
                        }).Count) {
                            $status = 'equivalent';
                            $reason = 'Ordered key columns and validity'
                        }
                    }
                    elseif ($left -cne $right) {
                        $status = 'divergent';
                        $reason = 'Different key columns'
                    }
                }
            }
            if ($kind -eq 'CHECK' -and
                $null -ne $x -and
                $null -ne $y) {
                # Safe subset: single column comparison with integer literal or another column.
                $pattern = '^\s*\(*\s*([a-z_][a-z_0-9]*)\s*(>=|<=|<>|=|>|<)\s*\(*\s*([a-z_][a-z_0-9]*|[0-9]+)\s*\)*\s*$'
                $l = ($x.definition -replace '\[([a-z_][a-z_0-9]*)\]', '$1');
                $r = $y.definition -replace '^CHECK\s*', ''
                if ($l -match $pattern) {
                    $sig = $Matches[1] + $Matches[2] + $Matches[3];
                    if ($r -match $pattern) {
                        if ($sig -ceq ($Matches[1] + $Matches[2] + $Matches[3]) -and
                            -not $x.is_disabled -and
                            -not $x.is_not_trusted -and
                            $y.convalidated) {
                            $status = 'equivalent';
                            $reason = 'Simple comparison'
                        }
                    }
                }
            }
            if ($kind -eq 'INDEX' -and
                $null -ne $x -and
                $null -ne $y) {
                $rows = @($x | Sort-Object key_ordinal);
                $first = $rows[0]
                if ($y.definition -match '^CREATE (?:UNIQUE )?INDEX [a-z_0-9]+ ON [a-z_0-9.]+ USING btree \(([a-z_0-9, ]+)\)(?: WHERE .+)?$') {
                    $right = $Matches[1] -replace ' ', '';
                    $left = $rows.column -join ','
                    $lf = Get-IndexTerms $first.filter_definition $first.table;
                    $rf = Get-IndexTerms $y.filter_definition $y.table
                    if ($left -ceq $right -and $first.is_unique -eq $y.indisunique -and $y.indisvalid -and $y.indisready -and -not $y.indnullsnotdistinct -and -not @($rows | Where-Object {
                        $_.is_disabled -or $_.is_included_column -or $_.is_descending_key
                    }).Count -and $null -ne $lf -and $lf -ceq $rf) {
                        $nullable = @($rows | Where-Object {
                            $col = $_.column;
                            @($a.columns | Where-Object {
                                $_.table -ceq $first.table -and $_.column -ceq $col -and $_.nullable
                            }).Count -gt 0
                        })
                        if (-not $first.is_unique -or
                            $nullable.Count -eq 0 -or
                            (@($nullable | Where-Object { ($_.column + ' is not null') -cnotin ($lf -split ' and ') }).Count -eq 0)) {
                            $status = 'equivalent';
                            $reason = 'Ordered keys, uniqueness, validity and simple predicate'
                        }
                    }
                }
            }
            if ($kind -eq 'INDEX' -and $key -ceq 'seguranca.usuario_token.ux_usuario_token_hash') {
                if ($status -cne 'equivalent' -or @($x).Count -ne 1 -or $x[0].column -cne 'token_hash' -or
                    -not $x[0].is_unique -or -not $y.indisunique -or $null -ne $x[0].filter_definition -or
                    $null -ne $y.filter_definition) {
                    $status = 'divergent';
                    $reason = 'Expected an unfiltered unique key on token_hash'
                }
            }
            if ($kind -eq 'CHECK' -and $reviewed.PSObject.Properties[$key]) {
                $known = $reviewed.$key
                if ($x.definition -ceq $known.sqlserver -and $y.definition -ceq $known.postgresql -and
                    !$x.is_disabled -and !$x.is_not_trusted -and $y.convalidated) {
                    $status = 'equivalent'
                    $reason = 'Reviewed boolean predicate: ' + $known.canonical
                } else {
                    $status = 'divergent'
                    $reason = 'Reviewed predicate or enforcement state changed'
                }
            }
            if ($kind -eq 'CHECK' -and $key -ceq 'seguranca.usuario.ck_usuario_login') {
                if ($null -ne $x -and $null -ne $y -and
                    $x.definition -ceq $expected.loginCheck.sqlserver -and
                    $y.definition -ceq $expected.loginCheck.postgresql -and
                    -not $x.is_disabled -and -not $x.is_not_trusted -and $y.convalidated) {
                    $status = 'equivalent'
                    $reason = 'Validated MI00017 ASCII login checks'
                } else {
                    $status = 'divergent'
                    $reason = 'Unexpected login definition or enforcement state'
                }
            }
            if ($kind -eq 'CHECK' -and $key -ceq 'seguranca.usuario_token.ck_token_hash_tamanho') {
                $left = ([string]$x.definition) -replace '[\s\[\]()]', ''
                $right = ([string]$y.definition) -replace '[\s()]', ''
                if ($null -ne $x -and
                    $null -ne $y -and
                    $left -ieq 'datalengthtoken_hash=32' -and
                    $right -ieq 'CHECKoctet_lengthtoken_hash=32' -and
                    -not $x.is_disabled -and
                    -not $x.is_not_trusted -and
                    $y.convalidated) {
                    $status = 'equivalent';
                    $reason = 'Trusted binary length checks enforce 32 bytes'
                } else {
                    $status = 'divergent';
                    $reason = 'Unexpected or unvalidated binary length check'
                }
            }
            $semantic += [pscustomobject]@{
                category = $kind;
                key = $key;
                status = $status;
                reason = $reason;
                sqlserver = $x;
                postgresql = $y
            }
        }
    }
    foreach ($required in @(
            [pscustomobject]@{category = 'CHECK';key = 'seguranca.usuario.ck_usuario_login'},
            [pscustomobject]@{category = 'CHECK';key = 'seguranca.usuario_token.ck_token_hash_tamanho'},
            [pscustomobject]@{category = 'INDEX';key = 'seguranca.usuario_token.ux_usuario_token_hash'}
        )) {
        if (-not @($semantic | Where-Object {
            $_.category -ceq $required.category -and $_.key -ceq $required.key -and $_.status -ceq 'equivalent'
        }).Count) {
            $report.differences += [pscustomobject]@{key = $required.key;reason = 'Missing, invalid or non-equivalent security protection'}
        }
    }
    # PostgreSQL 18 exposes NOT NULL as catalog constraints; inventory already checks nullability.
    $report['providerSpecific'] = @($b.constraints | Where-Object {$_.contype -eq 'n'})
    $report['semanticCategorySummary'] = @($semantic | Group-Object category, status | ForEach-Object {
        [pscustomobject]@{
            category = $_.Group[0].category;
            status = $_.Group[0].status;
            count = $_.Count
        }
    })
    $report['semanticComparisons'] = $semantic
    $dispositions = Get-Content (Join-Path $dir 'SemanticDispositions.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    $report['reviewDispositions'] = @(foreach ($item in $semantic) {
        $entry = $dispositions.PSObject.Properties[$item.key]
        if ($null -eq $entry) { continue }
        $review = $entry.Value
        $matchesCatalog = $review.category -ceq $item.category
        foreach ($provider in 'sqlserver','postgresql') {
            $reference = ConvertTo-Json -InputObject $review.$provider -Depth 16 -Compress
            $observed = ConvertTo-Json -InputObject $item.$provider -Depth 16 -Compress
            $matchesCatalog = $matchesCatalog -and ($reference -ceq $observed)
        }
        if (!$matchesCatalog) {
            $report.differences += [pscustomobject]@{key = $item.key;reason = 'Reviewed catalog signature changed'}
        }
        [pscustomobject]@{key = $item.key;disposition = $review.disposition;catalogMatches = $matchesCatalog;basis = $review.basis}
    })
    if ($report.reviewDispositions.Count -ne @($dispositions.PSObject.Properties).Count) {
        $report.differences += [pscustomobject]@{key = 'reviewDispositions';reason = 'Missing reviewed catalog object'}
    }
    $report['semanticSummary'] = @($semantic | Group-Object status | ForEach-Object {
        [pscustomobject]@{status = $_.Name;count = $_.Count}
    })
    $report.semanticReview = if (@($report.fkCoverage | Where-Object {-not $_.complete}).Count -or @($semantic | Where-Object {$_.status -ne 'equivalent'}).Count) {
        'pending-manual-review'
    } else {
        'equivalent'
    }

    $report.status = if ($report.differences.Count -eq 0) {
        'inventory-conformant'
    } else {
        'differences'
    }
} finally {
    $path = Join-Path $reportDir ('structure-' + [guid]::NewGuid().ToString('N') + '.json');
    $report | ConvertTo-Json -Depth 30 | Set-Content -LiteralPath $path -Encoding UTF8;
    Write-Host "Report: $path"
}
if ($report.differences.Count -gt 0 -or
    @($report.fkCoverage | Where-Object {-not $_.complete}).Count -or
    @($semantic | Where-Object {$_.status -eq 'divergent'}).Count) {
    exit 1
}
