$ErrorActionPreference = "Stop"

$work = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $work

$root = (Resolve-Path (Join-Path $work "..\..\..")).Path
$envScript = Join-Path $root "alignment_env.ps1"
if (-not (Test-Path -LiteralPath $envScript)) {
    throw "Required Vivado environment script not found: $envScript"
}
. $envScript
Test-AlignmentVivadoTools

$coeDir = Join-Path $root "ML_KAD_NTT_vvv\project_1\scr\coe\DSA"
for ($bank = 0; $bank -lt 4; $bank++) {
    $coePath = Join-Path $coeDir "DSA_Bank_group_$bank.coe"
    if (-not (Test-Path -LiteralPath $coePath)) {
        throw "Missing DSA bank COE: $coePath"
    }
    $text = Get-Content -LiteralPath $coePath -Raw
    $body = ($text -split "memory_initialization_vector", 2)[1]
    $values = [regex]::Matches($body, "-?\d+") | ForEach-Object { [int64]$_.Value }
    if ($values.Count -gt 0 -and $values[0] -eq 10) {
        $values = $values | Select-Object -Skip 1
    }
    if ($values.Count -ne 64) {
        throw "Expected 64 entries in $coePath, found $($values.Count)"
    }
    $memPath = Join-Path $work "dsa_bank_ref_init_$bank.mem"
    $values | ForEach-Object { "{0:x6}" -f ($_ -band 0x7fffff) } | Set-Content -LiteralPath $memPath -Encoding ascii
}

& $script:XVLOG --incr --relax -prj dsa_ntt_vlog_abs.prj 2>&1 | Tee-Object -FilePath dsa_ntt_bank_ref_xvlog.log
& $script:XVHDL --incr --relax -prj dsa_ntt_vhdl_abs.prj 2>&1 | Tee-Object -FilePath dsa_ntt_bank_ref_xvhdl.log
& $script:XELAB --incr --debug typical --relax --mt 2 -L xil_defaultlib -L xbip_utils_v3_0_14 -L c_reg_fd_v12_0_8 -L xbip_dsp48_wrapper_v3_0_4 -L xbip_pipe_v3_0_10 -L xbip_dsp48_addsub_v3_0_7 -L xbip_addsub_v3_0_8 -L c_addsub_v12_0_17 -L blk_mem_gen_v8_4_4 -L blk_mem_gen_v8_4_7 -L fifo_generator_v13_2_5 -L xbip_bram18k_v3_0_4 -L mult_gen_v12_0_16 -L secureip --snapshot tb_dsa_ntt_bank_ref_behav xil_defaultlib.tb_dsa_ntt_bank_ref xil_defaultlib.glbl 2>&1 | Tee-Object -FilePath dsa_ntt_bank_ref_elaborate.log
& $script:XSIM tb_dsa_ntt_bank_ref_behav -R 2>&1 | Tee-Object -FilePath dsa_ntt_bank_ref_simulate.log

