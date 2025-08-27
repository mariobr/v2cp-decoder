# v2cp Decoder

Portable scripts to decode v2cp files by extracting and base64 decoding content between XML tags.

## Overview

The v2cp decoder processes XML files with `.v2cp` extension that contain base64-encoded binary data wrapped in `<v2cp>` tags. It extracts this encoded data, decodes it from base64, and saves the resulting binary data to a ZIP file.

Two versions are provided:
- **Shell Script** (`v2cp_decode.sh`) - For Unix-like systems (Linux, macOS, WSL)
- **PowerShell Script** (`v2cp_decode.ps1`) - For Windows, Linux, and macOS with PowerShell

## Usage

### Shell Script (Unix/Linux/macOS)

```bash
./v2cp_decode.sh input.v2cp output.zip
```

### PowerShell Script (Windows/Cross-platform)

```powershell
.\v2cp_decode.ps1 input.v2cp output.zip
```

Or with named parameters:
```powershell
.\v2cp_decode.ps1 -InputFile sample.v2cp -OutputFile decoded_data.zip
```

### Arguments

- `input.v2cp` - Input XML file containing base64 encoded data between `<v2cp>` tags (must have `.v2cp` extension)
- `output.zip` - Output file for decoded binary data (must have `.zip` extension)

### Examples

**Shell Script:**
```bash
./v2cp_decode.sh sample.v2cp decoded_data.zip
```

**PowerShell Script:**
```powershell
.\v2cp_decode.ps1 sample.v2cp decoded_data.zip

# Or using Get-Help for built-in documentation
Get-Help .\v2cp_decode.ps1 -Examples
```

## File Format

The v2cp file format is an XML file containing:
- Standard XML header and structure
- A `<v2cp>` tag containing base64-encoded binary data
- The encoded data is typically a ZIP archive

Example structure:
```xml
<?xml version="1.0" encoding="UTF-8"?>
<root_element>
    <!-- other XML content -->
    <v2cp>UEsDBBQACAgIAClJG1sAAAAA...</v2cp>
    <!-- other XML content -->
</root_element>
```

## How It Works

Both scripts follow the same logic with platform-appropriate implementations:

### Shell Script (`v2cp_decode.sh`)

1. **Input Validation**: 
   - Checks that exactly 2 arguments are provided
   - Validates input file has `.v2cp` extension
   - Validates output file has `.zip` extension
   - Verifies input file exists

2. **Data Extraction**:
   - Uses `sed` with pattern matching to extract content between `<v2cp>` and `</v2cp>` tags
   - Removes whitespace and newlines from the extracted data

3. **Base64 Decoding**:
   - Uses the system's `base64` command to decode the extracted data
   - Saves decoded binary data to the specified output file

4. **Safety Checks**:
   - Analyzes ZIP file contents for potential security risks
   - Warns if ZIP contains more than 1000 files (potential zip bomb)
   - Warns if uncompressed size exceeds 10MB (potential zip bomb)
   - Validates ZIP contains expected .v2c files
   - Requires user confirmation to proceed with suspicious files

5. **Error Handling**:
   - Reports if v2cp tags are not found
   - Reports if base64 decoding fails
   - Cleans up output file on failure

### PowerShell Script (`v2cp_decode.ps1`)

1. **Input Validation**: 
   - Uses PowerShell parameter validation for mandatory arguments
   - Validates file extensions using `.EndsWith()` method
   - Uses `Test-Path` to verify input file exists

2. **Data Extraction**:
   - Uses .NET regex with single-line mode to extract content between `<v2cp>` tags
   - Removes whitespace using PowerShell `-replace` operator

3. **Base64 Decoding**:
   - Uses `[System.Convert]::FromBase64String()` for decoding
   - Uses `[System.IO.File]::WriteAllBytes()` to save binary data

4. **Safety Checks**:
   - Uses .NET System.IO.Compression to analyze ZIP contents
   - Warns if ZIP contains more than 1000 files (potential zip bomb)
   - Warns if uncompressed size exceeds 10MB (potential zip bomb)
   - Validates ZIP contains expected .v2c files
   - Requires user confirmation to proceed with suspicious files

5. **Error Handling**:
   - Comprehensive try-catch blocks for different error types
   - Automatic cleanup of output file on failure
   - Specific error messages for different failure scenarios

## Requirements

