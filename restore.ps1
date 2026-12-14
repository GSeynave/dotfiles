[CmdletBinding()]
param(
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
if ($PSVersionTable.PSVersion.Major -lt 7) {
    throw 'Run this script with PowerShell 7 (pwsh) so it targets the PowerShell 7 profile.'
}

$repositoryRoot = $PSScriptRoot
$backupRoot = Join-Path $env:LOCALAPPDATA 'dotfiles-restore-backups'
$backupRunDirectory = $null
$issues = [System.Collections.Generic.List[string]]::new()
$sensitiveNamePattern = '(?i)(auth|token|password|passwd|secret|credential|api.?key|sign.?in|account)'
$sensitiveValuePattern = '(?i)(\bbearer\s+[A-Za-z0-9._~+/-]{8,}|(?:--?|/)?(?:token|password|passwd|secret|credential|api.?key)\s*(?:=|:|\s)\s*["'']?[A-Za-z0-9._~+/-]{6,})'

function Get-BackupRunDirectory {
    if (-not $script:backupRunDirectory) {
        $stamp = Get-Date -Format 'yyyyMMdd-HHmmss-fff'
        $script:backupRunDirectory = Join-Path $script:backupRoot $stamp
    }
    return $script:backupRunDirectory
}

function Test-SensitiveText {
    param([string]$Path)

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $false }
    if ([IO.Path]::GetExtension($Path) -match '(?i)^\.(png|jpe?g|gif|ico|webp|woff2?|ttf|otf)$') { return $false }
    $content = Get-Content -LiteralPath $Path -Raw -ErrorAction Stop
    $hasSensitiveAssignment = $content -match '(?im)(auth(?:entication|orization)?|token|password|passwd|secret|credential|api.?key)\w*["'']?\s*[:=]'
    return $hasSensitiveAssignment -or ($content -match $script:sensitiveValuePattern)
}

function Get-ArrayItemIdentity {
    param($Item)

    if ($Item -is [System.Collections.IDictionary]) {
        foreach ($candidate in @('guid', 'id', 'name')) {
            if ($Item.Contains($candidate) -and $null -ne $Item[$candidate]) {
                return "$candidate`:$($Item[$candidate])"
            }
        }
    }
    return $null
}

function Test-SensitiveJsonScalar {
    param($Value)

    return ($Value -is [string]) -and ($Value -match $script:sensitiveValuePattern)
}

function Merge-SafeJsonValue {
    param($Existing, $Incoming)

    # Preserve a credential-looking destination value even if the backup changes its JSON type.
    if (Test-SensitiveJsonScalar $Existing) { return $Existing }

    if ($Incoming -is [System.Collections.IDictionary]) {
        $merged = [ordered]@{}
        if ($Existing -is [System.Collections.IDictionary]) {
            foreach ($key in $Existing.Keys) { $merged[$key] = $Existing[$key] }
        }
        foreach ($key in $Incoming.Keys) {
            # Keep destination-only authentication/credential keys and values untouched,
            # but still merge safe siblings inside the same nested object.
            if ([string]$key -match $script:sensitiveNamePattern -or (Test-SensitiveJsonScalar $Incoming[$key])) { continue }
            if ($merged.Contains($key)) {
                $merged[$key] = Merge-SafeJsonValue -Existing $merged[$key] -Incoming $Incoming[$key]
            }
            else {
                $merged[$key] = Merge-SafeJsonValue -Existing $null -Incoming $Incoming[$key]
            }
        }
        return ,$merged
    }

    if (($Incoming -is [System.Collections.IList]) -and -not ($Incoming -is [string])) {
        $merged = [System.Collections.ArrayList]::new()
        if (($Existing -is [System.Collections.IList]) -and -not ($Existing -is [string])) {
            foreach ($item in $Existing) { [void]$merged.Add($item) }
        }
        foreach ($incomingItem in $Incoming) {
            if (Test-SensitiveJsonScalar $incomingItem) { continue }
            $identity = Get-ArrayItemIdentity $incomingItem
            $matchIndex = -1
            if ($identity) {
                for ($i = 0; $i -lt $merged.Count; $i++) {
                    if ((Get-ArrayItemIdentity $merged[$i]) -eq $identity) { $matchIndex = $i; break }
                }
            }
            if ($matchIndex -ge 0) {
                $merged[$matchIndex] = Merge-SafeJsonValue -Existing $merged[$matchIndex] -Incoming $incomingItem
            }
            else {
                $safeItem = Merge-SafeJsonValue -Existing $null -Incoming $incomingItem
                $serialized = ConvertTo-Json -InputObject $safeItem -Depth 100 -Compress
                $alreadyPresent = $false
                foreach ($item in $merged) {
                    if ((ConvertTo-Json -InputObject $item -Depth 100 -Compress) -eq $serialized) { $alreadyPresent = $true; break }
                }
                if (-not $alreadyPresent) { [void]$merged.Add($safeItem) }
            }
        }
        return ,$merged
    }

    return $Incoming
}

