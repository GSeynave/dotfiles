$ErrorActionPreference = 'Stop'

function Invoke-Glaze {
    $result = glazewm @args | ConvertFrom-Json

    if ($LASTEXITCODE -ne 0 -or -not $result.success) {
        throw "GlazeWM command failed: $args $($result.error)"
    }

    return $result.data
}

# Locate ChatGPT dynamically.
$chatgpt = (Invoke-Glaze query windows).windows |
    Where-Object { $_.processName -eq 'ChatGPT' } |
    Select-Object -First 1

# Launch ChatGPT if it isn't running.
if (-not $chatgpt) {
    Start-Process explorer.exe 'shell:AppsFolder\OpenAI.Codex_2p2nqsd0c76g0!App'
    return
}

# If ChatGPT is focused, hide it.
if ($chatgpt.hasFocus) {
    Invoke-Glaze command --id $chatgpt.id set-minimized | Out-Null
    return
}

# Identify the currently focused workspace.
$workspace = (Invoke-Glaze query workspaces).workspaces |
    Where-Object { $_.hasFocus } |
    Select-Object -First 1

if (-not $workspace) {
    throw 'Unable to identify focused workspace.'
}

# Bring ChatGPT to the current workspace.
if ($chatgpt.parentId -ne $workspace.id) {
    Invoke-Glaze command --id $chatgpt.id move --workspace $workspace.name | Out-Null
}

# Restore its floating state.
Invoke-Glaze command --id $chatgpt.id set-floating --centered=true --shown-on-top=true --width 70% --height 75% | Out-Null

# Center it on the current monitor.
Invoke-Glaze command --id $chatgpt.id position --centered | Out-Null

# Give ChatGPT keyboard focus.
Invoke-Glaze command focus --container-id $chatgpt.id | Out-Null
