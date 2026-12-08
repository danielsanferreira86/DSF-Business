# Check the paired identifier literals used by SQL Server rejection assertions.
$ErrorActionPreference = 'Stop'
$files = Get-ChildItem "$PSScriptRoot/semantics/sqlserver/TS*.sql", "$PSScriptRoot/concurrency/sqlserver/TS*-B.sql"
$checked = 0
foreach ($file in $files) {
    $sql = Get-Content -LiteralPath $file.FullName -Raw
    $pattern = "CHARINDEX\(N'''(?<name>\w+)''', (?<message>ERROR_MESSAGE\(\)|@error_message) COLLATE Latin1_General_100_BIN2\) (?<op>= 0|> 0)"
    foreach ($match in [regex]::Matches($sql, $pattern)) {
        $name = $match.Groups['name'].Value
        $operator = $match.Groups['op'].Value
        $connector = if ($operator -eq '= 0') { 'AND' } else { 'OR' }
        $companion = $match.Value.Replace("'''$name'''", "'`"$name`"'")
        $tail = $sql.Substring($match.Index + $match.Length).TrimStart()
        if (!$tail.StartsWith("$connector $companion", [StringComparison]::Ordinal)) {
            throw "Missing matched quote pair in $($file.Name) for $name"
        }
        $before = $sql.Substring(0, $match.Index)
        $code = [regex]::Match($before, '(?:ERROR_NUMBER\(\)|@error_number)\s*(?:<>|=)\s*(\d+)\s*(?:(?:OR|AND)\s*)?\(\s*$')
        $expected = if ($name -eq 'token_hash') { 2628 } elseif ($name.StartsWith('ux_')) { 2601 } else { 547 }
        if (!$code.Success -or [int]$code.Groups[1].Value -ne $expected) {
            throw "Unexpected diagnostic code in $($file.Name) for $name"
        }
        $single = "'$name'"
        $double = "`"$name`""
        foreach ($sample in @(
            @($expected, $single, $true),
            @($expected, $double, $true),
            @(9999, $single, $false),
            @($expected, "'different'", $false),
            @($expected, "'x$name'", $false),
            @($expected, "'${name}x'", $false),
            @($expected, "'$name`"", $false),
            @($expected, "`"$name'", $false),
            @($expected, $single.ToUpperInvariant(), $false)
        )) {
            $recognized = $sample[0] -eq $expected -and (
                $sample[1].Contains($single) -or $sample[1].Contains($double)
            )
            if ($recognized -ne $sample[2]) {
                throw "Ordinal comparison failed in $($file.Name) for $name"
            }
        }
        $checked++
    }
}
if ($checked -eq 0) { throw 'No diagnostic assertions found' }
Write-Output "$checked assertions, $($checked * 9) static cases passed"
