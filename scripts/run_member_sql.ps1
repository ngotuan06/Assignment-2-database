param(
    [ValidateSet("base", "m1_phuc", "m2_nam", "m3_nhat", "m4_minh", "m5_tuan", "all")]
    [string]$Member = "m3_nhat"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$RepoRoot = Split-Path -Parent $ScriptDir
$EnvPath = Join-Path $RepoRoot ".env"
if (-not (Test-Path $EnvPath)) {
    $ParentEnvPath = Join-Path (Split-Path -Parent $RepoRoot) ".env"
    if (Test-Path $ParentEnvPath) {
        $EnvPath = $ParentEnvPath
    }
}

$EnvMap = @{}
if (Test-Path $EnvPath) {
    foreach ($line in Get-Content -Path $EnvPath -Encoding UTF8) {
        $trimmed = $line.Trim()
        if ($trimmed -eq "" -or $trimmed.StartsWith("#")) { continue }
        $idx = $trimmed.IndexOf("=")
        if ($idx -gt 0) {
            $EnvMap[$trimmed.Substring(0, $idx).Trim()] = $trimmed.Substring($idx + 1).Trim()
        }
    }
}

$DbHost = if ($env:MYSQL_HOST) { $env:MYSQL_HOST } elseif ($EnvMap.ContainsKey("MYSQL_HOST")) { $EnvMap["MYSQL_HOST"] } else { "127.0.0.1" }
if ($DbHost -eq "db") { $DbHost = "127.0.0.1" }
$DbPort = if ($env:MYSQL_PORT) { $env:MYSQL_PORT } elseif ($EnvMap.ContainsKey("MYSQL_PORT")) { $EnvMap["MYSQL_PORT"] } else { "3306" }
$DbUser = if ($env:MYSQL_USER) { $env:MYSQL_USER } elseif ($EnvMap.ContainsKey("MYSQL_USER")) { $EnvMap["MYSQL_USER"] } else { "root" }
$DbPass = if ($env:MYSQL_PASSWORD) { $env:MYSQL_PASSWORD } elseif ($EnvMap.ContainsKey("MYSQL_PASSWORD")) { $EnvMap["MYSQL_PASSWORD"] } else { "root1234" }

$CandidatePaths = @(
    "C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe",
    "C:\Program Files\MySQL\MySQL Server 8.4\bin\mysql.exe",
    "C:\xampp\mysql\bin\mysql.exe"
)
$MysqlExe = $null
$CmdLookup = Get-Command mysql -ErrorAction SilentlyContinue
if ($null -ne $CmdLookup) {
    $MysqlExe = $CmdLookup.Source
} else {
    foreach ($p in $CandidatePaths) {
        if (Test-Path $p) { $MysqlExe = $p; break }
    }
}
if ($null -eq $MysqlExe) {
    throw "[ERROR] Could not locate mysql.exe."
}

$ScriptQueue = @(
    (Join-Path $RepoRoot "database\sql_base\01_schema_chot.sql"),
    (Join-Path $RepoRoot "database\sql_base\02_seed_chot.sql"),
    (Join-Path $RepoRoot "database\sql_base\03_verify_schema_and_seed.sql")
)

switch ($Member) {
    "base" { }
    "m1_phuc" { $ScriptQueue += (Join-Path $RepoRoot "database\sql_members\m1_phuc_2452999_queries_2_3.sql") }
    "m2_nam"  { $ScriptQueue += (Join-Path $RepoRoot "database\sql_members\m2_nam_2452788_triggers_2_2_1.sql") }
    "m3_nhat" {
        $ScriptQueue += (Join-Path $RepoRoot "database\sql_members\m3_nhat_2412466_crud_2_1_and_fn_2_4_1.sql")
        $ScriptQueue += (Join-Path $RepoRoot "database\sql_members\m3_nhat_2412466_test.sql")
    }
    "m4_minh" { $ScriptQueue += (Join-Path $RepoRoot "database\sql_members\m4_minh_2452764_fn_2_4_2.sql") }
    "m5_tuan" { $ScriptQueue += (Join-Path $RepoRoot "database\sql_members\m5_tuan_2453366_derived_2_2_2.sql") }
    "all" {
        $ScriptQueue += @(
            (Join-Path $RepoRoot "database\sql_members\m2_nam_2452788_triggers_2_2_1.sql"),
            (Join-Path $RepoRoot "database\sql_members\m5_tuan_2453366_derived_2_2_2.sql"),
            (Join-Path $RepoRoot "database\sql_members\m1_phuc_2452999_queries_2_3.sql"),
            (Join-Path $RepoRoot "database\sql_members\m3_nhat_2412466_crud_2_1_and_fn_2_4_1.sql"),
            (Join-Path $RepoRoot "database\sql_members\m4_minh_2452764_fn_2_4_2.sql"),
            (Join-Path $RepoRoot "database\sql_members\m3_nhat_2412466_test.sql")
        )
    }
}

$PrevPwd = $env:MYSQL_PWD
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$OrigOutputEncoding = $OutputEncoding
try {
    $env:MYSQL_PWD = $DbPass
    $OutputEncoding = $Utf8NoBom
    foreach ($scriptPath in $ScriptQueue) {
        Write-Output "[RUN] $scriptPath"
        $sqlText = [System.IO.File]::ReadAllText($scriptPath, [System.Text.Encoding]::UTF8).TrimStart([char]0xFEFF)
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $MysqlExe
        $psi.Arguments = "--default-character-set=utf8mb4 -h $DbHost -P $DbPort -u $DbUser"
        $psi.UseShellExecute = $false
        $psi.RedirectStandardInput = $true
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.StandardOutputEncoding = $Utf8NoBom
        $psi.StandardErrorEncoding = $Utf8NoBom

        $proc = [System.Diagnostics.Process]::Start($psi)
        $sw = New-Object System.IO.StreamWriter($proc.StandardInput.BaseStream, $Utf8NoBom)
        $sw.Write($sqlText)
        $sw.Close()

        $stdout = $proc.StandardOutput.ReadToEnd()
        $stderr = $proc.StandardError.ReadToEnd()
        $proc.WaitForExit()

        if ($stdout) {
            Write-Output $stdout.TrimEnd()
            foreach ($outLine in ($stdout -split "`r?`n")) {
                if ($outLine -match "\tFAIL\s*$") {
                    throw "[FAIL] SQL verification assertion failed in ${scriptPath}: $outLine"
                }
            }
        }
        if ($stderr) {
            foreach ($errLine in ($stderr -split "`r?`n")) {
                if ($errLine -and $errLine -notmatch 'Using a password on the command line interface can be insecure') {
                    Write-Output $errLine
                }
            }
        }
        if ($proc.ExitCode -ne 0) {
            throw "[FAIL] MySQL exited with code $($proc.ExitCode) at $scriptPath"
        }
    }
    Write-Output "[OK] Completed target '-Member $Member' cleanly on recruitment_db."
} finally {
    $OutputEncoding = $OrigOutputEncoding
    if ($null -eq $PrevPwd) {
        Remove-Item Env:\MYSQL_PWD -ErrorAction SilentlyContinue
    } else {
        $env:MYSQL_PWD = $PrevPwd
    }
}
