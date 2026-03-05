# Workflow Rápido: POD5 → Methylation TSV → nf-core/mag

## 📋 Resumo do Processo

```
POD5 files (com barcodes)
    ↓
[Dorado basecalling] ← SEU COMPUTADOR (HPC?)
    ↓
BAM files (1 por barcode + methylation tags)
    ↓
[extract_methylation_sites.py × N] ← SCRIPTS AQUI
    ↓
TSV comprimido (methyl_*.tsv.gz) ← LEVE (~200MB por amostra)
    ↓
[nf-core/mag + nanomotif] ← PIPELINE
    ↓
MAGs com análise de motifs de methylation
```

## 🚀 Passo 1: Basecalling com Methylation

Depois de ter os POD5 files:

```bash
#!/bin/bash
# Corre isto no teu computador onde tens Dorado instalado

POD5_DIR="/caminho/para/pod5"
OUT_DIR="basecalled_bams"

mkdir -p "$OUT_DIR"

# IMPORTANTE: --modified-bases com os 3 tipos de metilação
dorado basecaller dna_r10.4.1_e8.2_400bps_sup@v4.2.0 \
    --modified-bases 5mCG_5hmCG,6mA,4mC_5mC \
    "$POD5_DIR" \
    > "$OUT_DIR/all_reads.bam"

# Opcional: demultiplexar se queres 1 BAM por barcode
dorado demux --kit-name EXP-NBD196 "$OUT_DIR/all_reads.bam" -o "$OUT_DIR/"

# Indexar os BAMs
for bam in "$OUT_DIR"/*.bam; do
    samtools index "$bam"
done
```

**Tempo esperado:** 20-40 horas por flowcell (bastante, mas faz-se uma única vez)

---

## 🔧 Passo 2: Extrair Methylation Sites

Depois de teres os BAMs:

```bash
# Ir ao diretório onde estão os scripts
cd /home/jonyb/python_folder/nanomotif_integration

# Verificar se tens pysam instalado (required)
pip install pysam

# Correr o batch processor (processa TODOS os BAMs de uma vez)
./batch_extract_methylation.sh \
    /caminho/para/basecalled_bams \
    ./methylation_sites \
    0.7
```

### Output

```
methylation_sites/
├── methyl_barcode001.tsv.gz    (150 MB)
├── methyl_barcode002.tsv.gz    (200 MB)
├── methyl_barcode003.tsv.gz    (120 MB)
└── ...
```

**Tempo esperado:** ~30 minutos para 5 amostras (processamento rápido)

**Cada ficheiro TSV contém:**
```
ref_id | position | base | methyl_type | probability
=====================================================
contig_001 | 1024 | A | 6mA | 0.95
contig_001 | 1025 | C | 5mC | 0.87
contig_002 | 512 | A | 6mA | 0.72
...
```

---

## 💾 Passo 3: Liberar Espaço (Opcional)

Os BAMs são agora dispensáveis:

```bash
# OPÇÃO A: Eliminar completamente (economiza ~50GB por amostra)
rm -rf basecalled_bams/*.bam
rm -rf basecalled_bams/*.bam.bai

# OPÇÃO B: Arquivar para backup (se quiseres reutilizar depois)
tar czf basecalled_bams.tar.gz basecalled_bams/*.bam
rm basecalled_bams/*.bam
```

**Espaço ganho:** ~97% de compressão (BAM 50GB → TSV 1.5GB)

---

## 🧬 Passo 4: Preparar Dados para nf-core/mag

Organiza a tua pasta assim:

```
projeto/
├── assemblies/
│   ├── sample_001.fa           (assembly FASTA)
│   ├── sample_002.fa
│   └── ...
│
├── methylation_sites/
│   ├── methyl_barcode001.tsv.gz
│   ├── methyl_barcode002.tsv.gz
│   └── ...
│
└── samplesheet.csv
```

**File samplesheet.csv:**
```csv
sample,assembly,methylation_file
sample_001,assemblies/sample_001.fa,methylation_sites/methyl_barcode001.tsv.gz
sample_002,assemblies/sample_002.fa,methylation_sites/methyl_barcode002.tsv.gz
```

---

## 🏃 Passo 5: Correr nf-core/mag com Nanomotif

```bash
# Em qualquer diretório, com nextflow/nf-core/mag instalado

cd /home/jonyb/python_folder/nanomotif_integration/upstream/nf-core-mag

nextflow run . \
    --input /caminho/para/samplesheet.csv \
    --outdir ./results \
    --assembly_type meta \
    --run_nanomotif true \
    --nanomotif_methylation_file "/caminho/para/methylation_sites/methyl_*.tsv.gz" \
    -c ./conf/methylation_preprocessing.config
```

**Tempo esperado:** 4-8 horas (assembly + binning + nanomotif analysis)

---

## 📊 Output Final

```
results/
├── assembly/
│   ├── sample_001_assembly.fa
│   └── ...
│
├── binning/
│   ├── sample_001_bins.tar.gz
│   └── ...
│
├── nanomotif/
│   ├── sample_001_motifs.tsv      (motifs descobertos)
│   ├── sample_001_bin_motifs.tsv  (methylation por bin)
│   └── ...
│
└── qc/
    ├── checkm_results.txt
    ├── gunc_results.txt
    └── ...
```

---

## 🔍 Verificação Rápida

Verificar se tudo está bem:

```bash
# 1. BAMs têm methylation tags?
samtools view -h basecalled_bams/sample_001.bam | head -50 | grep -i MM

# 2. TSV foi gerado?
zcat methylation_sites/methyl_barcode001.tsv.gz | head -5

# 3. Quantos sites por amostra?
for f in methylation_sites/*.tsv.gz; do
    echo "$f: $(zcat $f | wc -l) linhas"
done
```

---

## ⚠️ Troubleshooting

| Erro | Solução |
|------|---------|
| "ModuleNotFoundError: pysam" | `pip install pysam` |
| "No MM/ML tags in BAM" | Re-fazer basecalling COM `--modified-bases` |
| "TSV file is empty" | Verificar se assembly.fa tem contigs correspondentes |
| "Pipeline runs slow" | Normal, assembly é o step mais caro. Usa HPC se possível |

---

## 📈 Próximos Passos Após Pipeline

1. **Interpretar resultados de nanomotif**
   - Quais motifs foram descobertos?
   - Qual é a distribuição por bin?
   - Há contaminantes flaggados?

2. **Usar os bins de qualidade**
   - MAGs com nanomotif score alto = bins mais puros
   - Filtrar bins com baixa confiança

3. **Análise downstream**
   - Anotação funcional (prokka, eggnog)
   - Análise comparativa (MASH, ANI)
   - Estudos de plasmídeos (MOB-suite)

---

**Dúvidas?** Check `METHYLATION_EXTRACTION_GUIDE.md` para mais detalhe técnico.
