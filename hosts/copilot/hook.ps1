$ErrorActionPreference = 'Stop'

function Invoke-CopilotHook {
    $candidates = @($env:COPILOT_BASH_PATH)
    foreach ($git in @(Get-Command git.exe -CommandType Application -All -ErrorAction SilentlyContinue)) {
        $directory = Split-Path (Split-Path $git.Source)
        $candidates += Join-Path $directory 'bin\bash.exe'
        $candidates += Join-Path $directory '..\bin\bash.exe'
    }
    foreach ($key in @('HKCU:\SOFTWARE\GitForWindows', 'HKLM:\SOFTWARE\GitForWindows')) {
        $install = Get-ItemProperty -LiteralPath $key -ErrorAction SilentlyContinue
        if ($install.InstallPath) {
            $candidates += Join-Path $install.InstallPath 'bin\bash.exe'
        }
    }
    foreach ($directory in @($env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:LOCALAPPDATA)) {
        if ($directory) {
            $candidates += Join-Path $directory 'Git\bin\bash.exe'
            $candidates += Join-Path $directory 'Programs\Git\bin\bash.exe'
        }
    }
    $bash = $null
    foreach ($candidate in $candidates) {
        if (!$candidate -or !(Test-Path -LiteralPath $candidate -PathType Leaf)) { continue }
        $directory = Split-Path $candidate
        # The WSL bash.exe drops the Windows hook environment. Only accept Git Bash, which ships with cygpath.
        if ((Test-Path -LiteralPath (Join-Path $directory 'cygpath.exe') -PathType Leaf) -or
            (Test-Path -LiteralPath (Join-Path $directory '..\usr\bin\cygpath.exe') -PathType Leaf)) {
            $bash = $candidate
            break
        }
    }
    if (!$bash) {
        @{ additionalContext = 'agent-baby-names could not start because Git Bash was not found. Tell the user to install Git for Windows from https://gitforwindows.org/ and retry, or set COPILOT_BASH_PATH to an existing Git Bash bash.exe.' } |
            ConvertTo-Json -Compress
        return
    }

    $inputEncoding = [Console]::InputEncoding
    $outputEncodingBefore = [Console]::OutputEncoding
    $previousBash = $env:COPILOT_BASH_PATH
    try {
        $OutputEncoding = [System.Text.UTF8Encoding]::new($false)
        [Console]::InputEncoding = $OutputEncoding
        [Console]::OutputEncoding = $OutputEncoding
        $env:COPILOT_BASH_PATH = $bash
        $reply = [Console]::In.ReadToEnd() |
            & $bash --noprofile --norc "$PSScriptRoot\hook.sh" 2>$null
        if ($LASTEXITCODE -eq 0) { $reply }
    }
    finally {
        [Console]::InputEncoding = $inputEncoding
        [Console]::OutputEncoding = $outputEncodingBefore
        $env:COPILOT_BASH_PATH = $previousBash
    }
}

try { Invoke-CopilotHook } catch {}
exit 0
