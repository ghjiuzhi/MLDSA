Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$RepoRoot = "E:\Project\MLDSA"
$ProjectRoot = Join-Path $RepoRoot "PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN"
$WorkBase = Join-Path $ProjectRoot "manual_xsim_4mode_alignment"
$CompareTool = Join-Path $ProjectRoot "tools\profile_compare.py"
$EnvScript = Join-Path $RepoRoot "alignment_env.ps1"

. $EnvScript
Test-AlignmentVivadoTools

function Invoke-Checked {
    param(
        [Parameter(Mandatory=$true)][string]$Name,
        [Parameter(Mandatory=$true)][string]$Tool,
        [Parameter(Mandatory=$true)][string[]]$Arguments
    )
    Write-Host "==> $Name"
    & $Tool @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "$Name failed with exit code $LASTEXITCODE"
    }
}

function Invoke-Profile {
    param([Parameter(Mandatory=$true)][ValidateSet("kem", "dsa")][string]$Profile)
    $scriptPath = Join-Path $ProjectRoot "use_${Profile}_rom_profile.ps1"
    & $scriptPath
    if ((Get-Variable -Name LASTEXITCODE -ErrorAction SilentlyContinue) -and $LASTEXITCODE -ne 0) {
        throw "ROM profile switch failed: $Profile"
    }
}

function Copy-ProfileMifToWork {
    param(
        [Parameter(Mandatory=$true)][ValidateSet("kem", "dsa")][string]$Profile,
        [Parameter(Mandatory=$true)][string]$Work
    )
    $src = Join-Path $ProjectRoot "profiles\$Profile\rom_tw_INTT_NTT.mif"
    Copy-Item -LiteralPath $src -Destination (Join-Path $Work "rom_tw_INTT_NTT.mif") -Force
}

function Clear-XsimState {
    param([Parameter(Mandatory=$true)][string]$Work)
    Push-Location $Work
    try {
        Remove-Item -Recurse -Force -ErrorAction SilentlyContinue xsim.dir
        Remove-Item -Force -ErrorAction SilentlyContinue *.jou, *.pb, *.wdb
    } finally {
        Pop-Location
    }
}

$CommonLibs = @(
    "-L", "xil_defaultlib",
    "-L", "blk_mem_gen_v8_4_4",
    "-L", "blk_mem_gen_v8_4_7",
    "-L", "c_addsub_v12_0_16",
    "-L", "c_addsub_v12_0_17",
    "-L", "xbip_utils_v3_0_11",
    "-L", "xbip_utils_v3_0_14",
    "-L", "xbip_pipe_v3_0_7",
    "-L", "xbip_pipe_v3_0_10",
    "-L", "xbip_bram18k_v3_0_4",
    "-L", "xbip_bram18k_v3_0_7",
    "-L", "xbip_dsp48_wrapper_v3_0_4",
    "-L", "xbip_dsp48_addsub_v3_0_7",
    "-L", "xbip_addsub_v3_0_8",
    "-L", "c_reg_fd_v12_0_8",
    "-L", "fifo_generator_v13_2_5",
    "-L", "mult_gen_v12_0_16",
    "-L", "mult_gen_v12_0_18",
    "-L", "unisims_ver",
    "-L", "unimacro_ver",
    "-L", "secureip"
)

function Invoke-XsimMode {
    param(
        [Parameter(Mandatory=$true)][string]$ModeName,
        [Parameter(Mandatory=$true)][ValidateSet("kem", "dsa")][string]$Profile,
        [Parameter(Mandatory=$true)][string]$WorkSubdir,
        [Parameter(Mandatory=$true)][string]$VhdlPrj,
        [Parameter(Mandatory=$true)][string]$VlogPrj,
        [Parameter(Mandatory=$true)][string]$Snapshot,
        [Parameter(Mandatory=$true)][string[]]$ElabTops,
        [string]$RunTcl = "",
        [switch]$UseRunAll
    )
    $work = Join-Path $WorkBase $WorkSubdir
    Invoke-Profile $Profile
    Copy-ProfileMifToWork $Profile $work
    Clear-XsimState $work
    Push-Location $work
    try {
        Invoke-Checked "$ModeName xvhdl" $script:XVHDL @("-log", "xvhdl_$ModeName.log", "-prj", $VhdlPrj)
        Invoke-Checked "$ModeName xvlog" $script:XVLOG @("--incr", "--relax", "-log", "xvlog_$ModeName.log", "-prj", $VlogPrj)
        $xelabArgs = @("--incr", "--debug", "typical", "--relax", "--mt", "2") + $CommonLibs + @("--snapshot", $Snapshot) + $ElabTops + @("-log", "elaborate_$ModeName.log")
        Invoke-Checked "$ModeName xelab" $script:XELAB $xelabArgs
        if ($RunTcl -ne "") {
            Invoke-Checked "$ModeName xsim" $script:XSIM @($Snapshot, "-log", "simulate_$ModeName.log", "-tclbatch", $RunTcl)
        } else {
            Invoke-Checked "$ModeName xsim" $script:XSIM @($Snapshot, "-log", "simulate_$ModeName.log", "-R")
        }
    } finally {
        Pop-Location
    }
}

