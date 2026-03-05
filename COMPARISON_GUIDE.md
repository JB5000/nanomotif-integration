# 🧬 Como Correr o Teste Comparativo: nf-core/mag Com vs Sem Nanomotif

## 📋 O Que Vai Ser Testado

Vais correr o nf-core/mag **duas vezes** com os mesmos dados:

1. **SEM Nanomotif** (baseline) - Workflow normal
2. **COM Nanomotif** - Com análise de metilação

Depois comparas os resultados para ver a diferença nos MAGs.

---

## ⚡ Quick Start (Método Mais Fácil)

```bash
cd /home/jonyb/python_folder/nanomotif_integration

# Script automatizado - faz tudo
./RUN_COMPARISON_TEST.sh
```

Escolhe opção **1** (teste completo) e espera ~30-60 minutos.

---

## 🔧 Método Manual (Passo a Passo)

### Pré-requisitos

```bash
# 1. Ter Nextflow instalado
nextflow -version  # deve mostrar versão >= 23.04

# 2. Ter Docker ou Conda
docker --version
# ou
conda --version

# 3. Verificar que o pileup existe
ls -lh /home/jonyb/python_folder/nanomotif_integration/upstream/nanomotif/nanomotif/datasets/geobacillus-plasmids.pileup.bed
```

### Passo 1: Correr SEM Nanomotif (baseline)

```bash
cd /home/jonyb/python_folder/nanomotif_integration/upstream/nf-core-mag

nextflow run main.nf \
    -profile test_comparison_no_nanomotif,docker \
    --outdir results_no_nanomotif \
    -resume

# Tempo estimado: 15-30 minutos
```

**O que faz:**
- Assembly com MEGAHIT
- Binning com MetaBAT2
- QC com BUSCO
- Sem análise de metilação

### Passo 2: Correr COM Nanomotif

```bash
cd /home/jonyb/python_folder/nanomotif_integration/upstream/nf-core-mag

nextflow run main.nf \
    -profile test_comparison_with_nanomotif,docker \
    --outdir results_with_nanomotif \
    --nanomotif_pileup ../nanomotif/nanomotif/datasets/geobacillus-plasmids.pileup.bed \
    -resume

# Tempo estimado: 20-35 minutos
```

**O que faz:**
- Tudo igual ao anterior
- **+ Análise de motivos de metilação**
- **+ Deteção de contaminação baseada em metilação**

---

## 📊 Como Comparar os Resultados

### 1. Número de Bins

```bash
cd /home/jonyb/python_folder/nanomotif_integration/upstream/nf-core-mag

echo "SEM Nanomotif:"
find results_no_nanomotif/GenomeBinning -name "*.fa" | wc -l

echo "COM Nanomotif:"
find results_with_nanomotif/GenomeBinning -name "*.fa" | wc -l
```

### 2. Qualidade dos Bins (BUSCO)

```bash
# SEM Nanomotif
cat results_no_nanomotif/QC/BUSCO/short_summary.*.txt

# COM Nanomotif
cat results_with_nanomotif/QC/BUSCO/short_summary.*.txt
```

### 3. Motivos de Metilação (Apenas COM Nanomotif)

```bash
# Ver motivos identificados
cat results_with_nanomotif/Nanomotif/*/bin-motifs.tsv

# Contar motivos por bin
tail -n +2 results_with_nanomotif/Nanomotif/*/bin-motifs.tsv | wc -l
```

### 4. Contaminação Detetada (Se ativado)

```bash
cat results_with_nanomotif/Nanomotif/*/contamination/bin_contamination.tsv
```

### 5. Comparar Reports HTML

Abre no browser:
- `results_no_nanomotif/multiqc/multiqc_report.html`
- `results_with_nanomotif/multiqc/multiqc_report.html`

---

## 🎯 O Que Esperar

### Diferenças Esperadas

| Aspeto | SEM Nanomotif | COM Nanomotif |
|--------|---------------|---------------|
| **Bins** | Baseado em composição/coverage | Validado por metilação |
| **Contaminação** | Apenas CheckM/BUSCO | + Assinaturas epigenéticas |
| **Plasmídeos** | Muitos não-binned | Possível associação via metilação |
| **Tempo** | ~15-30 min | ~20-35 min (+~25%) |
| **Outputs** | Standard | + motifs.tsv + bin-motifs.tsv |

