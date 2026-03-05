# Nanomotif Evaluation Guide

## O que é o Nanomotif?

**Nanomotif** é uma ferramenta Python para identificar motivos de metilação em genomas procarióticos usando dados de sequenciação Nanopore. Foi desenvolvida pelo grupo Microbial Dark Matter e publicada em 2024.

### Capacidades principais:
- ✅ Identificação *de novo* de motivos metilados
- ✅ Deteção de contaminação em bins metagenómicos
- ✅ Associação de contigs não-binned (plasmídeos)
- ✅ Ligação de MTases e sistemas RM a motivos

### Citação:
Nanomotif: Leveraging DNA Methylation Motifs for Genome Recovery and Host Association of Plasmids in Metagenomes from Complex Microbial Communities.
Søren Heidelbach et al. *bioRxiv* 2024. https://doi.org/10.1101/2024.04.29.591623

---

## Avaliação Rápida: Vale a Pena Integrar no nf-core/mag?

### ✅ VANTAGENS

1. **Melhora qualidade dos MAGs**
   - Deteção de contaminação baseada em assinaturas de metilação (complementar a CheckM/GUNC)
   - Associação de contigs não-binned (plasmídeos, elementos móveis)

2. **Suporte nativo para Nanopore**
   - nf-core/mag já suporta long reads
   - Nanomotif é desenhado especificamente para dados de metilação Nanopore

3. **Instalação simples**
   - Disponível no Bioconda
   - Container oficial no BioContainers
   - Sem dependências complexas (exceto MTase-linker)

4. **Encaixa no workflow existente**
   - Opera após binning (MetaBAT2/MaxBin2/CONCOCT)
   - Entrada: assembly + pileup modkit + contig_bin.tsv
   - Saída: TSV files fáceis de integrar

### ⚠️ DESVANTAGENS

1. **Requer dados de metilação**
   - Precisa de `modkit pileup` a partir de BAM com tags MM/ML
   - Adiciona passo upstream (basecalling com metilação + modkit)
   - Não aplicável a dados Illumina

2. **Custo computacional adicional**
   - Médio (não é leve como QUAST, nem pesado como GTDB-Tk)
   - Depende do número de bins e tamanho do assembly

3. **MTase-linker é opcional mas complexo**
   - Requer instalação manual de dependências adicionais
   - Cria múltiplos ambientes conda
   - Útil mas não essencial para a maioria dos casos

### 🎯 DECISÃO RECOMENDADA

**SIM, vale a pena integrar**, mas como **módulo opcional** ativado por parâmetro:

```bash
--run_nanomotif true
--nanomotif_pileup <path_to_modkit_pileup>
```

**Justificação:**
- Funcionalidade única (metilação) que nenhum outro módulo oferece
- Melhora qualidade dos MAGs sem alterar workflow principal
- Comunidade crescente (ferramenta recente mas promissora)
- Integração simples no ponto pós-binning

---

## Requisitos para Usar Nanomotif

### 1. Ficheiros de Entrada

```bash
ASSEMBLY.fasta          # Assembly metagenómico
PILEUP.bed             # modkit pileup com dados de metilação
CONTIG_BIN.tsv         # Relação contig-bin (formato: contig\tbin)
```

### 2. Como Gerar o Pileup

O pileup é gerado com `modkit` a partir de BAM com tags de metilação:

```bash
# Basecalling com metilação (Dorado/Guppy)
dorado basecaller sup --modified-bases 5mCG_5hmCG pod5/ > calls.bam

# Gerar pileup
modkit pileup calls.bam pileup.bed --cpg --ref assembly.fasta
```

### 3. Formato do contig_bin.tsv

```tsv
contig_1	bin_1
contig_2	bin_1
contig_3	bin_2
contig_4	unbinned
```

---

## Teste Rápido Local

### Instalação

```bash
# Criar ambiente conda
conda create -n nanomotif python=3.12
conda activate nanomotif
conda install -c conda-forge -c bioconda nanomotif

# Verificar instalação
nanomotif check_installation
```

### Teste com Dados de Exemplo

```bash
cd nanomotif_integration/upstream/nanomotif

# Executar com dataset de teste incluído
nanomotif motif_discovery \
    nanomotif/datasets/geobacillus-plasmids.assembly.fasta \
    nanomotif/datasets/geobacillus-plasmids.pileup.bed \
    -c nanomotif/datasets/geobacillus-contig-bin.tsv \
    -t 4 \
    --out test_output

# Verificar outputs
ls -lh test_output/
# Esperado:
# - motifs.tsv           (todos os motivos encontrados)
# - motifs-scored.tsv    (motivos com score de confiança)
# - bin-motifs.tsv       (motivos altamente metilados por bin)
```

