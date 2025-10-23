<#
.SYNOPSIS
    Verifies if a USB drive has Ventoy installed and is bootable
.DESCRIPTION
    This script checks USB drives for Ventoy installation by looking for
    Ventoy-specific files and directory structure
#>

function Test-VentoyDrive {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$true)]
        [string]$DriveLetter
    )
    
    # Clean up drive letter format
    if (-not $DriveLetter.EndsWith(':')) {
        $DriveLetter = "${DriveLetter}:"
    }
    
    Write-Host "`nChecking drive $DriveLetter for Ventoy installation..." -ForegroundColor Cyan
    
    $ventoyIndicators = @{
        IsVentoy = $false
        Version = "Not Found"
        BootFiles = @()
        ConfigFound = $false
        ISOPath = $null
    }
    
    # Check for Ventoy directory
    $ventoyDir = Join-Path $DriveLetter "ventoy"
    $ventoyJsonPath = Join-Path $ventoyDir "ventoy.json"
    $ventoyVersionPath = Join-Path $ventoyDir "version"
    
    if (Test-Path $ventoyDir) {
        $ventoyIndicators.IsVentoy = $true
        Write-Host "✓ Ventoy directory found" -ForegroundColor Green
        
        # Check for version file
        if (Test-Path $ventoyVersionPath) {
            try {
                $ventoyIndicators.Version = Get-Content $ventoyVersionPath -Raw -ErrorAction SilentlyContinue | ForEach-Object { $_.Trim() }
                Write-Host "✓ Ventoy version: $($ventoyIndicators.Version)" -ForegroundColor Green
            } catch {
                Write-Host "⚠ Could not read version file" -ForegroundColor Yellow
            }
        }
        
        # Check for configuration file
        if (Test-Path $ventoyJsonPath) {
            $ventoyIndicators.ConfigFound = $true
            Write-Host "✓ Ventoy configuration file found" -ForegroundColor Green
        }
    }
    
    # Check for boot files (EFI and Legacy BIOS)
    $bootFiles = @(
        "EFI\BOOT\BOOTX64.EFI",
        "EFI\BOOT\BOOTIA32.EFI", 
        "grub\grub.cfg",
        "ventoy\ventoy.cpio",
        "ventoy\ventoy_x64.efi",
        "ventoy\ventoy_ia32.efi"
    )
    
    foreach ($file in $bootFiles) {
        $fullPath = Join-Path $DriveLetter $file
        if (Test-Path $fullPath) {
            $ventoyIndicators.BootFiles += $file
        }
    }
    
    if ($ventoyIndicators.BootFiles.Count -gt 0) {
        Write-Host "✓ Boot files found: $($ventoyIndicators.BootFiles.Count)" -ForegroundColor Green
        $ventoyIndicators.IsVentoy = $true
    }
    
    # Look for ISO storage location
    $isoLocations = @("", "iso", "ISO", "isos", "ISOS")
    foreach ($location in $isoLocations) {
        $path = if ($location) { Join-Path $DriveLetter $location } else { $DriveLetter }
        if (Test-Path $path) {
            $isoFiles = Get-ChildItem -Path $path -Filter "*.iso" -ErrorAction SilentlyContinue
            if ($isoFiles.Count -gt 0) {
                $ventoyIndicators.ISOPath = $path
                Write-Host "✓ ISO files found in: $path ($($isoFiles.Count) file(s))" -ForegroundColor Green
                break
            }
        }
    }
    
    # Final verdict
    if ($ventoyIndicators.IsVentoy) {
        Write-Host "`n✅ Drive $DriveLetter is a Ventoy drive!" -ForegroundColor Green
    } else {
        Write-Host "`n❌ Drive $DriveLetter does not appear to be a Ventoy drive" -ForegroundColor Red
    }
    
    return $ventoyIndicators
}

# Export the function
Export-ModuleMember -Function Test-VentoyDrive