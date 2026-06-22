Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$RepoRoot = "E:\Project\MLDSA"
$ProjectRoot = Join-Path $RepoRoot "PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN"
$Vivado = "C:\Programs\Xilinx2023\Vivado\2023.2\bin\vivado.bat"
$Tcl = Join-Path $ProjectRoot "tools\run_profile_synthesis_check.tcl"
$Xpr = Join-Path $ProjectRoot "PQC_HW_ACC_IP.xpr"
$OutDir = Join-Path $RepoRoot "simulation_artifacts\pqc1027_bank_maps\profile_alignment\synthesis"
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

foreach ($profile in @("kem", "dsa")) {
    & (Join-Path $ProjectRoot "use_${profile}_rom_profile.ps1")
    $outCsv = Join-Path $OutDir "${profile}_profile_synthesis_summary.csv"
    $log = Join-Path $OutDir "${profile}_profile_synthesis_vivado.log"
    $jou = Join-Path $OutDir "${profile}_profile_synthesis_vivado.jou"
    & $Vivado -mode batch -source $Tcl -tclargs $Xpr $outCsv -log $log -journal $jou
    if ($LASTEXITCODE -ne 0) {
        throw "$profile profile synthesis failed with exit code $LASTEXITCODE"
    }
}

Write-Host "Profile synthesis checks completed: $OutDir"
