[CmdletBinding()]
param(
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
$manifestPath = Join-Path $PSScriptRoot 'manifest.json'
$manifest = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json
$failures = [System.Collections.Generic.List[string]]::new()
$wingetCommand = Get-Command winget -ErrorAction SilentlyContinue | Select-Object -First 1

function Update-SessionPath {
    $paths = [System.Collections.Generic.List[string]]::new()
    $paths.AddRange([string[]]@($env:PATH -split ';'))
    foreach ($scope in @('User', 'Machine')) {
        $registeredPath = [Environment]::GetEnvironmentVariable('Path', $scope)
        if ($registeredPath) { $paths.AddRange([string[]]@($registeredPath -split ';')) }
    }

    $seen = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    $refreshed = [System.Collections.Generic.List[string]]::new()
    foreach ($entry in $paths) {
        $expanded = [Environment]::ExpandEnvironmentVariables($entry.Trim())
        if ($expanded -and $seen.Add($expanded)) { $refreshed.Add($expanded) }
    }
    $env:PATH = $refreshed -join ';'
}

function Get-AvailableCommand {
    param([Parameter(Mandatory)][string]$Name)

    $command = Get-Command $Name -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($command -and $Name -eq 'rg' -and $command.Source -match '[\\/]agent-host[\\/]sdk-cache[\\/]') {
        return $null
    }
    return $command
}

function Test-WingetPackageInstalled {
    param([Parameter(Mandatory)][string]$PackageId)

    if (-not $wingetCommand) { return $false }
    $output = @(& $wingetCommand.Source list --id $PackageId --exact --accept-source-agreements --disable-interactivity 2>$null)
    return [bool]($output | Where-Object { $_ -match [regex]::Escape($PackageId) })
}

function Test-FontInstalled {
    param([Parameter(Mandatory)][string]$Pattern)

    foreach ($directory in @(
        (Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'),
        (Join-Path $env:WINDIR 'Fonts')
    )) {
        if (Test-Path -LiteralPath $directory) {
            if (Get-ChildItem -LiteralPath $directory -File -ErrorAction SilentlyContinue |
                Where-Object Name -Like $Pattern | Select-Object -First 1) { return $true }
        }
    }
    return $false
}

function Get-CodeCommand {
    $command = Get-AvailableCommand -Name 'code'
    if ($command) { return $command }
    $candidate = Join-Path $env:LOCALAPPDATA 'Programs\Microsoft VS Code\bin\code.cmd'
    if (Test-Path -LiteralPath $candidate) { return Get-Item -LiteralPath $candidate }
    return $null
}

function Install-WingetDependency {
    param([Parameter(Mandatory)]$Dependency)

    if (-not $wingetCommand) {
        $message = "$($Dependency.name): Winget is unavailable; install '$($Dependency.winget_id)' manually or install App Installer."
        $failures.Add($message)
        Write-Warning $message
        return $false
    }

    if ($DryRun) {
        Write-Host "DRY RUN: winget install --id $($Dependency.winget_id) --exact --silent --accept-package-agreements --accept-source-agreements"
        return $false
    }

    Write-Host "Installing $($Dependency.name) ($($Dependency.winget_id)) with Winget..."
    & $wingetCommand.Source install --id $Dependency.winget_id --exact --silent --accept-package-agreements --accept-source-agreements --disable-interactivity
    if ($LASTEXITCODE -ne 0) {
        $message = "$($Dependency.name) installation failed with Winget exit code $LASTEXITCODE."
        $failures.Add($message)
        Write-Warning $message
        return $false
    }

    Update-SessionPath
    return $true
}

foreach ($dependency in $manifest.tools) {
    switch ($dependency.install_type) {
        'winget' {
            if (Get-AvailableCommand -Name $dependency.command) {
                Write-Host "Already available: $($dependency.name)"
            }
            elseif (Test-WingetPackageInstalled -PackageId $dependency.winget_id) {
                Write-Host "Already installed via Winget: $($dependency.name) (PATH command check did not qualify)"
            }
            else {
                [void](Install-WingetDependency -Dependency $dependency)
            }
        }
        'font' {
            if (Test-FontInstalled -Pattern $dependency.font_file_pattern) {
                Write-Host "Already available: $($dependency.name)"
            }
            elseif (Test-WingetPackageInstalled -PackageId $dependency.winget_id) {
                Write-Host "Already installed via Winget: $($dependency.name)"
            }
            else {
                [void](Install-WingetDependency -Dependency $dependency)
            }
        }
        'module' {
            $installedModule = Get-Module -ListAvailable -Name $dependency.module_name | Select-Object -First 1
            if ($installedModule) {
                Write-Host "Already available: PowerShell module $($dependency.module_name) ($($installedModule.Version))"
            }
            elseif ($DryRun) {
                Write-Host "DRY RUN: Install-Module -Name $($dependency.module_name) -Scope CurrentUser -Repository PSGallery -Force -Confirm:`$false"
            }
            else {
                try {
                    Install-Module -Name $dependency.module_name -Scope CurrentUser -Repository PSGallery -Force -Confirm:$false -ErrorAction Stop
                    Write-Host "Installed PowerShell module $($dependency.module_name)."
                }
                catch {
                    $message = "PowerShell module $($dependency.module_name) installation failed: $($_.Exception.Message)"
                    $failures.Add($message)
                    Write-Warning $message
                }
            }
        }
        'vscode_extension' {
            $codeCommand = Get-CodeCommand
            if (-not $codeCommand) {
                $message = "Cannot check/install VS Code extension $($dependency.extension_id): the 'code' command is unavailable."
                if ($DryRun) { Write-Warning "DRY RUN: $message It can be installed after VS Code is available." }
                else { $failures.Add($message); Write-Warning $message }
                continue
            }

            $extensions = @(& $codeCommand.Source --list-extensions 2>$null)
            if ($extensions | Where-Object { $_ -ieq $dependency.extension_id }) {
                Write-Host "Already available: VS Code extension $($dependency.extension_id)"
            }
            elseif ($DryRun) {
                Write-Host "DRY RUN: code --install-extension $($dependency.extension_id)"
            }
            else {
                & $codeCommand.Source --install-extension $dependency.extension_id
                if ($LASTEXITCODE -ne 0) {
                    $message = "VS Code extension $($dependency.extension_id) installation failed with exit code $LASTEXITCODE."
                    $failures.Add($message)
                    Write-Warning $message
                }
            }
        }
        default {
            $message = "Unknown install_type '$($dependency.install_type)' for manifest entry '$($dependency.name)'."
            $failures.Add($message)
            Write-Warning $message
        }
    }
}

if ($failures.Count -gt 0) {
    Write-Host "`nCompleted with $($failures.Count) issue(s):" -ForegroundColor Yellow
    $failures | ForEach-Object { Write-Host " - $_" -ForegroundColor Yellow }
    exit 1
}

if ($DryRun) {
    Write-Host 'Install plan complete. No software or modules were installed.'
}
else {
    Write-Host 'All automatic install steps completed or were already satisfied.'
}
