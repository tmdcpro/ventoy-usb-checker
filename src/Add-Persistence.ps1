<#
.SYNOPSIS
    Adds persistence configuration to compatible Linux distributions on Ventoy drives
.DESCRIPTION
    This script creates and configures persistence files and Ventoy configuration
    for Linux distributions that support persistent storage
#>

function Add-Persistence {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$true)]
        [string]$DriveLetter,
        
        [Parameter(Mandatory=$true)]
        [PSCustomObject]$Distribution,
        
        [Parameter(Mandatory=$false)]
        [int]$PersistenceSizeMB = 4096
    )
    
    # Clean up drive letter
    if (-not $DriveLetter.EndsWith(':')) {
        $DriveLetter = "${DriveLetter}:"
    }
    
    if (-not $Distribution.PersistenceSupported) {
        Write-Host "⚠ Persistence is not supported for $($Distribution.Distribution)" -ForegroundColor Yellow
        return $false
    }
    
    Write-Host "`nConfiguring persistence for $($Distribution.Distribution) $($Distribution.Version)..." -ForegroundColor Cyan
    
    # Create persistence directory if it doesn't exist
    $persistenceDir = Join-Path $DriveLetter "ventoy"
    if (-not (Test-Path $persistenceDir)) {
        New-Item -Path $persistenceDir -ItemType Directory -Force | Out-Null
    }
    
    # Generate persistence file path based on distribution
    $persistenceFileName = switch ($Distribution.PersistenceType) {
        "casper-rw" { "casper-rw" }
        "persistence" { "persistence" }
        "overlay" { "overlay-$($Distribution.Distribution.ToUpper())-$(Get-Date -Format 'yyyyMMdd')" }
        "MX-Persist" { "MX-Persist" }
        default { $Distribution.RequiredPersistenceFile }
    }
    
    $persistenceFilePath = Join-Path $DriveLetter $persistenceFileName
    
    # Check if persistence file already exists
    if (Test-Path $persistenceFilePath) {
        Write-Host "✓ Persistence file already exists: $persistenceFileName" -ForegroundColor Green
        $useExisting = Read-Host "Do you want to use the existing persistence file? (Y/N)"
        if ($useExisting -eq 'N') {
            return $false
        }
    } else {
        Write-Host "Creating persistence file: $persistenceFileName ($PersistenceSizeMB MB)..." -ForegroundColor Yellow
        Write-Host "Note: On Windows, we'll create a placeholder file. You'll need to format it as ext4 in Linux." -ForegroundColor Cyan
        
        # Create a sparse file for persistence (placeholder on Windows)
        try {
            $fs = New-Object System.IO.FileStream($persistenceFilePath, [System.IO.FileMode]::Create)
            $fs.SetLength($PersistenceSizeMB * 1MB)
            $fs.Close()
            Write-Host "✓ Persistence file created successfully" -ForegroundColor Green
        } catch {
            Write-Host "❌ Failed to create persistence file: $_" -ForegroundColor Red
            return $false
        }
    }
    
    # Create or update Ventoy configuration
    $ventoyConfigPath = Join-Path $persistenceDir "ventoy.json"
    $ventoyConfig = $null
    
    if (Test-Path $ventoyConfigPath) {
        try {
            $ventoyConfig = Get-Content $ventoyConfigPath -Raw | ConvertFrom-Json
            Write-Host "✓ Existing Ventoy configuration found" -ForegroundColor Green
        } catch {
            Write-Host "⚠ Could not parse existing ventoy.json, creating new configuration" -ForegroundColor Yellow
        }
    }
    
    if (-not $ventoyConfig) {
        $ventoyConfig = @{
            persistence = @()
        }
    }
    
    # Ensure persistence array exists
    if (-not $ventoyConfig.persistence) {
        $ventoyConfig | Add-Member -NotePropertyName "persistence" -NotePropertyValue @() -Force
    }
    
    # Create persistence entry for this ISO
    $isoFileName = $Distribution.FileName
    $persistenceEntry = @{
        image = "/$isoFileName"
        backend = "/$persistenceFileName"
    }
    
    # Check if entry already exists
    $existingEntry = $ventoyConfig.persistence | Where-Object { $_.image -eq "/$isoFileName" }
    
    if ($existingEntry) {
        Write-Host "✓ Persistence configuration already exists for this ISO" -ForegroundColor Green
        $existingEntry.backend = "/$persistenceFileName"
    } else {
        # Add new persistence entry
        $ventoyConfig.persistence += $persistenceEntry
        Write-Host "✓ Added persistence configuration for $isoFileName" -ForegroundColor Green
    }
    
    # Save Ventoy configuration
    try {
        $ventoyConfig | ConvertTo-Json -Depth 10 | Set-Content $ventoyConfigPath -Encoding UTF8
        Write-Host "✓ Ventoy configuration saved" -ForegroundColor Green
    } catch {
        Write-Host "❌ Failed to save Ventoy configuration: $_" -ForegroundColor Red
        return $false
    }
    
    # Provide instructions for Linux-specific steps
    Write-Host "`n" + "="*60 -ForegroundColor Cyan
    Write-Host "IMPORTANT: Additional steps required in Linux:" -ForegroundColor Yellow
    Write-Host "="*60 -ForegroundColor Cyan
    
    switch ($Distribution.PersistenceType) {
        "casper-rw" {
            Write-Host @"
1. Boot into a Linux live system
2. Format the persistence file as ext4:
   sudo mkfs.ext4 -L casper-rw $persistenceFilePath
3. For Ubuntu-based distributions, the file should be named 'casper-rw'
"@ -ForegroundColor White
        }
        "persistence" {
            Write-Host @"
1. Boot into a Linux live system
2. Format the persistence file as ext4:
   sudo mkfs.ext4 -L persistence $persistenceFilePath
3. Mount the persistence file:
   sudo mkdir /mnt/persistence
   sudo mount $persistenceFilePath /mnt/persistence
4. Create persistence.conf:
   echo "/ union" | sudo tee /mnt/persistence/persistence.conf
5. Unmount:
   sudo umount /mnt/persistence
"@ -ForegroundColor White
        }
        "overlay" {
            Write-Host @"
1. The overlay file has been created: $persistenceFileName
2. Fedora should automatically detect and use this file
3. Make sure the file name matches the pattern: overlay-FEDORA-*
"@ -ForegroundColor White
        }
    }
    
    Write-Host "`n✅ Persistence configuration completed!" -ForegroundColor Green
    Write-Host "Note: Remember to follow the Linux-specific steps above to fully enable persistence." -ForegroundColor Yellow
    
    return $true
}

# Helper function to check persistence status
function Test-Persistence {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$true)]
        [string]$DriveLetter,
        
        [Parameter(Mandatory=$true)]
        [string]$ISOFileName
    )
    
    if (-not $DriveLetter.EndsWith(':')) {
        $DriveLetter = "${DriveLetter}:"
    }
    
    $ventoyConfigPath = Join-Path $DriveLetter "ventoy\ventoy.json"
    
    if (-not (Test-Path $ventoyConfigPath)) {
        return $false
    }
    
    try {
        $config = Get-Content $ventoyConfigPath -Raw | ConvertFrom-Json
        $entry = $config.persistence | Where-Object { $_.image -eq "/$ISOFileName" }
        return $null -ne $entry
    } catch {
        return $false
    }
}

# Export the functions
Export-ModuleMember -Function Add-Persistence, Test-Persistence