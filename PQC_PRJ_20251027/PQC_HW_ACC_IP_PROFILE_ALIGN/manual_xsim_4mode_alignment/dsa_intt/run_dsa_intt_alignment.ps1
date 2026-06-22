$ErrorActionPreference = "Stop"
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $here
$root = (Resolve-Path (Join-Path $here "..\..\..")).Path
$envScript = Join-Path $root "alignment_env.ps1"
if (-not (Test-Path -LiteralPath $envScript)) {
    throw "Required Vivado environment script not found: $envScript"
}
. $envScript
Test-AlignmentVivadoTools

function Invoke-Checked {
    param(
        [Parameter(Mandatory=$true)][string]$Name,
        [Parameter(Mandatory=$true)][string]$Tool,
        [Parameter(Mandatory=$true)][string[]]$Arguments
    )
    & $Tool @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "$Name failed with exit code $LASTEXITCODE"
    }
}

Remove-Item -LiteralPath .\dsa_intt_reference_output.txt -ErrorAction SilentlyContinue

& python .\prepare_dsa_intt_rom.py
if ($LASTEXITCODE -ne 0) {
    throw "DSA INTT ROM preparation failed with exit code $LASTEXITCODE"
}

$commonLibs = @(
    "-L", "xil_defaultlib",
    "-L", "xbip_utils_v3_0_14",
    "-L", "c_reg_fd_v12_0_8",
    "-L", "xbip_dsp48_wrapper_v3_0_4",
    "-L", "xbip_pipe_v3_0_10",
    "-L", "xbip_dsp48_addsub_v3_0_7",
    "-L", "xbip_addsub_v3_0_8",
    "-L", "c_addsub_v12_0_17",
    "-L", "blk_mem_gen_v8_4_4",
    "-L", "blk_mem_gen_v8_4_7",
    "-L", "fifo_generator_v13_2_5",
    "-L", "xbip_bram18k_v3_0_4",
    "-L", "mult_gen_v12_0_16",
    "-L", "secureip"
)

Invoke-Checked "xvhdl" $script:XVHDL @("--incr", "--relax", "-log", "xvhdl_dsa_intt.log", "-prj", "tb_KAD_NTT_Ctrl_compare_vhdl_abs.prj")
Invoke-Checked "xvlog" $script:XVLOG @("--incr", "--relax", "-log", "xvlog_dsa_intt.log", "-prj", "tb_KAD_NTT_Ctrl_compare_vlog_abs.prj")
$xelabArgs = @(
    "--incr", "--debug", "typical", "--relax", "--mt", "2"
) + $commonLibs + @(
    "--snapshot", "tb_KAD_NTT_Ctrl_compare_behav",
    "xil_defaultlib.tb_KAD_NTT_Ctrl_compare",
    "xil_defaultlib.glbl",
    "-log", "elaborate_dsa_intt.log"
)
Invoke-Checked "xelab" $script:XELAB $xelabArgs
Invoke-Checked "xsim" $script:XSIM @("tb_KAD_NTT_Ctrl_compare_behav", "-log", "simulate_dsa_intt.log", "-tclbatch", "run_all.tcl")

& python .\dsa_intt_alignment.py
if ($LASTEXITCODE -ne 0) {
    throw "comparison failed with exit code $LASTEXITCODE"
}