function Save-PreRestoreBackup {
    param(
        [Parameter(Mandatory)][string]$Destination,
        [Parameter(Mandatory)][string]$RepositoryRelativePath
    )

    if (-not (Test-Path -LiteralPath $Destination -PathType Leaf)) { return }
    $relativeBackupPath = $RepositoryRelativePath.Replace('/', [IO.Path]::DirectorySeparatorChar)
    $backupPath = Join-Path (Get-BackupRunDirectory) $relativeBackupPath
    if ($DryRun) {
        Write-Host "DRY RUN: back up existing '$Destination' to '$backupPath'"
        return
    }
    $parent = Split-Path -Parent $backupPath
    New-Item -ItemType Directory -Force -Path $parent | Out-Null
    Copy-Item -LiteralPath $Destination -Destination $backupPath -Force
}

function Write-RestoredFile {
    param(
        [Parameter(Mandatory)][string]$Source,
        [Parameter(Mandatory)][string]$Destination,
        [Parameter(Mandatory)][string]$RepositoryRelativePath,
        [switch]$MergeJson
    )

    if (-not (Test-Path -LiteralPath $Source -PathType Leaf)) {
        $script:issues.Add("Backup file is missing: $Source")
        return
    }

    $destinationExists = Test-Path -LiteralPath $Destination -PathType Leaf
    $outputText = $null
    if ($MergeJson) {
        $incoming = Get-Content -LiteralPath $Source -Raw | ConvertFrom-Json -AsHashtable
        if ($destinationExists) {
            $existing = Get-Content -LiteralPath $Destination -Raw | ConvertFrom-Json -AsHashtable
        }
        else {
            $existing = [ordered]@{}
        }
        $merged = Merge-SafeJsonValue -Existing $existing -Incoming $incoming
        $outputText = ConvertTo-Json -InputObject $merged -Depth 100
        if ($destinationExists) {
            $currentNormalized = ConvertTo-Json -InputObject (Get-Content -LiteralPath $Destination -Raw | ConvertFrom-Json -AsHashtable) -Depth 100 -Compress
            $mergedNormalized = ConvertTo-Json -InputObject $merged -Depth 100 -Compress
            if ($currentNormalized -eq $mergedNormalized) {
                Write-Host "Already restored: $Destination"
                return
            }
        }
    }
    elseif ($destinationExists) {
        if (Test-SensitiveText $Destination) {
            $message = "Skipped '$Destination': possible credential/authentication setting found; review and merge manually."
            $script:issues.Add($message)
            Write-Warning $message
            return
        }
        $sourceHash = (Get-FileHash -LiteralPath $Source -Algorithm SHA256).Hash
        $destinationHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
        if ($sourceHash -eq $destinationHash) {
            Write-Host "Already restored: $Destination"
            return
        }
    }

    if ($destinationExists) { Save-PreRestoreBackup -Destination $Destination -RepositoryRelativePath $RepositoryRelativePath }
    if ($DryRun) {
        Write-Host "DRY RUN: restore '$Source' to '$Destination'"
        return
    }

    $destinationParent = Split-Path -Parent $Destination
    New-Item -ItemType Directory -Force -Path $destinationParent | Out-Null
    if ($MergeJson) {
        Set-Content -LiteralPath $Destination -Value $outputText -Encoding utf8
    }
    else {
        Copy-Item -LiteralPath $Source -Destination $Destination -Force
    }
    Write-Host "Restored: $Destination"
}

