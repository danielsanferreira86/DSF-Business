# DSF Business Starter Kit - v1.0.0
[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$script:Results = New-Object 'System.Collections.Generic.List[object]'
function Test-GuardCase {
    param(
        [string]$Name,
        [scriptblock]$Action,
        [string]$ExpectedError=''
    )
    $actual = ''
    try {
        & $Action | Out-Null
    } catch {
        $actual = $_.Exception.Message
    }
    $passed = $actual -ceq $ExpectedError
    $id = 'TG{0:00}' -f ($script:Results.Count + 1)
    $script:Results.Add([pscustomobject]@{
        ID = $id;
        Test = $Name;
        Passed = $passed
    })
    if ($passed) {
        Write-Host "[OK] $id $Name" -ForegroundColor Green
    }
    else {
        Write-Host "[FAIL] $id $Name expected=[$ExpectedError] actual=[$actual]" -ForegroundColor Red
    }
}
try {
    Import-Module (Join-Path $PSScriptRoot '../common/DsfEnvironmentGuard.psm1') -Force -ErrorAction Stop
    $policies = @(
        @{
            Env = 'Dev';
            Db = 'dsf_business_dev';
            Ops = 'Connection,Diagnostic,Isolation,PermissionTest'
        },
        @{
            Env = 'Test';
            Db = 'dsf_business_test';
            Ops = 'Connection,Diagnostic,Isolation,PermissionTest,IntegrationTest,TestCleanup'
        },
        @{
            Env = 'Hml';
            Db = 'dsf_business_hml';
            Ops = ''
        },
        @{
            Env = 'Prod';
            Db = 'dsf_business';
            Ops = ''
        }
    )
    foreach ($p in $policies) {
        Test-GuardCase "Policy $($p.Env)" {
            $v = Get-DsfEnvironmentPolicy -Environment $p.Env;
            if ($v.Environment -cne $p.Env -or
                $v.Database -cne $p.Db -or
                ($v.Operations -join ',') -cne $p.Ops) {
                throw 'Policy mismatch'
            }
        }
    }
    Test-GuardCase 'Unknown environment' {
        Get-DsfEnvironmentPolicy -Environment Unknown
    } 'DSF-GUARD: Unknown environment.'
    foreach ($p in $policies) {
        foreach ($op in @('Connection', 'Diagnostic', 'Isolation', 'PermissionTest', 'IntegrationTest', 'TestCleanup', 'Migration')) {
            $err = if (($p.Ops -split ',') -ccontains $op) {
                ''
            } else {
                'DSF-GUARD: Operation not allowed.'
            }
            Test-GuardCase "Operation $($p.Env)/$op" {
                Assert-DsfOperationAllowed -Environment $p.Env -Operation $op
            } $err
        }
    }
    foreach ($provider in @('SqlServer', 'PostgreSql')) {
        $server = if ($provider -eq 'SqlServer') {
            '.\SQLEXPRESS'
        } else {
            'localhost'
        }
        $port = if ($provider -eq 'SqlServer') {
            0
        } else {
            5432
        }
        foreach ($envName in @('Dev', 'Test')) {
            $db = 'dsf_business_' + $envName.ToLowerInvariant()
            $other = if ($envName -eq 'Dev') {
                'Test'
            } else {
                'Dev'
            }
            $otherDb = 'dsf_business_' + $other.ToLowerInvariant()
            $target = @{
                Provider = $provider;
                Environment = $envName;
                Server = $server;
                Port = $port;
                Database = $db;
                Operation = 'PermissionTest'
            }
            Test-GuardCase "$provider $envName valid target" {
                Assert-DsfExecutionTarget @target
            }
            foreach ($bad in @('dsf_business', 'dsf_business_hml', 'client_test', $otherDb)) {
                $t = $target.Clone();
                $t.Database = $bad
                Test-GuardCase "$provider $envName wrong database $bad" {
                    Assert-DsfExecutionTarget @t
                } 'DSF-GUARD: Database mismatch.'
            }
            $endpointError = if ($provider -eq 'SqlServer') {
                'DSF-GUARD: SQL Server endpoint not allowed.'
            } else {
                'DSF-GUARD: PostgreSQL endpoint not allowed.'
            }
            $t = $target.Clone();
            $t.Server = 'remote.example'
            Test-GuardCase "$provider $envName wrong server" {
                Assert-DsfExecutionTarget @t
            } $endpointError
            $t = $target.Clone();
            $t.Port = 9999
            Test-GuardCase "$provider $envName wrong port" {
                Assert-DsfExecutionTarget @t
            } $endpointError
            foreach ($role in @('Migrator', 'App')) {
                $user = 'dsf_' + $envName.ToLowerInvariant() + '_' + $role.ToLowerInvariant()
                $c = $target.Clone();
                $c.Role = $role;
                $c.SessionUser = $user;
                $c.CurrentUser = $user;
                $c.IsPrivileged = $false;
                $c.ObservedServer = 'fixture-server';
                $c.ExpectedServerIdentity = 'fixture-server'
                Test-GuardCase "$provider $user connected" {
                    Assert-DsfConnectedEnvironment @c
                }
                foreach ($field in @('SessionUser', 'CurrentUser')) {
                    $t = $c.Clone();
                    $t[$field] = 'administrator'
                    Test-GuardCase "$provider $user wrong $field" {
                        Assert-DsfConnectedEnvironment @t
                    } 'DSF-GUARD: Credential identity mismatch.'
                }
                $t = $c.Clone();
                $t.IsPrivileged = $true
                Test-GuardCase "$provider $user privileged" {
                    Assert-DsfConnectedEnvironment @t
                } 'DSF-GUARD: Connected identity or privilege mismatch.'
                $t = $c.Clone();
                $t.ObservedServer = 'other-server'
                Test-GuardCase "$provider $user observed server mismatch" {
                    Assert-DsfConnectedEnvironment @t
                } 'DSF-GUARD: Connected identity or privilege mismatch.'
                $t = $c.Clone();
                $t.ExpectedServerIdentity = ' '
                Test-GuardCase "$provider $user missing expected identity" {
                    Assert-DsfConnectedEnvironment @t
                } 'DSF-GUARD: Connected identity or privilege mismatch.'
                $probe = @{
                    Provider = $provider;
                    SourceEnvironment = $envName;
                    TargetEnvironment = $other;
                    Server = $server;
                    Port = $port;
                    Database = $otherDb;
                    Role = $role;
                    UserName = $user
                }
                Test-GuardCase "$provider $user cross probe" {
                    Assert-DsfIsolationProbe @probe
                }
                $t = $probe.Clone();
                $t.TargetEnvironment = $envName;
                $t.Database = $db
                Test-GuardCase "$provider $user same environment probe" {
                    Assert-DsfIsolationProbe @t
                } 'DSF-GUARD: Cross probe requires distinct environments.'
                $t = $probe.Clone();
                $t.TargetEnvironment = 'Prod';
                $t.Database = 'dsf_business'
                Test-GuardCase "$provider $user production probe" {
                    Assert-DsfIsolationProbe @t
                } 'DSF-GUARD: Operation not allowed.'
                $t = $probe.Clone();
                $t.UserName = 'administrator'
                Test-GuardCase "$provider $user wrong probe identity" {
                    Assert-DsfIsolationProbe @t
                } 'DSF-GUARD: Credential identity mismatch.'
            }
        }
    }
    foreach ($envName in @('Dev', 'Test')) {
        foreach ($role in @('Migrator', 'App')) {
            $user = 'dsf_' + $envName.ToLowerInvariant() + '_' + $role.ToLowerInvariant()
            Test-GuardCase "Credential $user" {
                Assert-DsfCredentialIdentity -Environment $envName -Role $role -UserName $user
            }
            Test-GuardCase "Credential wrong $user" {
                Assert-DsfCredentialIdentity -Environment $envName -Role $role -UserName 'postgres'
            } 'DSF-GUARD: Credential identity mismatch.'
        }
    }
    Test-GuardCase 'Administrative role' {
        Assert-DsfCredentialIdentity -Environment Dev -Role Admin -UserName sa
    } 'DSF-GUARD: Technical identity not allowed.'
    Test-GuardCase 'Production credential' {
        Assert-DsfCredentialIdentity -Environment Prod -Role App -UserName dsf_prod_app
    } 'DSF-GUARD: Technical identity not allowed.'
    Test-GuardCase 'Unknown provider' {
        Assert-DsfExecutionTarget -Provider Unknown -Environment Dev -Server localhost -Database dsf_business_dev -Operation Connection
    } 'DSF-GUARD: Unknown provider.'
    $passed = @($script:Results | Where-Object Passed).Count
    $total = $script:Results.Count
    Write-Host "Passed: $passed/$total"
    if ($total -ne 152 -or $passed -ne $total) {
        exit 1
    }
    exit 0
} catch {
    Write-Host "[FAIL] $($_.Exception.Message)" -ForegroundColor Red;
    exit 1
}
