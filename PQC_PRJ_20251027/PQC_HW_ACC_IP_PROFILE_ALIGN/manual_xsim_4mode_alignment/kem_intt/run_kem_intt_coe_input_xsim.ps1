Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$root = "E:\Project\MLDSA"
$envScript = Join-Path $root "alignment_env.ps1"
if (-not (Test-Path -LiteralPath $envScript)) {
  throw "Required Vivado environment script not found: $envScript"
}
. $envScript
Test-AlignmentVivadoTools

$work = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $work

$mifSource = Join-Path $root "PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN\PQC_HW_ACC_IP.ip_user_files\mem_init_files\rom_tw_INTT_NTT.mif"
if (-not (Test-Path -LiteralPath $mifSource)) {
  throw "Required simulation init file not found: $mifSource"
}
Copy-Item -LiteralPath $mifSource -Destination (Join-Path $work "rom_tw_INTT_NTT.mif") -Force

Remove-Item -Force -ErrorAction SilentlyContinue `
  kem_intt_coe_input_read_banks.txt, kem_intt_coe_input_compute_banks.txt, kem_intt_coe_input_s4_entry_banks.txt, `
  kem_intt_coe_input_out.txt, kem_intt_coe_input_debug_trace.txt, kem_intt_coe_input_bank_write_map.csv, `
  kem_intt_coe_input_bank_readout_map.csv, xvhdl_kem_intt_coe_input.log, xvlog_kem_intt_coe_input.log, `
  elaborate_kem_intt_coe_input.log, simulate_kem_intt_coe_input.log

$xvhdl = $script:XVHDL
$xvlog = $script:XVLOG
$xelab = $script:XELAB
$xsim = $script:XSIM

function Invoke-VivadoTool {
  param(
    [Parameter(Mandatory=$true)][string]$Tool,
    [Parameter(ValueFromRemainingArguments=$true)][string[]]$ToolArgs
  )
  & $Tool @ToolArgs
  if ($LASTEXITCODE -ne 0) {
    throw "Vivado tool failed with exit code ${LASTEXITCODE}: $Tool"
  }
}

Invoke-VivadoTool $xvhdl -log xvhdl_kem_intt_coe_input.log -prj tb_KAD_NTT_Ctrl_compare_vhdl_abs.prj
Invoke-VivadoTool $xvlog -log xvlog_kem_intt_coe_input.log -prj tb_KAD_NTT_Ctrl_compare_coe_input_vlog_abs.prj
Invoke-VivadoTool $xelab -log elaborate_kem_intt_coe_input.log -wto 7f5d0f78a0924b6bb1c6e613ed3351af --debug typical --relax --mt 2 `
  -L xil_defaultlib -L blk_mem_gen_v8_4_7 -L c_addsub_v12_0_16 -L xbip_utils_v3_0_11 `
  -L xbip_pipe_v3_0_7 -L xbip_bram18k_v3_0_7 -L mult_gen_v12_0_18 -L unisims_ver `
  -L unimacro_ver -L secureip --snapshot tb_KAD_NTT_Ctrl_compare_coe_input_behav xil_defaultlib.tb_KAD_NTT_Ctrl_compare_coe_input xil_defaultlib.glbl
Invoke-VivadoTool $xsim tb_KAD_NTT_Ctrl_compare_coe_input_behav -log simulate_kem_intt_coe_input.log -tclbatch run_all.tcl

$requiredOutputs = @("kem_intt_coe_input_read_banks.txt", "kem_intt_coe_input_compute_banks.txt", "kem_intt_coe_input_out.txt")
foreach ($name in $requiredOutputs) {
  if (-not (Test-Path -LiteralPath (Join-Path $work $name))) {
    throw "Simulation completed but required output is missing: $name"
  }
}

