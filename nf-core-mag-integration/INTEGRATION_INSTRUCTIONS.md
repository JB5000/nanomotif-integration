# How to Apply Nanomotif Integration to Your nf-core/mag

This guide shows how to integrate nanomotif modifications into any nf-core/mag v5.4.0 installation.

## Method 1: Copy Files (Recommended)

### Step 1: Backup Original Files

```bash
MAG_DIR="/path/to/your/nf-core/mag"

# Backup original files
cp "$MAG_DIR/workflows/mag.nf" "$MAG_DIR/workflows/mag.nf.backup"
cp "$MAG_DIR/nextflow.config" "$MAG_DIR/nextflow.config.backup"
```

### Step 2: Copy Modified Files

```bash
INTEGRATION_DIR="/path/to/nanomotif-integration"

# Copy modified workflow
cp "$INTEGRATION_DIR/nf-core-mag-integration/workflows/mag.nf" \
   "$MAG_DIR/workflows/mag.nf"

# Copy extended configuration
cat "$INTEGRATION_DIR/nf-core-mag-integration/nextflow.config" \
    >> "$MAG_DIR/nextflow.config"

# Copy nanomotif module
cp -r "$INTEGRATION_DIR/modules/local/nanomotif" \
      "$MAG_DIR/modules/local/"

# Copy configuration templates
cp "$INTEGRATION_DIR/conf/*.config" \
   "$MAG_DIR/conf/"
```

### Step 3: Verify Integration

```bash
# Check module is there
ls -la "$MAG_DIR/modules/local/nanomotif/"

# Check parameters are added
grep "run_nanomotif" "$MAG_DIR/nextflow.config"

# Do a dry-run to verify syntax
nextflow run "$MAG_DIR" --help | grep nanomotif
```

## Method 2: Manual Integration (Advanced)

If you prefer to manually apply changes:

### 2.1 Update `nextflow.config`

Add these lines to your `nextflow.config`:

```groovy
// Nanomotif methylation motif discovery
params {
    run_nanomotif                      = false
    nanomotif_pileup                   = null
    nanomotif_contamination            = false
    nanomotif_min_motif_score          = 1.0
    nanomotif_methylation_threshold    = 0.7
}
```

### 2.2 Update `workflows/mag.nf`

Add this import at the top (with other includes):

```groovy
include { NANOMOTIF_MOTIF_DISCOVERY } from '../modules/local/nanomotif/main'
```

Add this block after the DEPTHS process (around line 415):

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

### 2.3 Copy Nanomotif Module

```bash
mkdir -p "$MAG_DIR/modules/local/nanomotif"

cat > "$MAG_DIR/modules/local/nanomotif/main.nf" << 'EOF'
// [Insert main.nf content from this repository]
EOF

cat > "$MAG_DIR/modules/local/nanomotif/environment.yml" << 'EOF'
// [Insert environment.yml content]
EOF
```

## Method 3: Git Patch (Advanced)

If the repository has git history:

```bash
# Create patch from differences
cd /path/to/nanomotif-integration
git diff upstream/nf-core-mag -- workflows/mag.nf nextflow.config > nanomotif.patch

# Apply patch to your installation
cd /path/to/your/nf-core/mag
patch -p1 < /path/to/nanomotif.patch
```

## Verification Checklist

After integration, verify:

- ✅ `modules/local/nanomotif/main.nf` exists
- ✅ `modules/local/nanomotif/environment.yml` exists
- ✅ `nextflow.config` contains `run_nanomotif` parameter
- ✅ `workflows/mag.nf` contains NANOMOTIF_MOTIF_DISCOVERY import
- ✅ `workflows/mag.nf` contains conditional execution block
- ✅ Dry-run succeeds: `nextflow run . --help | grep nanomotif`

## Running with Integration

### Enable Nanomotif

```bash
nextflow run /path/to/nf-core/mag \
    --input samplesheet.csv \
    --outdir results \
    --run_nanomotif true \
    --nanomotif_pileup "methylation_sites/methyl_*.tsv.gz"
```

### Disable Nanomotif (Default)

```bash
nextflow run /path/to/nf-core/mag \
    --input samplesheet.csv \
    --outdir results
    # run_nanomotif defaults to false - no changes
```

## Troubleshooting

### Error: "Module NANOMOTIF_MOTIF_DISCOVERY not found"

```bash
# Check module file exists
ls -la modules/local/nanomotif/main.nf

# Check import path matches directory structure
grep "NANOMOTIF_MOTIF_DISCOVERY" workflows/mag.nf
```

### Error: "Unknown parameter: run_nanomotif"

```bash
# Check parameter is in config
grep "run_nanomotif" nextflow.config

# Verify config syntax
nextflow config -flat 2>&1 | grep nanomotif
```

### Workflow hangs after assembly

```bash
# Check methylation files are accessible
ls -la methylation_sites/methyl_*.tsv.gz

# Verify Nextflow can read files
nextflow config --help | grep pattern

# Review Nextflow log
tail -100 .nextflow.log
```

## Reverting Integration

If you need to revert to the original nf-core/mag:

```bash
# Restore backup
cp "$MAG_DIR/workflows/mag.nf.backup" "$MAG_DIR/workflows/mag.nf"
cp "$MAG_DIR/nextflow.config.backup" "$MAG_DIR/nextflow.config"

# Remove nanomotif module
rm -rf "$MAG_DIR/modules/local/nanomotif"

# Verify revert
nextflow run "$MAG_DIR" --help | grep nanomotif  # Should be empty
```

## Next Steps

1. ✅ Integrate files using Method 1 (recommended)
2. ✅ Verify with checklist above
3. ✅ Prepare methylation TSV files using `batch_extract_methylation.sh`
4. ✅ Create samplesheet.csv with assembly paths
5. ✅ Run pipeline with nanomotif enabled

See `QUICK_START.md` for complete workflow guidance.

---

**Integration Version:** 1.0  
**Compatible with:** nf-core/mag v5.4.0  
**Nanomotif Version:** 1.2.2
