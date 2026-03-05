# Nanomotif Integration for nf-core/mag

Este diretório contém tudo o necessário para avaliar e integrar o **Nanomotif** no pipeline `nf-core/mag`.

## 📁 Estrutura do Diretório

```
nanomotif_integration/
├── upstream/
│   ├── nanomotif/              # Clone oficial do repositório
│   └── nf-core-mag/            # Clone do nf-core/mag para referência
├── evaluation/
│   └── EVALUATION_GUIDE.md     # Guia completo de avaliação
└── INTEGRATION_README.md       # Este ficheiro
```

## 🎯 Decisão: Vale a Pena?

**✅ SIM** - O Nanomotif oferece funcionalidade única de controlo de qualidade baseado em metilação que complementa os métodos existentes no nf-core/mag.

### Principais Vantagens:
- Deteção de contaminação via assinaturas epigenéticas
- Recuperação de plasmídeos e contigs não-binned
- Suporte nativo para Nanopore (já usado no nf-core/mag)
- Instalação simples via Bioconda

### Recomendação de Implementação:
Adicionar como **módulo opcional** ativado por parâmetro `--run_nanomotif`.

## 🚀 Quick Start

### 1. Testar Localmente

```bash
# Instalar nanomotif
conda create -n nanomotif python=3.12
conda activate nanomotif
conda install -c bioconda nanomotif

# Testar com dados de exemplo
cd upstream/nanomotif
nanomotif check_installation

# Teste com dados reais (se disponíveis)
nanomotif motif_discovery \
    YOUR_ASSEMBLY.fasta \
    YOUR_PILEUP.bed \
    -c YOUR_CONTIG_BIN.tsv \
    -t 8 \
    --out test_results
```

### 2. Ver Módulo Nextflow

O módulo já está criado em:
```
../../modules/local/nanomotif/main.nf
../../modules/local/nanomotif/environment.yml
```

Compatível com o estilo do nf-core/mag.

### 3. Ler Guia de Avaliação

```bash
cat evaluation/EVALUATION_GUIDE.md
```

Contém:
- Análise detalhada de vantagens/desvantagens
- Instruções de teste
- Casos de uso recomendados
- Interpretação dos outputs

## 📋 Requisitos

### Entrada Obrigatória
1. **Assembly** (FASTA) - já disponível no nf-core/mag
2. **Modkit pileup** (BED) - **NOVO**, precisa ser adicionado
3. **Contig-bin mapping** (TSV) - já disponível após binning

### Como Gerar o Pileup

O pileup vem de BAM com tags de metilação:

```bash
# 1. Basecalling com metilação (upstream do nf-core/mag)
dorado basecaller sup --modified-bases 5mCG_5hmCG pod5/ > calls.bam

# 2. Gerar pileup
modkit pileup calls.bam pileup.bed --cpg --ref assembly.fasta
```

**Nota:** Isto requer modificação no workflow para aceitar dados de metilação como input opcional.

## 🔧 Integração no nf-core/mag

### Ponto de Integração

```
ASSEMBLY
   ↓
BINNING (MetaBAT2/MaxBin2/CONCOCT)
   ↓
[NOVO] NANOMOTIF_MOTIF_DISCOVERY ← adicionar aqui
   ↓
[NOVO] NANOMOTIF_DETECT_CONTAMINATION (opcional)
   ↓
BIN QC (CheckM/BUSCO/GUNC)
   ↓
REFINEMENT (DAS Tool)
```

### Alterações Necessárias

#### 1. Adicionar Parâmetros (`nextflow.config`)

```groovy
params {
    // Nanomotif methylation analysis
    run_nanomotif              = false
    nanomotif_pileup           = null
    nanomotif_min_motif_score  = 1.0
    nanomotif_contamination    = false
}
```

#### 2. Schema de Validação (`nextflow_schema.json`)

```json
{
    "run_nanomotif": {
        "type": "boolean",
        "default": false,
        "description": "Run Nanomotif methylation motif discovery on bins"
    },
    "nanomotif_pileup": {
        "type": "string",
        "description": "Path to modkit pileup file with methylation data"
    }
}
```

#### 3. Workflow Principal (`workflows/mag.nf`)

