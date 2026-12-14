$ErrorActionPreference = 'Stop'

function Invoke-Glaze {
    $result = glazewm @args | ConvertFrom-Json

    if ($LASTEXITCODE -ne 0 -or -not $result.success) {
        throw "GlazeWM command failed: $args $($result.error)"
    }

    return $result.data
}

# Locate Messenger dynamically.
$messenger = (Invoke-Glaze query windows).windows |
    Where-Object { $_.processName -eq 'fMess-windows-portable' } |
    Select-Object -First 1

if (-not $messenger) {
    $messengerExecutable = Join-Path $env:USERPROFILE 'Downloads\fMess-windows-portable.exe'
    if (-not (Test-Path -LiteralPath $messengerExecutable -PathType Leaf)) {
        throw "Messenger executable not found: $messengerExecutable"
    }
    Start-Process -FilePath $messengerExecutable
    return
}

# If Messenger is focused, hide it.
if ($messenger.hasFocus) {
    Invoke-Glaze command --id $messenger.id set-minimized | Out-Null
    return
}

# Identify the currently focused workspace.
$workspace = (Invoke-Glaze query workspaces).workspaces |
    Where-Object { $_.hasFocus } |
    Select-Object -First 1

if (-not $workspace) {
    throw 'Unable to identify focused workspace.'
}

# Bring Messenger to the current workspace.
if ($messenger.parentId -ne $workspace.id) {
    Invoke-Glaze command --id $messenger.id move --workspace $workspace.name | Out-Null
}

# Restore its floating state.
Invoke-Glaze command --id $messenger.id set-floating --centered=true --shown-on-top=true --width 70% --height 75% | Out-Null

# Center it on the current monitor.
Invoke-Glaze command --id $messenger.id position --centered | Out-Null

# Give Messenger keyboard focus.
Invoke-Glaze command focus --container-id $messenger.id | Out-Null
