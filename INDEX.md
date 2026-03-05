# 🧬 Nanomotif Integration Package

**Data de criação:** 2026-03-05  
**Objetivo:** Avaliar e integrar Nanomotif no pipeline nf-core/mag

---

## 📦 O Que Foi Criado

### 1. **Módulo Nextflow** ✅
- **Localização:** [`modules/local/nanomotif/`](../../modules/local/nanomotif/)
- **Ficheiros:**
  - `main.nf` - Processo Nextflow compatível com nf-core
  - `environment.yml` - Dependências Conda
- **Estado:** Pronto para usar

### 2. **Documentação Completa** ✅
- **[EVALUATION_GUIDE.md](evaluation/EVALUATION_GUIDE.md)** - Guia de avaliação detalhado
  - Análise custo/benefício
  - Instruções de teste
  - Casos de uso
  - Interpretação de outputs
  
- **[INTEGRATION_README.md](INTEGRATION_README.md)** - README principal
  - Visão geral da integração
  - Requisitos
  - Checklist de implementação

- **[WORKFLOW_INTEGRATION_SNIPPET.groovy](WORKFLOW_INTEGRATION_SNIPPET.groovy)** - Código pronto
  - Snippet Nextflow para integrar no mag.nf
  - Configurações completas
  - Exemplos de uso

### 3. **Scripts de Teste** ✅
- **[TEST_COMMANDS.sh](TEST_COMMANDS.sh)** - Script automatizado
  - Teste de instalação
  - Teste com dados de exemplo
  - Verificação de outputs
  - Teste de contaminação

### 4. **Repositórios Clonados** ✅
- **[upstream/nanomotif/](upstream/nanomotif/)** - Código oficial
- **[upstream/nf-core-mag/](upstream/nf-core-mag/)** - Pipeline nf-core/mag

---

## 🎯 Decisão: Vale a Pena?

### ✅ **SIM - Recomendado para integração**

**Resumo executivo:**
- Funcionalidade única (análise de metilação)
- Melhora qualidade dos MAGs
- Instalação simples (Bioconda)
- Encaixa bem no workflow existente

**Implementação sugerida:**
- Módulo **opcional** (`--run_nanomotif true`)
- Após binning, antes de QC
- Requer pileup de metilação como input

---

## 🚀 Quick Start

### Opção A: Testar Localmente (Recomendado)

```bash
cd /home/jonyb/python_folder/nanomotif_integration

# Executar suite de testes
./TEST_COMMANDS.sh

# Ou manualmente:
conda activate nanomotif
cd upstream/nanomotif
nanomotif check_installation
```

### Opção B: Ver Documentação

```bash
# Guia completo de avaliação
cat evaluation/EVALUATION_GUIDE.md

# README de integração
cat INTEGRATION_README.md

# Snippet de código
cat WORKFLOW_INTEGRATION_SNIPPET.groovy
```

### Opção C: Usar o Módulo

```bash
cd /home/jonyb/python_folder

# O módulo está em:
ls -la modules/local/nanomotif/

# Copiar para nf-core/mag (quando pronto):
cp -r modules/local/nanomotif/ path/to/nf-core-mag/modules/local/
```

---

## 📋 Estrutura Completa

```
nanomotif_integration/
├── INDEX.md                              # ← Este ficheiro
├── INTEGRATION_README.md                 # README principal
├── WORKFLOW_INTEGRATION_SNIPPET.groovy   # Código de integração
├── TEST_COMMANDS.sh                      # Script de testes
│
├── evaluation/
│   ├── EVALUATION_GUIDE.md              # Guia detalhado
│   ├── test_output/                     # Outputs de teste (gerado)
│   └── contamination_output/            # Outputs contaminação (gerado)
│
└── upstream/
    ├── nanomotif/                       # Clone oficial
    │   ├── nanomotif/                   # Código Python
    │   ├── datasets/                    # Dados de exemplo
    │   ├── tests/                       # Testes
    │   └── docs/                        # Documentação
    │
    └── nf-core-mag/                     # Clone nf-core/mag
        ├── modules/local/               # Módulos locais
        ├── workflows/mag.nf             # Workflow principal
        └── ...

../../modules/local/nanomotif/           # Módulo criado
├── main.nf                              # Processo Nextflow
└── environment.yml                      # Ambiente Conda
```

