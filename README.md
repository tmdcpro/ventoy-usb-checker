# Ventoy USB Checker & Persistence Configuration Tool

A PowerShell-based tool for Windows that checks USB drives for Ventoy installation, scans ISO files, and helps configure persistence for compatible Linux distributions.

## Features

- 🔍 **USB Drive Detection**: Automatically detects all USB drives connected to your system
- ✅ **Ventoy Verification**: Checks if USB drives have Ventoy installed and are bootable
- 📀 **ISO Scanner**: Identifies Linux distributions and other OS images on Ventoy drives
- 💾 **Persistence Configuration**: Sets up persistent storage for compatible Linux distributions
- 📊 **Comprehensive Reporting**: Provides detailed reports of Ventoy drives and their contents

## Requirements

- Windows 10/11 or Windows Server 2016+
- PowerShell 5.1 or later
- Administrator privileges (recommended for full functionality)
- USB drives with Ventoy installed (for Ventoy-specific features)

## Installation

1. Clone or download this repository:
```powershell
git clone https://github.com/yourusername/ventoy-usb-checker.git
cd ventoy-usb-checker
```

2. No additional dependencies required - uses built-in Windows PowerShell capabilities

## Usage

### Interactive Mode

Run the main script without parameters to enter interactive mode:

```powershell
.\Check-VentoyUSB.ps1
```

This will present a menu with the following options:
1. Scan for USB drives
2. Check specific drive for Ventoy
3. Scan ISOs on Ventoy drive
4. Configure persistence for an ISO
5. Full automatic scan and report
6. Quit

### Command Line Mode

Check a specific drive directly:

```powershell
.\Check-VentoyUSB.ps1 -DriveLetter E
```

### Individual Module Usage

You can also use individual modules directly:

```powershell
# Import modules
Import-Module .\src\Get-USBDrives.ps1
Import-Module .\src\Test-VentoyDrive.ps1
Import-Module .\src\Get-ISODistributions.ps1
Import-Module .\src\Add-Persistence.ps1

# Use individual functions
$drives = Get-USBDrives
Test-VentoyDrive -DriveLetter "E:"
Get-ISODistributions -DriveLetter "E:"
```

## Supported Linux Distributions for Persistence

The tool recognizes and can configure persistence for:

- **Ubuntu** and derivatives (casper-rw)
- **Debian** (persistence)
- **Linux Mint** (casper-rw)
- **Fedora** (overlay)
- **Kali Linux** (persistence)
- **Pop!_OS** (casper-rw)
- **Zorin OS** (casper-rw)
- **Elementary OS** (casper-rw)
- **MX Linux** (MX-Persist)
- **Parrot OS** (persistence)

Note: Some distributions like Arch Linux, Manjaro, and Tails do not support standard persistence methods.

## How Persistence Works

1. The tool creates a persistence file on the USB drive
2. Configures Ventoy's `ventoy.json` to link the ISO with the persistence file
3. Provides instructions for Linux-specific formatting steps

### Important Notes on Persistence

- **Windows Limitation**: The tool creates placeholder persistence files on Windows. You must boot into a Linux system to format these files with the ext4 filesystem.
- **Size Recommendation**: Default persistence size is 4GB (4096 MB). Adjust based on your needs.
- **Ventoy Configuration**: The tool automatically updates `ventoy.json` to enable persistence.

## Project Structure

```
ventoy-usb-checker/
├── Check-VentoyUSB.ps1          # Main script with interactive menu
├── src/
│   ├── Get-USBDrives.ps1        # USB drive detection module
│   ├── Test-VentoyDrive.ps1     # Ventoy verification module
│   ├── Get-ISODistributions.ps1 # ISO scanning and identification
│   └── Add-Persistence.ps1      # Persistence configuration module
├── docs/                         # Additional documentation
├── config/                       # Configuration files (if needed)
└── scripts/                      # Additional utility scripts

```

## Security Considerations

- Run with administrator privileges for full USB access
- The tool only reads USB drive information and creates configuration files
- No system files are modified
- Persistence files are created but not formatted (requires Linux)

## Troubleshooting

### Common Issues

1. **"No USB drives detected"**
   - Ensure USB drives are properly connected
   - Try running PowerShell as Administrator
   - Check if Windows recognizes the drives in File Explorer

2. **"Cannot read Ventoy configuration"**
   - Verify the USB drive has Ventoy installed
   - Check file permissions on the USB drive
   - Ensure the drive is not write-protected

3. **"Persistence not working after configuration"**
   - Remember to format the persistence file in Linux (ext4 filesystem)
   - Verify the ISO filename matches exactly in ventoy.json
   - Check that the persistence file size is adequate

## Contributing

Contributions are welcome! Please feel free to submit pull requests or open issues for:
- Adding support for more Linux distributions
- Improving distribution detection
- Bug fixes and performance improvements
- Documentation updates

## License

This project is provided as-is for educational and utility purposes. Feel free to modify and distribute according to your needs.

## Disclaimer

This tool is not affiliated with the official Ventoy project. It's an independent utility designed to work with Ventoy USB drives. Always backup important data before modifying USB drives.

## Author

Created as a utility tool for managing Ventoy USB drives and persistence configuration.

## Version History

- **v1.0.0** - Initial release with core functionality
  - USB drive detection
  - Ventoy verification
  - ISO scanning
  - Persistence configuration support