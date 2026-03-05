# Integration Files for nf-core/mag v5.4.0

This folder contains the modified nf-core/mag files with nanomotif integration.

## Files Included

### 1. `workflows/mag.nf`
Main nf-core/mag workflow with nanomotif module integration.

**Key Changes:**
- Added import for `NANOMOTIF_MOTIF_DISCOVERY` module
- Added conditional execution block (lines ~415-430) checking:
  - `if (params.run_nanomotif && params.nanomotif_pileup)`
- Module receives: assembly, pileup, contig-bin mapping
- Output fed to optional contamination detection
- Final BIN_QC receives filtered/unfiltered bins based on nanomotif settings

### 2. `nextflow.config`
Main configuration file with new nanomotif parameters.

**New Parameters Added:**
```groovy
params {
    run_nanomotif = false
    nanomotif_pileup = null
    nanomotif_contamination = false
    nanomotif_min_motif_score = 1.0
    nanomotif_methylation_threshold = 0.7
}
```

## How to Use These Files

### Option 1: Use with Pre-Extracted Methylation (Recommended)

```bash
# Prepare your data
nextflow run nf-core/mag \
    --input samplesheet.csv \
    --outdir results \
    --run_nanomotif true \
    --nanomotif_pileup "methylation_sites/methyl_*.tsv.gz" \
    -c conf/methylation_preprocessing.config
```

### Option 2: Integrate into Your nf-core/mag Installation

```bash
# Copy files to your nf-core/mag installation
cp workflows/mag.nf /path/to/nf-core/mag/workflows/
cp nextflow.config /path/to/nf-core/mag/

# Ensure nanomotif module is in place
cp -r ../modules/local/nanomotif /path/to/nf-core/mag/modules/local/

# Run with modified pipeline
nextflow run /path/to/nf-core/mag \
    --input samplesheet.csv \
    --run_nanomotif true \
    --nanomotif_pileup "methylation.tsv.gz"
```

## Integration Points

### In `mag.nf`

**Import statement (line ~8):**
```groovy
include { NANOMOTIF_MOTIF_DISCOVERY } from '../modules/local/nanomotif/main'
```

**Execution block (line ~415-430):**
```groovy
if (params.run_nanomotif && params.nanomotif_pileup) {
    ch_nanomotif = ch_input_for_postbinning
        .combine(
            channel.fromPath(params.nanomotif_pileup)
                .map { f ->
                    def sample = f.simpleName.replaceAll('methyl_', '')
                    [sample, f]
                }
        )
    
    NANOMOTIF_MOTIF_DISCOVERY(ch_nanomotif)
    
    ch_input_for_binnqc = params.nanomotif_contamination ?
        NANOMOTIF_MOTIF_DISCOVERY.out.filtered_bins :
        ch_input_for_postbinning
}
```

### In `nextflow.config`

```groovy
// Nanomotif parameters
run_nanomotif = false
nanomotif_pileup = null
nanomotif_contamination = false
nanomotif_min_motif_score = 1.0
nanomotif_methylation_threshold = 0.7
```

## Module Requirements

The nanomotif module should be located at:
```
modules/local/nanomotif/
├── main.nf
└── environment.yml
```

Both files are included in this repository (see `../modules/local/nanomotif/`).

## Testing

To test the integration:

```bash
# Test with nanomotif enabled
nextflow run . \
    --input test_samplesheet.csv \
    --outdir test_results \
    --run_nanomotif true \
    --nanomotif_pileup "test_data/methyl_*.tsv.gz" \
    -c conf/test_comparison_with_nanomotif.config

# Test without nanomotif (control)
nextflow run . \
    --input test_samplesheet.csv \
    --outdir test_results_control \
    --run_nanomotif false \
    -c conf/test_comparison_no_nanomotif.config
```

## Troubleshooting

### "Module NANOMOTIF_MOTIF_DISCOVERY not found"
- Ensure `modules/local/nanomotif/main.nf` exists
- Check that the import path is correct: `../modules/local/nanomotif/main`

### "Parameter nanomotif_pileup not found"
- Verify `nextflow.config` includes the new parameters
- Check parameter spelling (case-sensitive)

### "Execution hangs after assembly"
- Verify nanomotif module is executable
- Check methylation TSV files exist and are readable
- Review logs in `.nextflow.log`

## Comparison with Original nf-core/mag

These files represent **minimal changes** to nf-core/mag:

1. One additional `include` statement for the nanomotif module
2. Five new parameters in configuration
3. One conditional execution block (~15 lines)
4. Optional contamination filtering before BIN_QC

All other nf-core/mag functionality remains unchanged.

---

**nf-core/mag Version:** 5.4.0  
**Integration Date:** March 2026  
**Nanomotif Version:** 1.2.2
