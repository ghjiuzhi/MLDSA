Set-StrictMode -Version Latest

$script:VIVADO_ROOT = 'C:\Programs\Xilinx2023\Vivado\2023.2'
$script:VIVADO_BIN = Join-Path $script:VIVADO_ROOT 'bin'
$script:VIVADO_SETTINGS_BAT = Join-Path $script:VIVADO_ROOT 'settings64.bat'

$script:XVHDL = Join-Path $script:VIVADO_BIN 'xvhdl.bat'
$script:XVLOG = Join-Path $script:VIVADO_BIN 'xvlog.bat'
$script:XELAB = Join-Path $script:VIVADO_BIN 'xelab.bat'
$script:XSIM  = Join-Path $script:VIVADO_BIN 'xsim.bat'

function Test-AlignmentVivadoTools {
    $tools = @($script:XVHDL, $script:XVLOG, $script:XELAB, $script:XSIM)
    foreach ($tool in $tools) {
        if (-not (Test-Path -LiteralPath $tool)) {
            throw "Vivado tool not found: $tool. Check VIVADO_ROOT in alignment_env.ps1."
        }
    }
}
