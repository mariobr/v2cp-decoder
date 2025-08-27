#!/bin/sh

# v2cp_decode.sh - Decode v2cp files by extracting and base64 decoding content between <v2cp> tags

# Safety configuration - modify these values to adjust security thresholds
MAX_FILES=1000              # Maximum number of files allowed in ZIP archive (count)
MAX_SIZE_BYTES=10485760     # Maximum uncompressed size allowed (bytes) - 10MB default

usage() {
    echo "Usage: $0 input.v2cp output.zip"
    echo "  input.v2cp  - Input XML file containing base64 encoded data between <v2cp> tags"
    echo "  output.zip  - Output file for decoded binary data"
    exit 1
}

# Check for correct number of arguments
if [ $# -ne 2 ]; then
    echo "Error: Expected 2 arguments, got $#"
    usage
fi

INPUT_FILE="$1"
OUTPUT_FILE="$2"

# Check input file extension
case "$INPUT_FILE" in
    *.v2cp) ;;
    *) echo "Error: Input file must have .v2cp extension"; exit 1 ;;
esac

# Check output file extension
case "$OUTPUT_FILE" in
    *.zip) ;;
    *) echo "Error: Output file must have .zip extension"; exit 1 ;;
esac

# Check if input file exists
if [ ! -f "$INPUT_FILE" ]; then
    echo "Error: Input file '$INPUT_FILE' does not exist"
    exit 1
fi

# Extract content between <v2cp> and </v2cp> tags
# Using sed to extract only the content between the tags
ENCODED_DATA=$(sed -n 's/.*<v2cp>\(.*\)<\/v2cp>.*/\1/p' "$INPUT_FILE" | tr -d '\n' | tr -d ' ')

# Check if v2cp tags were found
if [ -z "$ENCODED_DATA" ]; then
    echo "Error: No <v2cp> tags found in input file"
    exit 1
fi

# Decode base64 data and save to output file
if command -v base64 > /dev/null 2>&1; then
    # Use base64 command (available on most systems)
    echo "$ENCODED_DATA" | base64 -d > "$OUTPUT_FILE"
else
    echo "Error: base64 command not found"
    exit 1
fi

# Check if decoding was successful
if [ $? -ne 0 ] || [ ! -s "$OUTPUT_FILE" ]; then
    echo "Error: Failed to decode base64 data"
    rm -f "$OUTPUT_FILE"
    exit 1
fi

# Safety checks - analyze ZIP file contents before proceeding
if command -v unzip > /dev/null 2>&1; then
    # Get ZIP file summary (last line with totals)
    ZIP_SUMMARY=$(unzip -l "$OUTPUT_FILE" 2>/dev/null | tail -n 1)
    
    # Extract file count from summary line (format: "    10506                     1 file")
    FILE_COUNT=$(echo "$ZIP_SUMMARY" | awk '{for(i=1;i<=NF;i++) if($i~/^[0-9]+$/ && $(i+1)=="file" || $(i+1)=="files") print $i}')
    if [ -n "$FILE_COUNT" ] && [ "$FILE_COUNT" -gt "$MAX_FILES" ] 2>/dev/null; then
        echo "WARNING: ZIP file contains $FILE_COUNT files, which is unusually large (>$MAX_FILES files)."
        echo "This could indicate a zip bomb or other malicious content."
        printf "Do you want to proceed? [y/N]: "
        read -r RESPONSE
        case "$RESPONSE" in
            [yY]|[yY][eE][sS])
                echo "Proceeding with extraction..."
                ;;
            *)
                echo "Operation cancelled by user."
                rm -f "$OUTPUT_FILE"
                exit 1
                ;;
        esac
    fi

    # Extract uncompressed size from summary line (first number)
    UNCOMPRESSED_SIZE=$(echo "$ZIP_SUMMARY" | awk '{for(i=1;i<=NF;i++) if($i~/^[0-9]+$/) {print $i; break}}')
    if [ -n "$UNCOMPRESSED_SIZE" ] && [ "$UNCOMPRESSED_SIZE" -gt "$MAX_SIZE_BYTES" ] 2>/dev/null; then
        SIZE_MB=$((UNCOMPRESSED_SIZE / 1048576))
        MAX_SIZE_MB=$((MAX_SIZE_BYTES / 1048576))
        echo "WARNING: ZIP file contents will consume ${SIZE_MB}MB when extracted, which is unusually large (>${MAX_SIZE_MB}MB)."
        echo "This could indicate a zip bomb or other malicious content."
        printf "Do you want to proceed? [y/N]: "
        read -r RESPONSE
        case "$RESPONSE" in
            [yY]|[yY][eE][sS])
                echo "Proceeding with large file..."
                ;;
            *)
                echo "Operation cancelled by user."
                rm -f "$OUTPUT_FILE"
                exit 1
                ;;
        esac
    fi

    # Check if ZIP contains at least one .v2c file
    V2C_COUNT=$(unzip -l "$OUTPUT_FILE" 2>/dev/null | grep -c '\.v2c$')
    if [ "$V2C_COUNT" -eq 0 ]; then
        echo "WARNING: ZIP file does not contain any files with .v2c extension."
        echo "This file is unlikely to be useful as it appears to lack expected content."
        printf "Do you want to proceed anyway? [y/N]: "
        read -r RESPONSE
        case "$RESPONSE" in
            [yY]|[yY][eE][sS])
                echo "Proceeding without .v2c files..."
                ;;
            *)
                echo "Operation cancelled by user."
                rm -f "$OUTPUT_FILE"
                exit 1
                ;;
        esac
    fi
else
    echo "Warning: unzip command not found - skipping safety checks"
fi

echo "Successfully decoded '$INPUT_FILE' to '$OUTPUT_FILE'"