$profileTarget = Join-Path (Split-Path -Parent $PROFILE) 'Microsoft.PowerShell_profile.ps1'
$starshipTarget = Join-Path $HOME '.config\starship.toml'
$nvimTargetRoot = Join-Path $env:LOCALAPPDATA 'nvim'
$glazeWmTargetRoot = Join-Path $HOME '.glzr\glazewm'
$zebarTargetRoot = Join-Path $HOME '.glzr\zebar'
$vscodeTarget = Join-Path $env:APPDATA 'Code\User\settings.json'
$terminalPackageRoot = Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState'
$terminalUnpackagedRoot = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows Terminal'
if (Test-Path -LiteralPath $terminalUnpackagedRoot) {
    $terminalTarget = Join-Path $terminalUnpackagedRoot 'settings.json'
}
else {
    $terminalTarget = Join-Path $terminalPackageRoot 'settings.json'
}

Write-RestoredFile -Source (Join-Path $repositoryRoot 'powershell\Microsoft.PowerShell_profile.ps1') -Destination $profileTarget -RepositoryRelativePath 'powershell/Microsoft.PowerShell_profile.ps1'
Write-RestoredFile -Source (Join-Path $repositoryRoot 'starship\starship.toml') -Destination $starshipTarget -RepositoryRelativePath 'starship/starship.toml'
Write-RestoredFile -Source (Join-Path $repositoryRoot 'windows-terminal\settings.json') -Destination $terminalTarget -RepositoryRelativePath 'windows-terminal/settings.json' -MergeJson
Write-RestoredFile -Source (Join-Path $repositoryRoot 'vscode\settings.json') -Destination $vscodeTarget -RepositoryRelativePath 'vscode/settings.json' -MergeJson

Write-RestoredFile -Source (Join-Path $repositoryRoot 'glazewm\config.yaml') -Destination (Join-Path $glazeWmTargetRoot 'config.yaml') -RepositoryRelativePath 'glazewm/config.yaml'
Get-ChildItem -LiteralPath (Join-Path $repositoryRoot 'glazewm\scripts') -File -Recurse | ForEach-Object {
    $relativePath = [IO.Path]::GetRelativePath((Join-Path $repositoryRoot 'glazewm\scripts'), $_.FullName)
    $destination = Join-Path (Join-Path $glazeWmTargetRoot 'scripts') $relativePath
    $repositoryRelativePath = "glazewm/scripts/$($relativePath.Replace('\', '/'))"
    Write-RestoredFile -Source $_.FullName -Destination $destination -RepositoryRelativePath $repositoryRelativePath
}

Write-RestoredFile -Source (Join-Path $repositoryRoot 'zebar\settings.json') -Destination (Join-Path $zebarTargetRoot 'settings.json') -RepositoryRelativePath 'zebar/settings.json' -MergeJson
$zebarPackSourceRoot = Join-Path $repositoryRoot 'zebar\tokyo-night'
Get-ChildItem -LiteralPath $zebarPackSourceRoot -File -Recurse | ForEach-Object {
    $relativePath = [IO.Path]::GetRelativePath($zebarPackSourceRoot, $_.FullName)
    $destination = Join-Path (Join-Path $zebarTargetRoot 'tokyo-night') $relativePath
    $repositoryRelativePath = "zebar/tokyo-night/$($relativePath.Replace('\', '/'))"
    Write-RestoredFile -Source $_.FullName -Destination $destination -RepositoryRelativePath $repositoryRelativePath
}

$nvimSourceRoot = Join-Path $repositoryRoot 'nvim'
Get-ChildItem -LiteralPath $nvimSourceRoot -File -Recurse | ForEach-Object {
    $relativePath = [IO.Path]::GetRelativePath($nvimSourceRoot, $_.FullName)
    $repositoryRelativePath = "nvim/$($relativePath.Replace('\', '/'))"
    $destination = Join-Path $nvimTargetRoot $relativePath
    Write-RestoredFile -Source $_.FullName -Destination $destination -RepositoryRelativePath $repositoryRelativePath
}

if ($backupRunDirectory -and -not $DryRun) {
    Write-Host "Pre-restore backups: $backupRunDirectory"
}
elseif ($DryRun) {
    Write-Host "Dry run complete. No files were written. Backup location if applied: $backupRunDirectory"
}

if ($issues.Count -gt 0) {
    Write-Host "`nCompleted with $($issues.Count) issue(s):" -ForegroundColor Yellow
    $issues | ForEach-Object { Write-Host " - $_" -ForegroundColor Yellow }
    exit 1
}

Write-Host 'Restore complete.'