function New-DsaBankRefMem {
    $work = Join-Path $WorkBase "dsa_ntt"
    $coeDir = Join-Path $RepoRoot "ML_KAD_NTT_vvv\project_1\scr\coe\DSA"
    for ($bank = 0; $bank -lt 4; $bank++) {
        $coePath = Join-Path $coeDir "DSA_Bank_group_$bank.coe"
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
}

function Invoke-Compare {
    param([Parameter(Mandatory=$true)][string]$Action)
    Invoke-Checked "compare $Action" "python" @($CompareTool, $Action)
}

Write-Host "Profile alignment workbase: $WorkBase"

Invoke-Profile "kem"
Invoke-Compare "prepare-kem-intt"

Invoke-XsimMode `
    -ModeName "kem_ntt" `
    -Profile "kem" `
    -WorkSubdir "kem_ntt" `
    -VhdlPrj "tb_KAD_NTT_Ctrl_compare_vhdl_abs.prj" `
    -VlogPrj "tb_KAD_NTT_Ctrl_compare_vlog_abs.prj" `
    -Snapshot "tb_KAD_NTT_Ctrl_compare_behav" `
    -ElabTops @("xil_defaultlib.tb_KAD_NTT_Ctrl_compare", "xil_defaultlib.glbl") `
    -RunTcl "run_all.tcl"
Invoke-Compare "kem-ntt"

Invoke-XsimMode `
    -ModeName "kem_intt" `
    -Profile "kem" `
    -WorkSubdir "kem_intt" `
    -VhdlPrj "tb_KAD_NTT_Ctrl_compare_vhdl_abs.prj" `
    -VlogPrj "tb_KAD_NTT_Ctrl_compare_coe_input_vlog_abs.prj" `
    -Snapshot "tb_KAD_NTT_Ctrl_compare_coe_input_behav" `
    -ElabTops @("xil_defaultlib.tb_KAD_NTT_Ctrl_compare_coe_input", "xil_defaultlib.glbl") `
    -RunTcl "run_all.tcl"
Invoke-Compare "kem-intt"

Invoke-Profile "dsa"
New-DsaBankRefMem

Invoke-XsimMode `
    -ModeName "dsa_ntt" `
    -Profile "dsa" `
    -WorkSubdir "dsa_ntt" `
    -VhdlPrj "dsa_ntt_vhdl_abs.prj" `
    -VlogPrj "dsa_ntt_vlog_abs.prj" `
    -Snapshot "tb_dsa_ntt_alignment_behav" `
    -ElabTops @("xil_defaultlib.tb_dsa_ntt_alignment", "xil_defaultlib.glbl")

Invoke-XsimMode `
    -ModeName "dsa_ntt_bank_ref" `
    -Profile "dsa" `
    -WorkSubdir "dsa_ntt" `
    -VhdlPrj "dsa_ntt_vhdl_abs.prj" `
    -VlogPrj "dsa_ntt_vlog_abs.prj" `
    -Snapshot "tb_dsa_ntt_bank_ref_behav" `
    -ElabTops @("xil_defaultlib.tb_dsa_ntt_bank_ref", "xil_defaultlib.glbl")
Invoke-Compare "dsa-ntt"

Invoke-XsimMode `
    -ModeName "dsa_intt" `
    -Profile "dsa" `
    -WorkSubdir "dsa_intt" `
    -VhdlPrj "tb_KAD_NTT_Ctrl_compare_vhdl_abs.prj" `
    -VlogPrj "tb_KAD_NTT_Ctrl_compare_vlog_abs.prj" `
    -Snapshot "tb_KAD_NTT_Ctrl_compare_behav" `
    -ElabTops @("xil_defaultlib.tb_KAD_NTT_Ctrl_compare", "xil_defaultlib.glbl") `
    -RunTcl "run_all.tcl"
Invoke-Compare "dsa-intt"

Invoke-Compare "overall"
