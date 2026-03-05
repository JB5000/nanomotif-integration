# Methylation Extraction Workflow

Complete pipeline from POD5 → Dorado basecalling → Methylation TSV → nf-core/mag

## Overview

```
POD5 files (demultiplexed by barcode)
    ↓
[Dorado basecalling with modified-bases]
    ↓
BAM files (1 per barcode, with MM/ML tags)
    ↓
[batch_extract_methylation.sh]
    ↓
TSV.gz files (lightweight methylation sites)
    ↓
[nf-core/mag with nanomotif]
```

## Step 1: Dorado Basecalling

### Installation
```bash
# If not already installed
pip install ont-dorado
```

### Basecalling with Methylation Tags

```bash
#!/bin/bash
# basecall_with_methylation.sh

POD5_DIR="/path/to/pod5/files"
OUTPUT_DIR="./basecalled_bams"
MODEL="dna_r10.4.1_e8.2_400bps_sup@v4.2.0"  # Latest model with 5mC support

mkdir -p "$OUTPUT_DIR"

# Run Dorado with all three methylation types
dorado basecaller "$MODEL" \
    --modified-bases 5mCG_5hmCG,6mA,4mC_5mC \
    --emit-fastq \  # Set FALSE if you only want BAM
    "$POD5_DIR" \
    > "$OUTPUT_DIR/basecalled.bam"

# Alternatively, if you have POD5 files per-barcode directory:
for barcode_dir in "$POD5_DIR"/barcode*/; do
    if [[ -d "$barcode_dir" ]]; then
        barcode=$(basename "$barcode_dir")
        dorado basecaller "$MODEL" \
            --modified-bases 5mCG_5hmCG,6mA,4mC_5mC \
            "$barcode_dir" \
            > "$OUTPUT_DIR/${barcode}.bam"
    fi
done

# Index BAM files for faster access
for bam in "$OUTPUT_DIR"/*.bam; do
    samtools index "$bam"
done
```

### Important Notes

- **Model choice:** Use `sup` (high-accuracy) or `hac` (balanced) models - both support modified bases
- **Modified bases:** `5mCG_5hmCG,6mA,4mC_5mC` captures all three methylation types
- **Output:** BAM with `MM` (modification probabilities) and `ML` (modification likelihood) tags
- **File size:** Expect ~10-50GB per sample depending on read count and depth

## Step 2: Extract Methylation Sites

### Automatic Batch Processing

```bash
# Make script executable
chmod +x batch_extract_methylation.sh

# Process all BAMs in directory
./batch_extract_methylation.sh \
    ./basecalled_bams \
    ./methylation_sites \
    0.7  # min_probability threshold
```

### Manual Single Sample

```bash
# Process one BAM
python3 extract_methylation_sites.py \
    basecalled_bams/barcode001.bam \
    methylation_sites/methyl_barcode001.tsv.gz \
    --min-prob 0.7 \
    --verbose
```

### Output Format

TSV.gz file with columns:
```
ref_id              # Contig/chromosome ID
position            # Genomic position
base                # A or C (the modified base)
methyl_type         # 6mA, 4mC, or 5mC
probability         # 0.0-1.0 (confidence score)
```

Example:
```
contig_001  1024    A    6mA    0.95
contig_001  1025    C    5mC    0.87
contig_002  512     A    6mA    0.72
contig_002  515     C    4mC    0.91
```

### Performance & Compression

| BAM Size | TSV Size | Compression |
|----------|----------|-------------|
| 5 GB     | 150 MB   | 97%         |
| 20 GB    | 600 MB   | 97%         |
| 50 GB    | 1.5 GB   | 97%         |

Extraction speed: ~500k-1M reads/minute (varies by system)

## Step 3: Prepare Assembly & Metadata

For each barcode, you need:

```
sample_001/
├── assembly.fa           # Assembly (from metaSPAdes, MEGAHIT, etc)
├── methyl_sites.tsv.gz   # Output from step 2
└── contig_mapping.tsv    # (Optional) Maps contigs to bins from earlier analysis
```

## Step 4: Run nf-core/mag with Nanomotif

### Option A: With Pre-Computed Methylation (Recommended)

```bash
# Using TSV files directly
nextflow run nf-core/mag \
    --input samplesheet.csv \
    --outdir results \
    --assembly_type "meta" \
    --run_nanomotif true \
    --nanomotif_methylation_file methylation_sites/methyl_barcode*.tsv.gz \
    -c conf/test_comparison_with_nanomotif.config
```

### Option B: Full Workflow (assembly + methylation + nanomotif)

```bash
nextflow run nf-core/mag \
    --input samplesheet.csv \
    --outdir results \
    --assembly_type "meta" \
    --run_nanomotif true \
    -c conf/full_pipeline_with_methylation.config
```

## Workflow Architecture Decision

### Separate Basecalling ✓ Recommended
- **Pros:** Basecalling runs once, BAM is reusable for multiple analyses
- **Cons:** Requires manual staging of input files
- **Storage:** Only keep TSV, discard BAM after extraction (or archive)

### Integrated in Pipeline ✗ Not Recommended (Yet)
- Would require POD5 as pipeline input
- Dorado adds 20-40h per sample - huge bottleneck
- Better to run outside, feed BAM/TSV to pipeline

## File Space Management

### Recommended Workflow (Minimal Storage)

```bash
# After basecalling
./batch_extract_methylation.sh ./basecalled_bams ./methylation_sites 0.7

# Delete BAM files (keep only TSV)
rm -f basecalled_bams/*.bam*

# Keep only: assembly.fa + methyl.tsv.gz for nf-core/mag
# Space per sample: ~500 MB (assembly) + ~200 MB (methyl TSV)
```

### Alternative (Full Archival)

```bash
# Keep everything for reproducibility
tar czf basecalled_bams.tar.gz basecalled_bams/*.bam
rm basecalled_bams/*.bam
# Later: tar xzf basecalled_bams.tar.gz to recover if needed
```

## Troubleshooting

### "pysam not installed"
```bash
pip install pysam
# Or with conda:
conda install -c bioconda pysam
```

### "No MM/ML tags in BAM"
- Basecalling was done **without** `--modified-bases` flag
- Re-run Dorado with: `--modified-bases 5mCG_5hmCG,6mA,4mC_5mC`
- **Cannot recover** methylation from BAM that lacks it

### "Very small TSV output"
- Low coverage regions / few reads aligned to contigs
- Normal for sparse metagenomes
- Nanomotif will work with available sites

### "Extraction takes very long"
- Expected for large BAMs (50GB+ files)
- Can parallelize over multiple BAMs simultaneously
- Consider running on HPC cluster or with `nohup`

## Integration with nf-core/mag

Once methylation TSVs are ready, nf-core/mag module expects:

```groovy
// In nextflow.config or command line
params {
    run_nanomotif = true
    nanomotif_methylation_file = "methylation_sites/methyl_*.tsv.gz"
    nanomotif_min_motif_score = 1.0
    nanomotif_methylation_threshold = 0.7
}
```

The pipeline will:
1. ✓ Load TSVs for each sample
2. ✓ Run nanomotif to discover methylation motifs
3. ✓ Score bins/contigs based on motif enrichment
4. ✓ FLAG contaminated contigs (optional)
5. ✓ Feed results to BIN_QC for final quality assessment

## Next Steps

1. **Run basecalling** with `--modified-bases` flag (Dorado)
2. **Extract methylation** with batch script
3. **Archive BAMs** (optional, to save space)
4. **Prepare samplesheet** for nf-core/mag
5. **Run pipeline** with `--run_nanomotif true`

---

**Questions?** Check the nanomotif paper or nf-core/mag documentation.