```groovy
// Import module
include { NANOMOTIF_MOTIF_DISCOVERY } from '../modules/local/nanomotif/main'

// Inside workflow
if (params.run_nanomotif && params.nanomotif_pileup) {
    
    // Prepare input channel
    ch_nanomotif_input = ch_binning_results
        .map { meta, bins, contig_bin ->
            [meta, meta.assembly, file(params.nanomotif_pileup), contig_bin]
        }
    
    // Run nanomotif
    NANOMOTIF_MOTIF_DISCOVERY(ch_nanomotif_input)
    
    // Use outputs for contamination detection or downstream analysis
    ch_bin_motifs = NANOMOTIF_MOTIF_DISCOVERY.out.bin_motifs
}
```

#### 4. Configuração de Teste (`conf/test_nanomotif.config`)

```groovy
params {
    config_profile_name        = 'Nanomotif test profile'
    config_profile_description = 'Test nanomotif methylation analysis'
    
    // Minimal test
    input                = 'test_data/samplesheet_nanomotif.csv'
    outdir               = 'results_nanomotif'
    
    // Enable nanomotif
    run_nanomotif        = true
    nanomotif_pileup     = 'test_data/test_pileup.bed'
    
    // Speed up test
    skip_spades          = true
    skip_taxonomic_classification = true
}
```

## 📊 Outputs Esperados

Após integração bem-sucedida, o pipeline produzirá:

```
results/
├── Nanomotif/
│   ├── {assembler}-{sample}/
│   │   ├── motifs.tsv              # Todos os motivos identificados
│   │   ├── motifs-scored.tsv       # Motivos com score de confiança
│   │   └── bin-motifs.tsv          # Motivos por bin (principal)
│   └── contamination/
│       └── bin_contamination.tsv   # Contigs contaminantes (se ativado)
└── MultiQC/
    └── multiqc_report.html         # Incluir stats do Nanomotif
```

## ✅ Checklist de Implementação

### Fase 1: Preparação
- [x] Clonar repositório nanomotif
- [x] Criar módulo Nextflow
- [x] Documentar avaliação
- [ ] Testar com dados reais do projeto

### Fase 2: Desenvolvimento
- [ ] Adicionar parâmetros ao schema
- [ ] Integrar no workflow principal
- [ ] Criar configuração de teste
- [ ] Adicionar tests nf-test
- [ ] Atualizar documentação do pipeline

### Fase 3: Validação
- [ ] Correr teste completo
- [ ] Validar outputs
- [ ] Benchmark de performance
- [ ] Comparar com CheckM/GUNC

### Fase 4: Contribuição (opcional)
- [ ] Fork nf-core/mag
- [ ] Branch feature/nanomotif
- [ ] Pull request para nf-core
- [ ] Code review

## 🐛 Potenciais Problemas

### 1. Pileup Como Input
**Problema:** nf-core/mag não espera dados de metilação como input.

**Solução:** 
- Adicionar campo opcional no samplesheet
- Ou exigir `--nanomotif_pileup` global se `--run_nanomotif true`

### 2. Container/Conda
**Estado:** ✅ Resolvido
- Bioconda: `bioconda::nanomotif=1.2.2`
- Container: `biocontainers/nanomotif:1.2.2--pyhdfd78af_0`

### 3. Compatibilidade com Binners
**Problema:** Diferentes binners geram contig_bin.tsv em formatos ligeiramente diferentes.

**Solução:** Script de harmonização já existe no nf-core/mag, só adaptar.

### 4. Performance
**Estimativa:** 5-30 min por metagenoma (depende do tamanho).

**Mitigação:** Opcional por defeito, skip fácil.

## 📚 Documentação de Referência

- **Nanomotif Docs:** https://nanomotif.readthedocs.io
- **nf-core/mag:** https://nf-co.re/mag
- **Modkit:** https://github.com/nanoporetech/modkit
- **Paper:** https://doi.org/10.1101/2024.04.29.591623

## 🤝 Contactos e Suporte

- **Nanomotif Issues:** https://github.com/MicrobialDarkMatter/nanomotif/issues
- **nf-core Slack:** #mag channel
- **Autor original:** Søren Heidelbach (Microbial Dark Matter)

---

**Status:** 🟡 Pronto para testes locais  
**Próximo passo:** Executar teste com dados reais  
**Updated:** 2026-03-05
