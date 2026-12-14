Invoke-Expression (&starship init powershell)

# Neovim / Tree-Sitter
$env:CC = "gcc"

# PSReadLine
Set-PSReadLineOption -EditMode Windows
Set-PSReadLineOption -PredictionSource History
Set-PSReadLineOption -PredictionViewStyle InlineView

Set-PSReadLineKeyHandler -Chord Tab -Function MenuComplete
Set-PSReadLineKeyHandler -Chord RightArrow -Function ForwardChar


# Zoxide
Invoke-Expression (& { (zoxide init powershell | Out-String) })

# PSFzf
Import-Module PSFzf

Set-PsFzfOption -PSReadlineChordProvider 'Ctrl+t' -PSReadlineChordReverseHistory 'Ctrl+r'

# Eza
Remove-Item Alias:ls -ErrorAction SilentlyContinue

function ls { eza --icons @args }
function ll { eza -lh --icons --git @args }
function la { eza -lah --icons --git @args }
function tree { eza --tree --icons --level=3 @args }

# Lazygit
Set-Alias lg lazygit

# Default Editor 
$env:EDITOR = "nvim"
$env:VISUAL = "nvim"

# Yazi 
$gitCommand = Get-Command git -ErrorAction SilentlyContinue | Select-Object -First 1
if ($gitCommand) {
    $gitRoot = Split-Path (Split-Path $gitCommand.Source -Parent) -Parent
    $yaziFileOne = Join-Path $gitRoot 'usr\bin\file.exe'
    if (Test-Path -LiteralPath $yaziFileOne) {
        $env:YAZI_FILE_ONE = $yaziFileOne
    }
}
