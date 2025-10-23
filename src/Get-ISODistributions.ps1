<#
.SYNOPSIS
    Scans for ISO files on Ventoy drives and identifies their distributions
.DESCRIPTION
    This script scans ISO files and attempts to identify the Linux distribution
    or operating system type, and determines persistence compatibility
#>

function Get-ISODistributions {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$true)]
        [string]$DriveLetter,
        
        [Parameter(Mandatory=$false)]
        [string]$ISOPath = $null
    )
    
    # Clean up drive letter
    if (-not $DriveLetter.EndsWith(':')) {
        $DriveLetter = "${DriveLetter}:"
    }
    
    # Determine ISO search path
    if (-not $ISOPath) {
        $searchPaths = @($DriveLetter, (Join-Path $DriveLetter "iso"), (Join-Path $DriveLetter "ISO"))
    } else {
        $searchPaths = @($ISOPath)
    }
    
    Write-Host "`nScanning for ISO files..." -ForegroundColor Cyan
    
    $isoFiles = @()
    foreach ($path in $searchPaths) {
        if (Test-Path $path) {
            $files = Get-ChildItem -Path $path -Filter "*.iso" -File -ErrorAction SilentlyContinue
            $isoFiles += $files
        }
    }
    
    if ($isoFiles.Count -eq 0) {
        Write-Host "No ISO files found on drive $DriveLetter" -ForegroundColor Yellow
        return @()
    }
    
    Write-Host "Found $($isoFiles.Count) ISO file(s)" -ForegroundColor Green
    
    $distributions = @()
    
    foreach ($iso in $isoFiles) {
        $distroInfo = [PSCustomObject]@{
            FileName = $iso.Name
            FullPath = $iso.FullName
            Size = [math]::Round($iso.Length / 1GB, 2)
            Distribution = "Unknown"
            Version = ""
            PersistenceSupported = $false
            PersistenceType = "None"
            RequiredPersistenceFile = ""
        }
        
        # Identify distribution based on filename patterns
        $fileName = $iso.Name.ToLower()
        
        switch -Regex ($fileName) {
            'ubuntu' {
                $distroInfo.Distribution = "Ubuntu"
                $distroInfo.PersistenceSupported = $true
                $distroInfo.PersistenceType = "casper-rw"
                $distroInfo.RequiredPersistenceFile = "casper-rw"
                
                # Try to extract version
                if ($fileName -match 'ubuntu[- ]?(\d{2}\.\d{2}(?:\.\d+)?)') {
                    $distroInfo.Version = $matches[1]
                }
            }
            'debian' {
                $distroInfo.Distribution = "Debian"
                $distroInfo.PersistenceSupported = $true
                $distroInfo.PersistenceType = "persistence"
                $distroInfo.RequiredPersistenceFile = "persistence"
                
                if ($fileName -match 'debian[- ]?(\d+(?:\.\d+)?)') {
                    $distroInfo.Version = $matches[1]
                }
            }
            'mint' {
                $distroInfo.Distribution = "Linux Mint"
                $distroInfo.PersistenceSupported = $true
                $distroInfo.PersistenceType = "casper-rw"
                $distroInfo.RequiredPersistenceFile = "casper-rw"
                
                if ($fileName -match 'mint[- ]?(\d+(?:\.\d+)?)') {
                    $distroInfo.Version = $matches[1]
                }
            }
            'fedora' {
                $distroInfo.Distribution = "Fedora"
                $distroInfo.PersistenceSupported = $true
                $distroInfo.PersistenceType = "overlay"
                $distroInfo.RequiredPersistenceFile = "overlay-FEDORA-*"
                
                if ($fileName -match 'fedora[- ]?(\d+)') {
                    $distroInfo.Version = $matches[1]
                }
            }
            'kali' {
                $distroInfo.Distribution = "Kali Linux"
                $distroInfo.PersistenceSupported = $true
                $distroInfo.PersistenceType = "persistence"
                $distroInfo.RequiredPersistenceFile = "persistence"
                
                if ($fileName -match 'kali[- ]?(\d{4}\.\d+)') {
                    $distroInfo.Version = $matches[1]
                }
            }
            'manjaro' {
                $distroInfo.Distribution = "Manjaro"
                $distroInfo.PersistenceSupported = $false
                $distroInfo.PersistenceType = "Not Supported"
            }
            'arch' {
                $distroInfo.Distribution = "Arch Linux"
                $distroInfo.PersistenceSupported = $false
                $distroInfo.PersistenceType = "Not Supported"
            }
            'pop[_!]?os' {
                $distroInfo.Distribution = "Pop!_OS"
                $distroInfo.PersistenceSupported = $true
                $distroInfo.PersistenceType = "casper-rw"
                $distroInfo.RequiredPersistenceFile = "casper-rw"
            }
            'zorin' {
                $distroInfo.Distribution = "Zorin OS"
                $distroInfo.PersistenceSupported = $true
                $distroInfo.PersistenceType = "casper-rw"
                $distroInfo.RequiredPersistenceFile = "casper-rw"
            }
            'elementary' {
                $distroInfo.Distribution = "elementary OS"
                $distroInfo.PersistenceSupported = $true
                $distroInfo.PersistenceType = "casper-rw"
                $distroInfo.RequiredPersistenceFile = "casper-rw"
            }
            'mx[- ]?linux|^mx\d+' {
                $distroInfo.Distribution = "MX Linux"
                $distroInfo.PersistenceSupported = $true
                $distroInfo.PersistenceType = "persistence"
                $distroInfo.RequiredPersistenceFile = "MX-Persist"
            }
            'parrot' {
                $distroInfo.Distribution = "Parrot OS"
                $distroInfo.PersistenceSupported = $true
                $distroInfo.PersistenceType = "persistence"
                $distroInfo.RequiredPersistenceFile = "persistence"
            }
            'tails' {
                $distroInfo.Distribution = "Tails"
                $distroInfo.PersistenceSupported = $false
                $distroInfo.PersistenceType = "Built-in (Encrypted)"
            }
            'windows' {
                $distroInfo.Distribution = "Windows"
                $distroInfo.PersistenceSupported = $false
                $distroInfo.PersistenceType = "N/A"
                
                if ($fileName -match 'windows[- ]?(\d+|server)') {
                    $distroInfo.Version = $matches[1]
                }
            }
        }
        
        $distributions += $distroInfo
    }
    
    return $distributions
}

# Export the function
Export-ModuleMember -Function Get-ISODistributions