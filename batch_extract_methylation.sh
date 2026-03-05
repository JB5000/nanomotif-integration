#!/bin/bash
#
# Batch process basecalled BAM files to extract methylation sites
# Automatically processes all BAMs in input directory (1 per barcode)
# 
# Usage:
#    ./batch_extract_methylation.sh <input_bam_dir> <output_dir> [min_probability]
#
# Example:
#    ./batch_extract_methylation.sh ./basecalled_bams ./methylation_sites 0.7

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Validate arguments
if [[ $# -lt 2 ]]; then
    echo "Usage: $0 <input_bam_dir> <output_dir> [min_probability]"
    echo ""
    echo "Arguments:"
    echo "  input_bam_dir      Directory containing basecalled BAM files (one per barcode)"
    echo "  output_dir         Output directory for methylation TSV files"
    echo "  min_probability    Minimum confidence threshold (default: 0.7)"
    echo ""
    echo "Example:"
    echo "  $0 ./basecalled_bams ./methylation_sites 0.75"
    exit 1
fi

INPUT_DIR="$1"
OUTPUT_DIR="$2"
MIN_PROB="${3:-0.7}"

# Validate input directory
if [[ ! -d "$INPUT_DIR" ]]; then
    echo -e "${RED}Error: Input directory not found: $INPUT_DIR${NC}"
    exit 1
fi

# Create output directory
mkdir -p "$OUTPUT_DIR"

# Count BAM files
BAM_COUNT=$(find "$INPUT_DIR" -type f -name "*.bam" | wc -l)

if [[ $BAM_COUNT -eq 0 ]]; then
    echo -e "${RED}Error: No BAM files found in $INPUT_DIR${NC}"
    exit 1
fi

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Batch Methylation Site Extraction${NC}"
echo -e "${BLUE}========================================${NC}"
echo "Input directory:    $INPUT_DIR"
echo "Output directory:   $OUTPUT_DIR"
echo "Min probability:    $MIN_PROB"
echo "BAM files found:    $BAM_COUNT"
echo ""

# Get path to extraction script
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
EXTRACTION_SCRIPT="$SCRIPT_DIR/extract_methylation_sites.py"

if [[ ! -f "$EXTRACTION_SCRIPT" ]]; then
    echo -e "${RED}Error: Extraction script not found: $EXTRACTION_SCRIPT${NC}"
    exit 1
fi

# Check Python availability
if ! command -v python3 &> /dev/null; then
    echo -e "${RED}Error: python3 not found. Install Python 3.8+ with pysam.${NC}"
    exit 1
fi

# Check pysam installation
if ! python3 -c "import pysam" 2>/dev/null; then
    echo -e "${RED}Error: pysam not installed. Install with: pip install pysam${NC}"
    exit 1
fi

echo -e "${BLUE}Starting extraction...${NC}"
echo ""

PROCESSED=0
FAILED=0
START_TIME=$(date +%s)

# Process each BAM file
for bam_file in "$INPUT_DIR"/*.bam; do
    if [[ ! -f "$bam_file" ]]; then
        continue
    fi
    
    PROCESSED=$((PROCESSED + 1))
    
    # Extract barcode from filename (assumes format: *_barcode*.bam or barcode*.bam)
    BASENAME=$(basename "$bam_file" .bam)
    
    # Extract just the barcode part (flexible pattern matching)
    BARCODE=$(echo "$BASENAME" | grep -oE 'barcode[0-9]+|BC[0-9]+|[0-9]{3,}' | head -1 || echo "$BASENAME")
    
    OUTPUT_FILE="$OUTPUT_DIR/methyl_${BARCODE}.tsv.gz"
    
    echo -e "${BLUE}[$PROCESSED/$BAM_COUNT]${NC} Processing: $BASENAME"
    echo "  Input:  $bam_file"
    echo "  Output: $OUTPUT_FILE"
    
    if python3 "$EXTRACTION_SCRIPT" "$bam_file" "$OUTPUT_FILE" --min-prob "$MIN_PROB" 2>&1 | tail -5; then
        if [[ -f "$OUTPUT_FILE" ]]; then
            SIZE=$(du -h "$OUTPUT_FILE" | cut -f1)
            echo -e "${GREEN}  ✓ Success (${SIZE})${NC}"
        else
            echo -e "${RED}  ✗ Failed: Output file not created${NC}"
            FAILED=$((FAILED + 1))
        fi
    else
        echo -e "${RED}  ✗ Failed: Extraction error${NC}"
        FAILED=$((FAILED + 1))
    fi
    
    echo ""
done

# Final statistics
END_TIME=$(date +%s)
ELAPSED=$((END_TIME - START_TIME))
SUCCEEDED=$((PROCESSED - FAILED))

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Summary${NC}"
echo -e "${BLUE}========================================${NC}"
echo "Total processed:  $PROCESSED"
echo "Succeeded:        ${GREEN}$SUCCEEDED${NC}"
echo "Failed:           $([ $FAILED -eq 0 ] && echo -e "${GREEN}" || echo -e "${RED}")$FAILED${NC}"
echo "Elapsed time:     ${ELAPSED}s"
echo ""
echo "Output files:"
ls -lh "$OUTPUT_DIR"/*.tsv.gz 2>/dev/null | awk '{print "  " $9 " (" $5 ")"}'

if [[ $FAILED -eq 0 ]]; then
    echo -e "${GREEN}✓ All extractions completed successfully!${NC}"
    exit 0
else
    echo -e "${RED}✗ Some extractions failed. Check logs above.${NC}"
    exit 1
fi
