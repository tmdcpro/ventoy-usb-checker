<#
.SYNOPSIS
    Ventoy USB Drive Checker and Persistence Manager
.DESCRIPTION
    A comprehensive tool to check USB drives for Ventoy installation, scan for ISO files,
    and configure persistence for compatible Linux distributions
.EXAMPLE
    .\Check-VentoyUSB.ps1
    Run the tool in interactive mode
.EXAMPLE
    .\Check-VentoyUSB.ps1 -DriveLetter E
    Check a specific USB drive
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory=$false)]
    [string]$DriveLetter = $null
)

# Import modules
$modulePath = Join-Path $PSScriptRoot "src"
Import-Module (Join-Path $modulePath "Get-USBDrives.ps1") -Force
Import-Module (Join-Path $modulePath "Test-VentoyDrive.ps1") -Force
Import-Module (Join-Path $modulePath "Get-ISODistributions.ps1") -Force
Import-Module (Join-Path $modulePath "Add-Persistence.ps1") -Force

function Show-Banner {
    Write-Host @"

╔══════════════════════════════════════════════════════════════╗
║     Ventoy USB Checker & Persistence Configuration Tool     ║
╚══════════════════════════════════════════════════════════════╝
"@ -ForegroundColor Cyan
    Write-Host "Version 1.0.0" -ForegroundColor DarkGray
    Write-Host ""
}

function Show-Menu {
    Write-Host "`n========== MAIN MENU ==========" -ForegroundColor Yellow
    Write-Host "[1] Scan for USB drives"
    Write-Host "[2] Check specific drive for Ventoy"
    Write-Host "[3] Scan ISOs on Ventoy drive"
    Write-Host "[4] Configure persistence for an ISO"
    Write-Host "[5] Full automatic scan and report"
    Write-Host "[Q] Quit"
    Write-Host "===============================" -ForegroundColor Yellow
    Write-Host ""
}

function Get-DriveSelection {
    param(
        [array]$Drives
    )
    
    if ($Drives.Count -eq 0) {
        return $null
    }
    
    Write-Host "`nSelect a drive:" -ForegroundColor Cyan
    for ($i = 0; $i -lt $Drives.Count; $i++) {
        Write-Host "[$($i+1)] $($Drives[$i].DriveLetter) - $($Drives[$i].VolumeName) ($($Drives[$i].Size) GB)"
    }
    
    $selection = Read-Host "Enter drive number"
    if ($selection -match '^\d+$' -and [int]$selection -ge 1 -and [int]$selection -le $Drives.Count) {
        return $Drives[[int]$selection - 1]
    }
    
    return $null
}

function Invoke-FullScan {
    Write-Host "`nPerforming full automatic scan..." -ForegroundColor Cyan
    Write-Host "="*60 -ForegroundColor DarkGray
    
    # Get USB drives
    $usbDrives = Get-USBDrives
    
    if ($usbDrives.Count -eq 0) {
        Write-Host "No USB drives found." -ForegroundColor Yellow
        return
    }
    
    $ventoyDrives = @()
    
    foreach ($drive in $usbDrives) {
        $ventoyCheck = Test-VentoyDrive -DriveLetter $drive.DriveLetter
        
        if ($ventoyCheck.IsVentoy) {
            $ventoyDrives += [PSCustomObject]@{
                Drive = $drive
                VentoyInfo = $ventoyCheck
                ISOs = @()
            }
            
            # Scan for ISOs
            $isos = Get-ISODistributions -DriveLetter $drive.DriveLetter -ISOPath $ventoyCheck.ISOPath
            $ventoyDrives[-1].ISOs = $isos
        }
    }
    
    # Generate report
    Write-Host "`n" + "="*60 -ForegroundColor Cyan
    Write-Host "SCAN REPORT" -ForegroundColor Green
    Write-Host "="*60 -ForegroundColor Cyan
    
    if ($ventoyDrives.Count -eq 0) {
        Write-Host "No Ventoy drives detected among the USB drives." -ForegroundColor Yellow
    } else {
        foreach ($vDrive in $ventoyDrives) {
            Write-Host "`n📁 Drive: $($vDrive.Drive.DriveLetter)" -ForegroundColor Green
            Write-Host "   Model: $($vDrive.Drive.Model)"
            Write-Host "   Ventoy Version: $($vDrive.VentoyInfo.Version)"
            Write-Host "   Boot Files: $($vDrive.VentoyInfo.BootFiles.Count) found"
            
            if ($vDrive.ISOs.Count -gt 0) {
                Write-Host "   ISO Files:" -ForegroundColor Cyan
                foreach ($iso in $vDrive.ISOs) {
                    $persistenceStatus = if (Test-Persistence -DriveLetter $vDrive.Drive.DriveLetter -ISOFileName $iso.FileName) {
                        "✓ Configured"
                    } elseif ($iso.PersistenceSupported) {
                        "⚠ Available"
                    } else {
                        "✗ Not Supported"
                    }
                    
                    Write-Host "     - $($iso.FileName)" -ForegroundColor White
                    Write-Host "       OS: $($iso.Distribution) $($iso.Version)" -ForegroundColor Gray
                    Write-Host "       Size: $($iso.Size) GB" -ForegroundColor Gray
                    Write-Host "       Persistence: $persistenceStatus" -ForegroundColor $(
                        if ($persistenceStatus -eq "✓ Configured") { "Green" }
                        elseif ($persistenceStatus -eq "⚠ Available") { "Yellow" }
                        else { "DarkGray" }
                    )
                }
            } else {
                Write-Host "   No ISO files found" -ForegroundColor DarkGray
            }
        }
    }
    
    Write-Host "`n" + "="*60 -ForegroundColor Cyan
}