### Teste de Deteção de Contaminação

```bash
nanomotif detect_contamination \
    --pileup nanomotif/datasets/geobacillus-plasmids.pileup.bed \
    --assembly nanomotif/datasets/geobacillus-plasmids.assembly.fasta \
    --bin_motifs test_output/bin-motifs.tsv \
    --contig_bins nanomotif/datasets/geobacillus-contig-bin.tsv \
    --out contamination_output

# Verificar contaminação detetada
cat contamination_output/bin_contamination.tsv
```

---

## Integração no nf-core/mag

### Ponto de Integração

O nanomotif deve ser adicionado **após binning e antes de bin quality control**:

```
BINNING (MetaBAT2/MaxBin2/CONCOCT)
    ↓
NANOMOTIF_MOTIF_DISCOVERY (opcional)
    ↓
NANOMOTIF_DETECT_CONTAMINATION (opcional)
    ↓
BIN QC (CheckM/BUSCO)
```

### Modificações Necessárias

1. **Adicionar parâmetros** (`nextflow_schema.json`):
   ```json
   "run_nanomotif": false,
   "nanomotif_pileup": null,
   "nanomotif_min_motif_score": 1.0
   ```

2. **Incluir módulo** (`workflows/mag.nf`):
   ```groovy
   include { NANOMOTIF_MOTIF_DISCOVERY } from '../modules/local/nanomotif/main'
   ```

3. **Adicionar ao workflow**:
   ```groovy
   if (params.run_nanomotif && params.nanomotif_pileup) {
       ch_nanomotif_input = BINNING_OUTPUT
           .combine(Channel.fromPath(params.nanomotif_pileup))
       
       NANOMOTIF_MOTIF_DISCOVERY(ch_nanomotif_input)
   }
   ```

### Ficheiro de Teste

Criar `tests/config/nanomotif.config`:
```groovy
params {
    run_nanomotif = true
    nanomotif_pileup = "test_data/pileup.bed"
    skip_spades = true
    skip_taxonomic_classification = true
}
```

---

## Casos de Uso Recomendados

### ✅ Quando Usar Nanomotif

1. **Dados Nanopore com metilação**
   - Basecalling moderno (Dorado/Guppy 6+)
   - Modelos de metilação disponíveis

2. **Metagenomas complexos**
   - Alta diversidade taxonómica
   - Risco elevado de contaminação cruzada

3. **Recuperação de plasmídeos**
   - Interesse em elementos móveis
   - Contigs não-binned significativos

### ❌ Quando NÃO Usar

1. Dados Illumina apenas (sem metilação)
2. Isolados monocultura de alta qualidade
3. Recursos computacionais muito limitados
4. Sem interesse em características epigenéticas

---

## Outputs e Interpretação

### motifs.tsv
Todos os motivos identificados com estatísticas básicas.

### motifs-scored.tsv
Motivos com score de confiança (filtrar por `min_motif_score >= 1.0`).

### bin-motifs.tsv
**Mais importante:** Motivos altamente metilados por bin.

Colunas principais:
- `bin`: ID do bin
- `motif`: Sequência do motivo
- `mod_type`: Tipo de modificação (6mA, 4mC, 5mC)
- `n_motifs`: Número de instâncias do motivo
- `methylated_fraction`: Fração metilada

### bin_contamination.tsv (se correr detect_contamination)
Lista de contigs flagged como contaminação com base em padrões de metilação.

---

## Próximos Passos

1. ✅ **Testar localmente** com dados reais do teu projeto
2. ✅ **Avaliar tempo de execução** nos teus metagenomas
3. ✅ **Comparar** resultados com CheckM/GUNC
4. ⏳ **Decidir** se integras no pipeline principal ou mantém como script separado

---

## Recursos Adicionais

- 📖 Documentação oficial: https://nanomotif.readthedocs.io
- 🧬 GitHub: https://github.com/MicrobialDarkMatter/nanomotif
- 📄 Paper: https://doi.org/10.1101/2024.04.29.591623
- 💬 Issues/Suporte: GitHub Issues

---

**Criado:** 2026-03-05  
**Autor:** Análise de integração para nf-core/mag  
**Versão Nanomotif:** 1.2.2
