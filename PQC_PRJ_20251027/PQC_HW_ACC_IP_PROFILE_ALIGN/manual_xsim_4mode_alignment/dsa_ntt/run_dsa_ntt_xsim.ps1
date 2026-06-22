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

& $script:XVLOG --incr --relax -prj dsa_ntt_vlog_abs.prj 2>&1 | Tee-Object -FilePath dsa_ntt_xvlog.log
& $script:XVHDL --incr --relax -prj dsa_ntt_vhdl_abs.prj 2>&1 | Tee-Object -FilePath dsa_ntt_xvhdl.log
& $script:XELAB --incr --debug typical --relax --mt 2 -L xil_defaultlib -L xbip_utils_v3_0_14 -L c_reg_fd_v12_0_8 -L xbip_dsp48_wrapper_v3_0_4 -L xbip_pipe_v3_0_10 -L xbip_dsp48_addsub_v3_0_7 -L xbip_addsub_v3_0_8 -L c_addsub_v12_0_17 -L blk_mem_gen_v8_4_4 -L blk_mem_gen_v8_4_7 -L fifo_generator_v13_2_5 -L xbip_bram18k_v3_0_4 -L mult_gen_v12_0_16 -L secureip --snapshot tb_dsa_ntt_alignment_behav xil_defaultlib.tb_dsa_ntt_alignment xil_defaultlib.glbl 2>&1 | Tee-Object -FilePath dsa_ntt_elaborate.log
& $script:XSIM tb_dsa_ntt_alignment_behav -R 2>&1 | Tee-Object -FilePath dsa_ntt_simulate.log

