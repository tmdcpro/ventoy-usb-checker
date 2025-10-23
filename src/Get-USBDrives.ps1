<#
.SYNOPSIS
    Detects and enumerates USB drives on the system
.DESCRIPTION
    This script identifies all USB drives connected to the system and provides
    detailed information about each drive including capacity, file system, and label
#>

function Get-USBDrives {
    [CmdletBinding()]
    param()
    
    Write-Host "Scanning for USB drives..." -ForegroundColor Cyan
    
    # Get all USB drives using WMI
    $usbDrives = Get-WmiObject Win32_DiskDrive | Where-Object {
        $_.InterfaceType -eq 'USB' -or $_.MediaType -like '*Removable*'
    }
    
    $driveInfo = @()
    
    foreach ($drive in $usbDrives) {
        $partitions = Get-WmiObject -Query "ASSOCIATORS OF {Win32_DiskDrive.DeviceID='$($drive.DeviceID)'} WHERE AssocClass = Win32_DiskDriveToDiskPartition"
        
        foreach ($partition in $partitions) {
            $logicalDisks = Get-WmiObject -Query "ASSOCIATORS OF {Win32_DiskPartition.DeviceID='$($partition.DeviceID)'} WHERE AssocClass = Win32_LogicalDiskToPartition"
            
            foreach ($logicalDisk in $logicalDisks) {
                $driveData = [PSCustomObject]@{
                    DriveLetter = $logicalDisk.DeviceID
                    VolumeName = $logicalDisk.VolumeName
                    FileSystem = $logicalDisk.FileSystem
                    Size = [math]::Round($logicalDisk.Size / 1GB, 2)
                    FreeSpace = [math]::Round($logicalDisk.FreeSpace / 1GB, 2)
                    SerialNumber = $drive.SerialNumber
                    Model = $drive.Model
                    Caption = $drive.Caption
                    DeviceID = $drive.DeviceID
                }
                $driveInfo += $driveData
            }
        }
    }
    
    if ($driveInfo.Count -eq 0) {
        Write-Host "No USB drives detected." -ForegroundColor Yellow
    } else {
        Write-Host "`nFound $($driveInfo.Count) USB drive(s):" -ForegroundColor Green
        $driveInfo | Format-Table -AutoSize
    }
    
    return $driveInfo
}

# Export the function
Export-ModuleMember -Function Get-USBDrives