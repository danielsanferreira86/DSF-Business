# DSF Business Starter Kit - v1.0.0
Set-StrictMode -Version Latest

function Get-DsfEnvironmentPolicy {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Environment)
    switch -CaseSensitive ($Environment) {
        'Dev' {
            $db = 'dsf_business_dev';
            $ops = @('Connection', 'Diagnostic', 'Isolation', 'PermissionTest')
        }
        'Test' {
            $db = 'dsf_business_test';
            $ops = @('Connection', 'Diagnostic', 'Isolation', 'PermissionTest', 'IntegrationTest', 'TestCleanup')
        }
        'Hml' {
            $db = 'dsf_business_hml';
            $ops = @()
        }
        'Prod' {
            $db = 'dsf_business';
            $ops = @()
        }
        default {
            throw 'DSF-GUARD: Unknown environment.'
        }
    }
    [pscustomobject]@{
        Environment = $Environment;
        Database = $db;
        Operations = $ops
    }
}

function Assert-DsfOperationAllowed {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Environment,
        [Parameter(Mandatory)][string]$Operation)
    $policy = Get-DsfEnvironmentPolicy -Environment $Environment
    if ($policy.Operations -cnotcontains $Operation) {
        throw 'DSF-GUARD: Operation not allowed.'
    }
}

function Assert-DsfExecutionTarget {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Provider,
        [Parameter(Mandatory)][string]$Environment,
        [Parameter(Mandatory)][string]$Server,
        [Parameter(Mandatory)][string]$Database,
        [Parameter(Mandatory)][string]$Operation,
        [int]$Port=0
    )
    Assert-DsfOperationAllowed -Environment $Environment -Operation $Operation
    $policy = Get-DsfEnvironmentPolicy -Environment $Environment
    if ($Database -cne $policy.Database) {
        throw 'DSF-GUARD: Database mismatch.'
    }
    switch -CaseSensitive ($Provider) {
        'SqlServer' {
            if ($Server -cne '.\SQLEXPRESS' -or $Port -ne 0) {
                throw 'DSF-GUARD: SQL Server endpoint not allowed.'
            }
        }
        'PostgreSql' {
            if ($Server -cne 'localhost' -or $Port -ne 5432) {
                throw 'DSF-GUARD: PostgreSQL endpoint not allowed.'
            }
        }
        default {
            throw 'DSF-GUARD: Unknown provider.'
        }
    }
}

function Assert-DsfCredentialIdentity {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Environment,
        [Parameter(Mandatory)][string]$Role,
        [Parameter(Mandatory)][string]$UserName
    )
    if (@('Dev', 'Test') -cnotcontains $Environment -or @('Migrator', 'App') -cnotcontains $Role) {
        throw 'DSF-GUARD: Technical identity not allowed.'
    }
    $expected = 'dsf_{0}_{1}' -f $Environment.ToLowerInvariant(), $Role.ToLowerInvariant()
    if ($UserName -cne $expected) {
        throw 'DSF-GUARD: Credential identity mismatch.'
    }
}

function Assert-DsfConnectedEnvironment {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Provider,
        [Parameter(Mandatory)][string]$Environment,
        [Parameter(Mandatory)][string]$Server,
        [Parameter(Mandatory)][string]$Database,
        [Parameter(Mandatory)][string]$Operation,
        [Parameter(Mandatory)][string]$Role,
        [Parameter(Mandatory)][string]$SessionUser,
        [Parameter(Mandatory)][string]$CurrentUser,
        [Parameter(Mandatory)][bool]$IsPrivileged,
        [Parameter(Mandatory)][string]$ObservedServer,
        [Parameter(Mandatory)][string]$ExpectedServerIdentity,
        [int]$Port=0
    )
    Assert-DsfExecutionTarget -Provider $Provider -Environment $Environment -Server $Server -Database $Database -Operation $Operation -Port $Port
    Assert-DsfCredentialIdentity -Environment $Environment -Role $Role -UserName $SessionUser
    Assert-DsfCredentialIdentity -Environment $Environment -Role $Role -UserName $CurrentUser
    if ($IsPrivileged -or
        [string]::IsNullOrWhiteSpace($ExpectedServerIdentity) -or
        $ObservedServer -cne $ExpectedServerIdentity) {
        throw 'DSF-GUARD: Connected identity or privilege mismatch.'
    }
}

# Authorizes only an isolation probe, never DDL/DML or a successful cross session.
function Assert-DsfIsolationProbe {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Provider,
        [Parameter(Mandatory)][string]$SourceEnvironment,
        [Parameter(Mandatory)][string]$TargetEnvironment,
        [Parameter(Mandatory)][string]$Server,
        [Parameter(Mandatory)][string]$Database,
        [Parameter(Mandatory)][string]$Role,
        [Parameter(Mandatory)][string]$UserName,
        [int]$Port=0
    )
    Assert-DsfOperationAllowed -Environment $SourceEnvironment -Operation Isolation
    Assert-DsfExecutionTarget -Provider $Provider -Environment $TargetEnvironment -Server $Server -Database $Database -Operation Isolation -Port $Port
    Assert-DsfCredentialIdentity -Environment $SourceEnvironment -Role $Role -UserName $UserName
    if ($SourceEnvironment -ceq $TargetEnvironment) {
        throw 'DSF-GUARD: Cross probe requires distinct environments.'
    }
}
function Get-DsfTestBinding {
    param([ValidateSet('sqlserver', 'postgresql')][string]$Provider)
    $path = Join-Path $PSScriptRoot "../../_local/identity/$Provider-test.uuid"
    $text = (Get-Content -LiteralPath $path -Raw -ErrorAction Stop).Trim()
    $uuid = [Guid]::Empty
    if (![Guid]::TryParseExact($text, 'D', [ref]$uuid) -or $uuid -eq [Guid]::Empty) {
        throw 'Invalid external TEST environment binding'
    }
    return $uuid.ToString('D')
}

function New-DsfSqlcmdInput {
    param([string]$Path, [string]$Guard, [string]$Script, [string]$SeedRoot)
    $lines = @(
        ':r "' + $Guard + '"'
        if ($SeedRoot) {
            [IO.File]::ReadAllText($Script).Replace(':r "$(SeedRoot)/', ':r "' + $SeedRoot + '/')
        } else {
            ':r "' + $Script + '"'
        }
    )
    [IO.File]::WriteAllLines($Path, [string[]]$lines, [Text.UTF8Encoding]::new($false))
    return $Path
}

Export-ModuleMember -Function New-DsfSqlcmdInput, Get-DsfTestBinding, Get-DsfEnvironmentPolicy, Assert-DsfOperationAllowed, Assert-DsfExecutionTarget, Assert-DsfCredentialIdentity, Assert-DsfConnectedEnvironment, Assert-DsfIsolationProbe
