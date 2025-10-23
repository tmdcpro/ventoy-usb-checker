# WARP.md

This file provides guidance to WARP (warp.dev) when working with code in this repository.

## Common Commands

### Running the Tool
```powershell
# Interactive mode (main entry point)
.\Check-VentoyUSB.ps1

# Check specific drive directly
.\Check-VentoyUSB.ps1 -DriveLetter E

# Import modules for direct function usage
Import-Module .\src\Get-USBDrives.ps1
Import-Module .\src\Test-VentoyDrive.ps1
Import-Module .\src\Get-ISODistributions.ps1
Import-Module .\src\Add-Persistence.ps1

# Use individual functions
$drives = Get-USBDrives
Test-VentoyDrive -DriveLetter "E:"
Get-ISODistributions -DriveLetter "E:"
```

### Development Commands
```powershell
# Lint (if PSScriptAnalyzer is installed)
Invoke-ScriptAnalyzer -Path . -Recurse

# No test files currently exist in the repository
# No build/packaging scripts present
```

## Architecture

The tool consists of a main orchestrator script (`Check-VentoyUSB.ps1`) and four specialized modules in `src/`:

1. **Get-USBDrives.ps1**: Detects USB drives using WMI queries (`Get-WmiObject Win32_DiskDrive`)
2. **Test-VentoyDrive.ps1**: Verifies Ventoy installation by checking for:
   - `ventoy/` directory structure
   - Boot files (EFI/BOOT/BOOTX64.EFI, grub/grub.cfg)
   - Version file at `ventoy/version`
3. **Get-ISODistributions.ps1**: Scans for ISO files and identifies distributions via filename pattern matching
4. **Add-Persistence.ps1**: Configures persistence by:
   - Creating persistence files (placeholder on Windows, requires ext4 format in Linux)
   - Updating `ventoy/ventoy.json` configuration

### Execution Flow
`Check-VentoyUSB.ps1` → USB enumeration → Ventoy detection → ISO scanning → Optional persistence configuration → JSON update

## Ventoy Persistence Configuration

### ventoy.json Structure
The tool manages the `persistence` array in `ventoy/ventoy.json`:
```json
{
  "persistence": [
    {
      "image": "/<iso_filename>",
      "backend": "/<persistence_file>"
    }
  ]
}
```

### Path Handling
- All paths in ventoy.json use forward slashes with leading `/`
- Windows drive letters are cleaned to format `E:` before path operations
- Uses `Join-Path` for cross-platform path construction

### Windows vs Linux Behavior
- **Windows**: Creates sparse files as placeholders using `System.IO.FileStream`
- **Linux formatting required**: Tool outputs specific commands for ext4 formatting post-creation
- Persistence files created at drive root, not in subdirectories

## Supported Distributions and Persistence

### Distributions with Persistence Support (from README and Get-ISODistributions.ps1)
- **Ubuntu** and derivatives: `casper-rw` file
- **Debian**: `persistence` file with persistence.conf
- **Linux Mint**: `casper-rw` file
- **Fedora**: `overlay-FEDORA-*` pattern
- **Kali Linux**: `persistence` file
- **Pop!_OS**: `casper-rw` file
- **Zorin OS**: `casper-rw` file
- **Elementary OS**: `casper-rw` file
- **MX Linux**: `MX-Persist` file
- **Parrot OS**: `persistence` file

### No Persistence Support
- Arch Linux
- Manjaro
- Tails (has built-in encrypted persistence)
- Windows ISOs

### Persistence Size
- Default: 4096 MB (4GB)
- User-configurable via `-PersistenceSizeMB` parameter

## Module Patterns

### Function Structure
All modules follow consistent patterns:
- `[CmdletBinding()]` on all exported functions
- `Export-ModuleMember -Function` at module end
- Parameter validation with `[Parameter(Mandatory=$true)]`

### Error Handling
- Uses `Write-Host` with color coding for user feedback
- Try-catch blocks for file operations
- `-ErrorAction SilentlyContinue` for optional operations

### USB Drive Enumeration
- Uses WMI: `Get-WmiObject Win32_DiskDrive` filtered by `InterfaceType -eq 'USB'`
- Associates partitions and logical disks through WMI ASSOCIATORS queries

### JSON Handling
- Uses `ConvertFrom-Json` / `ConvertTo-Json -Depth 10`
- UTF8 encoding explicitly set when writing: `-Encoding UTF8`