### Shell Script Requirements
- POSIX-compliant shell (`sh`)
- `sed` command (standard on Unix-like systems)
- `base64` command (standard on most modern systems)
- `tr` command (standard on Unix-like systems)
- `unzip` command (for safety checks - optional, will warn if missing)

### PowerShell Script Requirements
- PowerShell 5.1+ (Windows) or PowerShell Core 6+ (cross-platform)
- No additional dependencies - uses built-in .NET classes

## Safety Features

Both scripts include built-in security checks to protect against malicious ZIP files (zip bombs):

### File Count Check
- **Default Threshold**: 1000 files
- **Purpose**: Detect ZIP files with excessive number of files
- **Action**: Prompts user for confirmation before proceeding

### Size Check  
- **Default Threshold**: 10MB uncompressed size
- **Purpose**: Detect ZIP files that expand to unusually large sizes
- **Action**: Prompts user for confirmation before proceeding

### Content Validation Check
- **Purpose**: Verify ZIP contains expected .v2c files
- **Validation**: Checks for at least one file with .v2c extension
- **Action**: Prompts user for confirmation if no .v2c files found

### Configurable Thresholds
You can customize the safety thresholds by editing the constants at the top of each script:

**Shell Script (`v2cp_decode.sh`):**
```bash
# Safety configuration - modify these values to adjust security thresholds
MAX_FILES=1000              # Maximum number of files allowed in ZIP archive (count)
MAX_SIZE_BYTES=10485760     # Maximum uncompressed size allowed (bytes) - 10MB default
```

**PowerShell Script (`v2cp_decode.ps1`):**
```powershell
# Safety configuration - modify these values to adjust security thresholds
$MAX_FILES = 1000               # Maximum number of files allowed in ZIP archive (count)
$MAX_SIZE_BYTES = 10 * 1024 * 1024  # Maximum uncompressed size allowed (bytes) - 10MB default
```

**Common Size Values:**
- 1MB = 1,048,576 bytes
- 5MB = 5,242,880 bytes  
- 10MB = 10,485,760 bytes
- 50MB = 52,428,800 bytes
- 100MB = 104,857,600 bytes

### Default Behavior
- **User Prompt**: `Do you want to proceed? [y/N]`
- **Default Response**: No (safer option)
- **Valid "Yes" Responses**: `y`, `Y`, `yes`, `Yes`, `YES`
- **All Other Responses**: Treated as "No"

### Fallback Behavior
- **Shell Script**: If `unzip` command is not available, safety checks are skipped with a warning
- **PowerShell Script**: If .NET compression classes are not available, safety checks are skipped with a warning

## Error Conditions

Both scripts will exit with an error in the following cases:

- Wrong number of arguments (shell script only - PowerShell uses parameter validation)
- Input file doesn't have `.v2cp` extension
- Output file doesn't have `.zip` extension
- Input file doesn't exist
- No `<v2cp>` tags found in input file
- Base64 decoding fails (invalid base64 data)
- File I/O errors
- User declines to proceed when safety warnings are triggered
- User declines to proceed when no .v2c files are found

## Testing

### Shell Script Testing

Test with the provided sample file:

```bash
./v2cp_decode.sh sample.v2cp test_output.zip
```

Verify the output:
```bash
file test_output.zip
unzip -l test_output.zip
```

### PowerShell Script Testing

Test with the provided sample file:

```powershell
.\v2cp_decode.ps1 sample.v2cp test_output.zip
```

Verify the output (Windows):
```powershell
Get-ItemProperty test_output.zip | Select-Object Name, Length
Expand-Archive test_output.zip -DestinationPath temp -Force
Get-ChildItem temp
```

Verify the output (PowerShell Core on Unix):
```powershell
file test_output.zip
Expand-Archive test_output.zip -DestinationPath temp -Force
Get-ChildItem temp
```

### Test Error Conditions

**Wrong extensions:**
```bash
# Shell
./v2cp_decode.sh sample.txt output.zip        # Error: wrong input extension
./v2cp_decode.sh sample.v2cp output.txt       # Error: wrong output extension

# PowerShell
.\v2cp_decode.ps1 sample.txt output.zip       # Error: wrong input extension  
.\v2cp_decode.ps1 sample.v2cp output.txt      # Error: wrong output extension
```

**Missing file:**
```bash
# Shell
./v2cp_decode.sh missing.v2cp output.zip      # Error: file not found

# PowerShell
.\v2cp_decode.ps1 missing.v2cp output.zip     # Error: file not found
```

## License

This script is provided as-is for educational and utility purposes.