param(
  [Parameter(Mandatory=$true)]
  [ValidateSet("kem", "dsa")]
  [string]$Profile
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$project = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$profileMif = Join-Path $project "profiles\$Profile\rom_tw_INTT_NTT.mif"
if (-not (Test-Path -LiteralPath $profileMif)) {
  throw "Missing ROM profile MIF: $profileMif. Run tools/generate_rom_profiles.py first."
}

$targets = @(
  (Join-Path $project "PQC_HW_ACC_IP.ip_user_files\mem_init_files\rom_tw_INTT_NTT.mif"),
  (Join-Path $project "PQC_HW_ACC_IP.gen\sources_1\ip\rom_tw_INTT_NTT\rom_tw_INTT_NTT.mif"),
  (Join-Path $project "PQC_HW_ACC_IP.gen\sources_1\ip\rom_tw_INTT_NTT\sim\rom_tw_INTT_NTT.mif"),
  (Join-Path $project "PQC_HW_ACC_IP.sim\sim_1\behav\xsim\rom_tw_INTT_NTT.mif"),
  (Join-Path $project "manual_xsim_4mode_alignment\rom_tw_INTT_NTT.mif")
)

foreach ($target in $targets) {
  $parent = Split-Path -Parent $target
  if (-not (Test-Path -LiteralPath $parent)) {
    New-Item -ItemType Directory -Path $parent | Out-Null
  }
  Copy-Item -LiteralPath $profileMif -Destination $target -Force
}

$rows = (Get-Content -LiteralPath $profileMif).Count
$hash = (Get-FileHash -LiteralPath $profileMif -Algorithm SHA256).Hash
Write-Host "Applied ROM profile: $Profile"
Write-Host "Rows: $rows"
Write-Host "SHA256: $hash"
Write-Host "Project: $project"