### Ficheiros de Output Adicionais (COM Nanomotif)

```
results_with_nanomotif/
└── Nanomotif/
    └── megahit-test_sample/
        ├── motifs.tsv           # Todos os motivos
        ├── motifs-scored.tsv    # Motivos com score
        ├── bin-motifs.tsv       # Motivos por bin (PRINCIPAL)
        └── contamination/       # Se ativado
            └── bin_contamination.tsv
```

---

## 🐛 Problemas Comuns

### Erro: "nanomotif_pileup parameter not set"

```bash
# Adicionar no comando:
--nanomotif_pileup /path/to/pileup.bed
```

### Erro: "Docker not found"

```bash
# Usar Conda em vez de Docker:
-profile test_comparison_with_nanomotif,conda
```

### Erro: "Work directory full"

```bash
# Limpar work directories antigos:
rm -rf work/
nextflow clean -f

# Ou especificar outro local:
-work-dir /tmp/nextflow_work
```

### Pipeline muito lento

```bash
# Aumentar CPUs/memória:
--max_cpus 8 --max_memory 16.GB
```

---

## 📈 Análise Avançada

### Comparar Bins Específicos

```bash
# Extrair estatísticas de um bin
grep "bin_001" results_with_nanomotif/Nanomotif/*/bin-motifs.tsv

# Comparar tamanhos de bins
ls -lh results_no_nanomotif/GenomeBinning/MetaBAT2/*.fa
ls -lh results_with_nanomotif/GenomeBinning/MetaBAT2/*.fa
```

### Exportar Comparação para CSV

```bash
# Criar tabela comparativa
echo "Metric,Without_Nanomotif,With_Nanomotif" > comparison.csv
echo "Bins,$(find results_no_nanomotif/GenomeBinning -name '*.fa' | wc -l),$(find results_with_nanomotif/GenomeBinning -name '*.fa' | wc -l)" >> comparison.csv
echo "Motifs,0,$(tail -n +2 results_with_nanomotif/Nanomotif/*/bin-motifs.tsv 2>/dev/null | wc -l)" >> comparison.csv

cat comparison.csv
```

---

## ✅ Checklist de Teste

- [ ] Pré-requisitos verificados (Nextflow, Docker/Conda)
- [ ] Pileup file existe
- [ ] Teste SEM Nanomotif completou
- [ ] Teste COM Nanomotif completou
- [ ] Comparei número de bins
- [ ] Comparei qualidade BUSCO
- [ ] Vi motivos de metilação
- [ ] Verifiquei contaminação detetada
- [ ] Comparei MultiQC reports

---

## 🔄 Refazer Teste

```bash
# Limpar resultados anteriores
cd /home/jonyb/python_folder/nanomotif_integration/upstream/nf-core-mag
rm -rf results_no_nanomotif results_with_nanomotif work/

# Correr de novo
nextflow run main.nf -profile test_comparison_no_nanomotif,docker --outdir results_no_nanomotif
nextflow run main.nf -profile test_comparison_with_nanomotif,docker --outdir results_with_nanomotif --nanomotif_pileup ../nanomotif/nanomotif/datasets/geobacillus-plasmids.pileup.bed
```

---

## 💡 Próximos Passos Após Teste

1. **Se resultados forem bons:**
   - Testar com os TEUS dados reais
   - Ajustar parâmetros (--nanomotif_min_motif_score, etc.)
   - Considerar integração permanente

2. **Se queres usar com dados reais:**
   - Gerar pileup: `modkit pileup input.bam output.bed --cpg --ref assembly.fa`
   - Correr com `--nanomotif_pileup SEU_PILEUP.bed`

3. **Se não for útil:**
   - Mantém código documentado para referência
   - Pode ser útil em projetos futuros

---

**Tempo total estimado:** 40-70 minutos (ambos os testes)  
**Espaço em disco:** ~2-5 GB  
**Recursos mínimos:** 2 CPUs, 6 GB RAM