# Main script execution
Show-Banner

# Check for admin rights (recommended for USB operations)
$currentPrincipal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
$isAdmin = $currentPrincipal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

if (-not $isAdmin) {
    Write-Host "⚠ Warning: Running without administrator privileges." -ForegroundColor Yellow
    Write-Host "  Some USB operations may be limited." -ForegroundColor Yellow
}

# If drive letter was provided as parameter, do a quick check
if ($DriveLetter) {
    Write-Host "Checking drive $DriveLetter..." -ForegroundColor Cyan
    $ventoyInfo = Test-VentoyDrive -DriveLetter $DriveLetter
    if ($ventoyInfo.IsVentoy) {
        $isos = Get-ISODistributions -DriveLetter $DriveLetter
        if ($isos.Count -gt 0) {
            Write-Host "`nFound $($isos.Count) ISO(s):" -ForegroundColor Green
            $isos | Format-Table -Property FileName, Distribution, Version, PersistenceSupported -AutoSize
        }
    }
    exit
}

# Interactive mode
$running = $true
while ($running) {
    Show-Menu
    $choice = Read-Host "Select an option"
    
    switch ($choice.ToUpper()) {
        "1" {
            # Scan for USB drives
            $drives = Get-USBDrives
            if ($drives.Count -gt 0) {
                Write-Host "`nPress any key to continue..." -ForegroundColor DarkGray
                $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
            }
        }
        "2" {
            # Check specific drive for Ventoy
            $drives = Get-USBDrives
            if ($drives.Count -gt 0) {
                $selectedDrive = Get-DriveSelection -Drives $drives
                if ($selectedDrive) {
                    $ventoyInfo = Test-VentoyDrive -DriveLetter $selectedDrive.DriveLetter
                }
            }
        }
        "3" {
            # Scan ISOs on Ventoy drive
            $drives = Get-USBDrives
            if ($drives.Count -gt 0) {
                $selectedDrive = Get-DriveSelection -Drives $drives
                if ($selectedDrive) {
                    $ventoyInfo = Test-VentoyDrive -DriveLetter $selectedDrive.DriveLetter
                    if ($ventoyInfo.IsVentoy) {
                        $isos = Get-ISODistributions -DriveLetter $selectedDrive.DriveLetter
                        if ($isos.Count -gt 0) {
                            Write-Host "`nISO Files on drive $($selectedDrive.DriveLetter):" -ForegroundColor Green
                            $isos | Format-Table -AutoSize
                        }
                    }
                }
            }
        }
        "4" {
            # Configure persistence
            $drives = Get-USBDrives
            if ($drives.Count -gt 0) {
                $selectedDrive = Get-DriveSelection -Drives $drives
                if ($selectedDrive) {
                    $ventoyInfo = Test-VentoyDrive -DriveLetter $selectedDrive.DriveLetter
                    if ($ventoyInfo.IsVentoy) {
                        $isos = Get-ISODistributions -DriveLetter $selectedDrive.DriveLetter
                        if ($isos.Count -gt 0) {
                            $supportedISOs = $isos | Where-Object { $_.PersistenceSupported }
                            if ($supportedISOs.Count -gt 0) {
                                Write-Host "`nSelect an ISO for persistence configuration:" -ForegroundColor Cyan
                                for ($i = 0; $i -lt $supportedISOs.Count; $i++) {
                                    $iso = $supportedISOs[$i]
                                    $configured = if (Test-Persistence -DriveLetter $selectedDrive.DriveLetter -ISOFileName $iso.FileName) { " [CONFIGURED]" } else { "" }
                                    Write-Host "[$($i+1)] $($iso.FileName) - $($iso.Distribution)$configured"
                                }
                                
                                $isoChoice = Read-Host "Enter ISO number"
                                if ($isoChoice -match '^\d+$' -and [int]$isoChoice -ge 1 -and [int]$isoChoice -le $supportedISOs.Count) {
                                    $selectedISO = $supportedISOs[[int]$isoChoice - 1]
                                    $sizeInput = Read-Host "Enter persistence size in MB (default: 4096)"
                                    $size = if ($sizeInput -match '^\d+$') { [int]$sizeInput } else { 4096 }
                                    
                                    Add-Persistence -DriveLetter $selectedDrive.DriveLetter -Distribution $selectedISO -PersistenceSizeMB $size
                                }
                            } else {
                                Write-Host "No ISOs with persistence support found." -ForegroundColor Yellow
                            }
                        }
                    }
                }
            }
        }
        "5" {
            # Full automatic scan
            Invoke-FullScan
            Write-Host "`nPress any key to continue..." -ForegroundColor DarkGray
            $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
        }
        "Q" {
            $running = $false
            Write-Host "`nThank you for using Ventoy USB Checker!" -ForegroundColor Green
        }
        default {
            Write-Host "Invalid option. Please try again." -ForegroundColor Red
        }
    }
}