---

## 📊 Outputs do Nanomotif

Quando executado, o nanomotif gera:

### Ficheiros Principais
- **`bin-motifs.tsv`** ⭐ - Motivos altamente metilados por bin (PRINCIPAL)
- **`motifs-scored.tsv`** - Todos os motivos com scores de confiança
- **`motifs.tsv`** - Todos os motivos identificados

### Ficheiros de Contaminação (opcional)
- **`bin_contamination.tsv`** - Contigs marcados como contaminação

---

## ✅ Checklist de Implementação

### Completado ✅
- [x] Clonar repositório nanomotif
- [x] Clonar nf-core/mag para referência
- [x] Criar módulo Nextflow compatível
- [x] Escrever guia de avaliação
- [x] Criar scripts de teste
- [x] Documentar integração no workflow

### Próximos Passos 🔜
- [ ] Testar com dados reais do projeto
- [ ] Medir tempo de execução
- [ ] Comparar com CheckM/GUNC
- [ ] Decidir sobre integração definitiva

### Integração no nf-core/mag (se decidir prosseguir)
- [ ] Fork nf-core/mag
- [ ] Adicionar parâmetros ao schema
- [ ] Integrar módulo no workflow
- [ ] Criar testes nf-test
- [ ] Atualizar documentação
- [ ] Submeter Pull Request

---

## 🔍 Requisitos para Usar Nanomotif

### ✅ Já Disponível no nf-core/mag
- Assembly (FASTA)
- Bins gerados (MetaBAT2/MaxBin2/CONCOCT)
- Contig-bin mapping (TSV)

### ⚠️ Precisa Adicionar
- **Modkit pileup** (BED) com dados de metilação
  - Gerado a partir de BAM Nanopore com tags MM/ML
  - Comando: `modkit pileup input.bam output.bed --cpg --ref assembly.fa`

---

## 📚 Recursos

### Documentação Online
- **Nanomotif Docs:** https://nanomotif.readthedocs.io
- **nf-core/mag:** https://nf-co.re/mag
- **Paper:** https://doi.org/10.1101/2024.04.29.591623

### Repositórios
- **Nanomotif:** https://github.com/MicrobialDarkMatter/nanomotif
- **nf-core/mag:** https://github.com/nf-core/mag
- **Modkit:** https://github.com/nanoporetech/modkit

### Suporte
- **Nanomotif Issues:** https://github.com/MicrobialDarkMatter/nanomotif/issues
- **nf-core Slack:** #mag channel

---

## 💡 Resumo em 3 Pontos

1. **O que é?** Ferramenta para análise de metilação em metagenomas Nanopore
2. **Vale a pena?** Sim, adiciona controlo de qualidade único
3. **Como usar?** Testar localmente → Avaliar resultados → Integrar se útil

---

## 🎓 Para Começar AGORA

```bash
# 1. Ir para a pasta
cd /home/jonyb/python_folder/nanomotif_integration

# 2. Ler o guia (5 min)
less evaluation/EVALUATION_GUIDE.md

# 3. Executar teste (10 min se nanomotif já instalado)
./TEST_COMMANDS.sh

# 4. Decidir próximos passos
```

---

**Status:** 🟢 Pronto para testes  
**Recomendação:** Testar com dados reais antes de integrar no pipeline  
**Tempo estimado de teste:** 30-60 minutos

---

*Criado com ❤️ para avaliar integração do Nanomotif no nf-core/mag*
