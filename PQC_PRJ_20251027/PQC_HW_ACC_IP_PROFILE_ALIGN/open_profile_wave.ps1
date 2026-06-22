param(
    [Parameter(Mandatory=$true)]
    [ValidateSet("kem_ntt", "kem_intt", "dsa_ntt", "dsa_intt")]
    [string]$Mode,

    [string]$RunTime = "10 us",

    [ValidateSet("compact", "full")]
    [string]$Detail = "compact",

    [switch]$RebuildSnapshots
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$RepoRoot = "E:\Project\MLDSA"
$ProjectRoot = Join-Path $RepoRoot "PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN"
$WorkBase = Join-Path $ProjectRoot "manual_xsim_4mode_alignment"
$WaveTcl = Join-Path $ProjectRoot "tools\profile_wave_setup.tcl"
$WaveTclForTcl = $WaveTcl -replace "\\", "/"

. (Join-Path $RepoRoot "alignment_env.ps1")
Test-AlignmentVivadoTools

$config = @{
    kem_ntt  = @{ Profile = "kem"; Work = "kem_ntt";  Snapshot = "tb_KAD_NTT_Ctrl_compare_behav" }
    kem_intt = @{ Profile = "kem"; Work = "kem_intt"; Snapshot = "tb_KAD_NTT_Ctrl_compare_coe_input_behav" }
    dsa_ntt  = @{ Profile = "dsa"; Work = "dsa_ntt";  Snapshot = "tb_dsa_ntt_alignment_behav" }
    dsa_intt = @{ Profile = "dsa"; Work = "dsa_intt"; Snapshot = "tb_KAD_NTT_Ctrl_compare_behav" }
}

$profile = $config[$Mode].Profile
$work = Join-Path $WorkBase $config[$Mode].Work
$snapshot = $config[$Mode].Snapshot

if ($RebuildSnapshots) {
    & (Join-Path $WorkBase "run_profile_alignment.ps1")
    if ($LASTEXITCODE -ne 0) {
        throw "Profile alignment rebuild failed with exit code $LASTEXITCODE"
    }
}

& (Join-Path $ProjectRoot "use_${profile}_rom_profile.ps1")
Copy-Item -LiteralPath (Join-Path $ProjectRoot "profiles\$profile\rom_tw_INTT_NTT.mif") -Destination (Join-Path $work "rom_tw_INTT_NTT.mif") -Force

if (-not (Test-Path -LiteralPath (Join-Path $work "xsim.dir\$snapshot"))) {
    throw "Snapshot not found for $Mode. Run manual_xsim_4mode_alignment\run_profile_alignment.ps1 first."
}

$env:KAD_WAVE_MODE = $Mode
$env:KAD_WAVE_PROFILE = $profile
$env:KAD_WAVE_RUNTIME = $RunTime
$env:KAD_WAVE_DETAIL = $Detail

Push-Location $work
try {
    & $script:XSIM $snapshot -gui -tclbatch $WaveTclForTcl
} finally {
    Pop-Location
    Remove-Item Env:\KAD_WAVE_MODE -ErrorAction SilentlyContinue
    Remove-Item Env:\KAD_WAVE_PROFILE -ErrorAction SilentlyContinue
    Remove-Item Env:\KAD_WAVE_RUNTIME -ErrorAction SilentlyContinue
    Remove-Item Env:\KAD_WAVE_DETAIL -ErrorAction SilentlyContinue
}
