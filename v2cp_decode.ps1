#!/usr/bin/env pwsh

<#
.SYNOPSIS
    Decode v2cp files by extracting and base64 decoding content between XML tags.

.DESCRIPTION
    The v2cp_decode.ps1 script processes XML files with .v2cp extension that contain 
    base64-encoded binary data wrapped in <v2cp> tags. It extracts this encoded data, 
    decodes it from base64, and saves the resulting binary data to a ZIP file.

.PARAMETER InputFile
    Input XML file containing base64 encoded data between <v2cp> tags (must have .v2cp extension)

.PARAMETER OutputFile
    Output file for decoded binary data (must have .zip extension)

.EXAMPLE
    .\v2cp_decode.ps1 sample.v2cp output.zip
    
.EXAMPLE
    .\v2cp_decode.ps1 -InputFile sample.v2cp -OutputFile decoded_data.zip
#>

param(
    [Parameter(Mandatory=$true, Position=0)]
    [string]$InputFile,
    
    [Parameter(Mandatory=$true, Position=1)]
    [string]$OutputFile
)

# Safety configuration - modify these values to adjust security thresholds
$MAX_FILES = 1000               # Maximum number of files allowed in ZIP archive (count)
$MAX_SIZE_BYTES = 10 * 1024 * 1024  # Maximum uncompressed size allowed (bytes) - 10MB default

function Show-Usage {
    Write-Host "Usage: .\v2cp_decode.ps1 input.v2cp output.zip"
    Write-Host "  input.v2cp  - Input XML file containing base64 encoded data between <v2cp> tags"
    Write-Host "  output.zip  - Output file for decoded binary data"
    exit 1
}

# Check input file extension
if (-not [string]::Equals([System.IO.Path]::GetExtension($InputFile), '.v2cp', [System.StringComparison]::OrdinalIgnoreCase)) {
    Write-Error "Error: Input file must have .v2cp extension"
    exit 1
}

# Check output file extension
if (-not [string]::Equals([System.IO.Path]::GetExtension($OutputFile), '.zip', [System.StringComparison]::OrdinalIgnoreCase)) {
    Write-Error "Error: Output file must have .zip extension"
    exit 1
}

# Check if input file exists
if (-not (Test-Path $InputFile)) {
    Write-Error "Error: Input file '$InputFile' does not exist"
    exit 1
}

try {
    # Read the XML file content
    $xmlContent = Get-Content -Path $InputFile -Raw
    
    # Extract content between <v2cp> and </v2cp> tags using regex
    $regex = '<v2cp>(.*?)</v2cp>'
    $match = [regex]::Match($xmlContent, $regex, [System.Text.RegularExpressions.RegexOptions]::Singleline)
    
    if (-not $match.Success) {
        Write-Error "Error: No <v2cp> tags found in input file"
        exit 1
    }
    
    # Get the base64 encoded data and remove whitespace
    $encodedData = $match.Groups[1].Value -replace '\s', ''
    
    if ([string]::IsNullOrEmpty($encodedData)) {
        Write-Error "Error: No data found between <v2cp> tags"
        exit 1
    }
    
    # Decode base64 data
    $decodedBytes = [System.Convert]::FromBase64String($encodedData)
    
    # Write decoded data to output file
    [System.IO.File]::WriteAllBytes($OutputFile, $decodedBytes)
    
    # Safety checks - analyze ZIP file contents before proceeding
    try {
        Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction Stop
        $zipArchive = [System.IO.Compression.ZipFile]::OpenRead($OutputFile)
        
        try {
            # Check number of files in ZIP
            $fileCount = $zipArchive.Entries.Count
            if ($fileCount -gt $MAX_FILES) {
                Write-Warning "ZIP file contains $fileCount files, which is unusually large (>$MAX_FILES files)."
                Write-Warning "This could indicate a zip bomb or other malicious content."
                $response = Read-Host "Do you want to proceed? [y/N]"
                if ($response -notmatch '^[yY]([eE][sS])?$') {
                    Write-Host "Operation cancelled by user."
                    Remove-Item $OutputFile -Force -ErrorAction SilentlyContinue
                    exit 1
                }
                Write-Host "Proceeding with extraction..."
            }
            
            # Check uncompressed size of ZIP contents
            $totalUncompressedSize = ($zipArchive.Entries | Measure-Object -Property Length -Sum).Sum
            
            if ($totalUncompressedSize -gt $MAX_SIZE_BYTES) {
                $sizeMB = [Math]::Round($totalUncompressedSize / (1024 * 1024), 2)
                $maxSizeMB = [Math]::Round($MAX_SIZE_BYTES / (1024 * 1024), 2)
                Write-Warning "ZIP file contents will consume ${sizeMB}MB when extracted, which is unusually large (>${maxSizeMB}MB)."
                Write-Warning "This could indicate a zip bomb or other malicious content."
                $response = Read-Host "Do you want to proceed? [y/N]"
                if ($response -notmatch '^[yY]([eE][sS])?$') {
                    Write-Host "Operation cancelled by user."
                    Remove-Item $OutputFile -Force -ErrorAction SilentlyContinue
                    exit 1
                }
                Write-Host "Proceeding with large file..."
            }
            
            # Check if ZIP contains at least one .v2c file
            $v2cFiles = $zipArchive.Entries | Where-Object { $_.Name -match '\.v2c$' }
            if ($v2cFiles.Count -eq 0) {
                Write-Warning "ZIP file does not contain any files with .v2c extension."
                Write-Warning "This file is unlikely to be useful as it appears to lack expected content."
                $response = Read-Host "Do you want to proceed anyway? [y/N]"
                if ($response -notmatch '^[yY]([eE][sS])?$') {
                    Write-Host "Operation cancelled by user."
                    Remove-Item $OutputFile -Force -ErrorAction SilentlyContinue
                    exit 1
                }
                Write-Host "Proceeding without .v2c files..."
            }
        }
        finally {
            $zipArchive.Dispose()
        }
    } catch {
        Write-Warning "Could not analyze ZIP file contents - skipping safety checks: $($_.Exception.Message)"
    }
    
    Write-Host "Successfully decoded '$InputFile' to '$OutputFile'"
    
} catch [System.FormatException] {
    Write-Error "Error: Invalid base64 data format"
    # Clean up output file on failure
    if (Test-Path $OutputFile) {
        Remove-Item $OutputFile -Force
    }
    exit 1
} catch {
    Write-Error "Error: Failed to decode v2cp file - $($_.Exception.Message)"
    # Clean up output file on failure
    if (Test-Path $OutputFile) {
        Remove-Item $OutputFile -Force
    }
    exit 1
}