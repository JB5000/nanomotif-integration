# 🗂️ Datasets Públicos para Testar Nanomotif + nf-core/mag

## ✅ Opção 1: Datasets Incluídos (MAIS FÁCIL)

### A. Dataset Geobacillus (Já Clonado) ⭐ RECOMENDADO

**Localização:** `/home/jonyb/python_folder/nanomotif_integration/upstream/nanomotif/nanomotif/datasets/`

```bash
# Ver datasets disponíveis
ls -lh nanomotif_integration/upstream/nanomotif/nanomotif/datasets/

# Ficheiros incluídos:
# - geobacillus-plasmids.assembly.fasta      (assembly)
# - geobacillus-plasmids.pileup.bed          (metilação)
# - geobacillus-plasmids.pileup.bed.gz       (metilação comprimida)
# - geobacillus-contig-bin.tsv               (contig-bin mapping)
# - geobacillus-plasmids.bin-motifs.tsv      (resultados esperados)
```

**Características:**
- ✅ Pequeno e rápido (~5-10 min)
- ✅ Já tem metilação incluída
- ✅ Perfeito para testar funcionalidade
- ✅ Não precisa baixar nada

**Como usar:**
```bash
cd /home/jonyb/python_folder/nanomotif_integration
./RUN_COMPARISON_TEST.sh
# Escolher opção 1 (teste completo)
```

---

## ✅ Opção 2: Zenodo - Datasets do Paper Original

Os autores do Nanomotif publicaram os datasets completos no Zenodo:

