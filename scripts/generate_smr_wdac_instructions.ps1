# Generate WDAC/WDAC-supplemental instructions for SocialMediaRewards
# Run this as a normal user to produce an instructions file for an administrator.
$exePath = 'C:\Temp\smr_install\social_media_rewards.exe'
if (-not (Test-Path $exePath)) {
    Write-Host "Executable not found at $exePath" -ForegroundColor Yellow
    Write-Host "Ensure you have copied the built release to $exePath and re-run this script." -ForegroundColor Yellow
    exit 0
}
$hash = (Get-FileHash -Algorithm SHA256 $exePath).Hash.ToUpper()
$instructionsPath = Join-Path -Path $PSScriptRoot -ChildPath 'smr_wdac_instructions_FOR_ADMIN.txt'
$instructions = @"
SocialMediaRewards (SMR) WDAC Allow Instructions

Detected executable:
  Path: $exePath
  SHA256: $hash

Problem observed:
  Windows Code Integrity / WDAC currently blocks execution of this executable with the enterprise signing requirement.
  To allow this binary, an administrator must create and apply a supplemental WDAC policy that permits this file (by file hash).

Recommended high-level steps (to be executed by an administrator in an elevated PowerShell prompt):

1) Compute and verify the file hash (already computed above):
   SHA256: $hash

2) (Recommend) Create a folder for policy artifacts:
   mkdir C:\Temp\SMR_Policy

3) Create a supplemental WDAC policy that allows the file by hash.
   Example commands (requires Windows 10/11 Enterprise/Server and the WDAC/CIPolicy cmdlets):

   # Create an XML policy allowing files in the folder by file-hash
   New-CIPolicy -FilePath C:\Temp\SMR_Policy\smr_policy.xml -Level FileHash -FallbackHashAlgorithms SHA256 -UserPEs -ScanPath C:\Temp\smr_install

   # Convert to binary (.bin) policy
   ConvertFrom-CIPolicy -XmlFilePath C:\Temp\SMR_Policy\smr_policy.xml -BinaryFilePath C:\Temp\SMR_Policy\smr_policy.bin

   # Backup existing supplemental policies and copy new supplemental policy to CodeIntegrity folder
   Copy-Item -Path C:\Temp\SMR_Policy\smr_policy.bin -Destination C:\Windows\System32\CodeIntegrity\ -Force

   # A reboot is typically required to apply WDAC policy changes.

Notes & alternatives:
- If the 'New-CIPolicy' cmdlet is not available, install the "Device Guard and Credential Guard" or the "Windows Defender Application Control" management tools or perform these steps on a machine with the Windows ADK tools installed.
- If your organization uses AppLocker instead of WDAC, IT can add an AppLocker rule allowing this file by file hash via Group Policy.
- If you prefer, provide the SHA256 above to your IT/security team and ask them to whitelist the file via WDAC/AppLocker.

Safety & rollback:
- Creating supplemental policies is reversible: admin can remove the binary from C:\Windows\System32\CodeIntegrity or restore backups.
- Always test policies in Audit mode first if possible.

If you want, I can also produce a ready-to-run admin script that attempts to do the steps above; but that script will still require Administrator privileges and the same WDAC tooling to be present on the machine.

-- End of instructions
"@

Set-Content -Path $instructionsPath -Value $instructions -Encoding UTF8
Write-Host "Instructions written to: $instructionsPath" -ForegroundColor Green
Write-Host "SHA256: $hash" -ForegroundColor Cyan
Write-Host "Give this file and the SHA256 to an administrator, or run the admin commands on an elevated PowerShell prompt." -ForegroundColor Green