### Dataset 1: Mock Community (Zymo MicroRNA)
**DOI:** [10.5281/zenodo.10931856](https://zenodo.org/records/10931856)

```bash
# Download
wget https://zenodo.org/records/10931856/files/zymo_mock_assembly.fasta.gz
wget https://zenodo.org/records/10931856/files/zymo_mock_pileup.bed.gz
wget https://zenodo.org/records/10931856/files/zymo_mock_contig_bin.tsv

# Descomprimir
gunzip *.gz
```

**Características:**
- Comunidade mock com 8 organismos conhecidos
- Tamanho: ~50-100 MB
- Tempo de processamento: ~20-30 min
- Ideal para validação

### Dataset 2: Wastewater Metagenome (Aalborg West WWTP)
**DOI:** [10.5281/zenodo.10932023](https://zenodo.org/records/10932023)

```bash
# Download (GRANDE - ~5 GB)
wget https://zenodo.org/records/10932023/files/aalborg_west_assembly.fasta.gz
wget https://zenodo.org/records/10932023/files/aalborg_west_pileup.bed.gz
wget https://zenodo.org/records/10932023/files/aalborg_west_contig_bin.tsv

# Descomprimir
gunzip *.gz
```

**Características:**
- Metagenoma real complexo
- Tamanho: ~5 GB descomprimido
- Tempo: 1-3 horas
- Para testes em escala real

---

## ✅ Opção 3: nf-core test-datasets

nf-core tem datasets de teste para o pipeline mag:

**Repositório:** https://github.com/nf-core/test-datasets/tree/mag

```bash
# URLs diretos (pequenos, para CI/CD)
ASSEMBLY="https://raw.githubusercontent.com/nf-core/test-datasets/mag/assemblies/test_minigut_contigs.fasta"
READS_R1="https://raw.githubusercontent.com/nf-core/test-datasets/mag/test_minigut_R1.fastq.gz"
READS_R2="https://raw.githubusercontent.com/nf-core/test-datasets/mag/test_minigut_R2.fastq.gz"
```

**⚠️ Limitação:** Estes datasets NÃO têm metilação Nanopore!
- Apenas Illumina
- Não funcionam com Nanomotif
- Úteis apenas para testar nf-core/mag baseline

---

## ✅ Opção 4: ENA/SRA - Metagenomas Públicos com Nanopore

### Dataset: Human Gut Metagenome (Nanopore + Illumina)

**Study:** PRJEB43149 (Mock community com metilação)

```bash
# Download via ENA (exemplo)
PROJECT="PRJEB43149"
RUN="ERR5579369"  # Nanopore run

# Download com ena-browser-tools
enaDataGet -f fastq -d . ${RUN}

# Ou via SRA Toolkit
prefetch ${RUN}
fasterq-dump ${RUN}
```

**Passo a passo:**
1. Ir para [ENA](https://www.ebi.ac.uk/ena/browser/home)
2. Procurar: "metagenome nanopore methylation"
3. Filtrar: "Nanopore" + "metagenome"
4. Download reads + metadata

**⚠️ Aviso:** 
- Vais precisar fazer basecalling com metilação
- Depois gerar pileup com modkit
- Mais trabalho mas dados reais frescos

---

## ✅ Opção 5: Tutorial Datasets (Nanopore Community)

### Nanopore Community Datasets

**URL:** https://community.nanoporetech.com/downloads

Incluem:
- Mock communities com metilação
- Dados de calibração
- Tutoriais completos

**Acesso:**
- Criar conta grátis Nanopore Community
- Download de datasets de exemplo
- Muitos já têm basecalling com metilação

---

## 🎯 Recomendação para o TEU Caso

### Para Testar Funcionalidade AGORA:
```bash
# Usar dataset incluído (5-10 min)
cd /home/jonyb/python_folder/nanomotif_integration
./RUN_COMPARISON_TEST.sh
```

### Para Teste Realista (Próximo Passo):
```bash
# Download Zenodo mock community (~30 min setup + 30 min processamento)
mkdir -p ~/nanomotif_test_data
cd ~/nanomotif_test_data

# Download
wget https://zenodo.org/records/10931856/files/zymo_mock_assembly.fasta.gz
wget https://zenodo.org/records/10931856/files/zymo_mock_pileup.bed.gz
wget https://zenodo.org/records/10931856/files/zymo_mock_contig_bin.tsv

# Descomprimir
gunzip *.gz

# Criar samplesheet para nf-core/mag
cat > samplesheet.csv << EOF
sample,group,short_reads_1,short_reads_2,long_reads
zymo_mock,mock1,,,
EOF

# Correr nf-core/mag COM nanomotif
cd /home/jonyb/python_folder/nanomotif_integration/upstream/nf-core-mag
nextflow run main.nf \
    -profile docker \
    --input ~/nanomotif_test_data/samplesheet.csv \
    --skip_spades true \
    --run_nanomotif true \
    --nanomotif_pileup ~/nanomotif_test_data/zymo_mock_pileup.bed \
    --outdir results_zymo_with_nanomotif
```

---

## 📊 Comparação de Datasets

| Dataset | Tamanho | Tempo | Complexidade | Melhor Para |
|---------|---------|-------|--------------|-------------|
| **Geobacillus (incluído)** | ~50 MB | 5-10 min | Baixa | Testar funcionalidade |
| **Zymo Mock (Zenodo)** | ~100 MB | 20-30 min | Média | Validação |
| **Wastewater (Zenodo)** | ~5 GB | 1-3 h | Alta | Teste real |
| **ENA/SRA custom** | Variável | Variável | Alta | Dados específicos |

---

## 🚀 Quick Start - 3 Comandos

```bash
# 1. Ir para pasta
cd /home/jonyb/python_folder/nanomotif_integration

# 2. Ver datasets disponíveis
ls -lh upstream/nanomotif/nanomotif/datasets/

# 3. Correr teste
./RUN_COMPARISON_TEST.sh
```

---

## 📚 Recursos Adicionais

### Papers com Datasets Públicos
- **Nanomotif paper:** https://doi.org/10.1101/2024.04.29.591623
- **GTDB bacterial genomes:** https://gtdb.ecogenomic.org/
- **NCBI RefSeq:** https://www.ncbi.nlm.nih.gov/refseq/

### Ferramentas para Download
```bash
# ENA tools
pip install ena-dl

# SRA Toolkit
conda install -c bioconda sra-tools

# Zenodo CLI
pip install zenodo-get
zenodo_get 10.5281/zenodo.10931856
```

---

## ✅ Resposta Direta à Tua Pergunta

**SIM, existem dados disponíveis!**

**Mais fácil (AGORA):**
```bash
cd /home/jonyb/python_folder/nanomotif_integration
./RUN_COMPARISON_TEST.sh  # Usa dataset já incluído
```

**Mais realista (próximo passo):**
```bash
# Download Zenodo mock
wget https://zenodo.org/records/10931856/files/zymo_mock_assembly.fasta.gz
# etc...
```

**Não precisas de gerar os TEUS próprios dados para TESTAR!** 🎉

---

**Quer começar com o dataset incluído AGORA?** É literalmente 1 comando! 🚀
