#!/usr/bin/env bash

################################################################################
# Script para correr teste comparativo do nf-core/mag
# Com e Sem Nanomotif
################################################################################

set -euo pipefail

# Configurações
NF_CORE_MAG_DIR="/home/jonyb/python_folder/nanomotif_integration/upstream/nf-core-mag"
PILEUP_FILE="/home/jonyb/python_folder/nanomotif_integration/upstream/nanomotif/nanomotif/datasets/geobacillus-plasmids.pileup.bed"
WORK_DIR="/home/jonyb/python_folder/nanomotif_integration/work"

# Cores
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  nf-core/mag Comparison Test${NC}"
echo -e "${GREEN}  Com vs Sem Nanomotif${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""

# Verificar se o pileup existe
if [ ! -f "$PILEUP_FILE" ]; then
    echo -e "${RED}ERRO: Pileup file não encontrado: $PILEUP_FILE${NC}"
    echo "Correr primeiro: cd nanomotif_integration && ./TEST_COMMANDS.sh"
    exit 1
fi

# Criar diretório de trabalho
mkdir -p "$WORK_DIR"

echo -e "${YELLOW}Opções de teste:${NC}"
echo ""
echo "1. Teste completo (ambas as versões) - ~30-60 min"
echo "2. Apenas SEM Nanomotif - ~15-30 min"
echo "3. Apenas COM Nanomotif - ~20-35 min"
echo "4. Sair"
echo ""
read -p "Escolha (1-4): " choice

case $choice in
    1)
        RUN_WITHOUT=true
        RUN_WITH=true
        ;;
    2)
        RUN_WITHOUT=true
        RUN_WITH=false
        ;;
    3)
        RUN_WITHOUT=false
        RUN_WITH=true
        ;;
    4)
        echo "Saindo..."
        exit 0
        ;;
    *)
        echo -e "${RED}Opção inválida${NC}"
        exit 1
        ;;
esac

cd "$NF_CORE_MAG_DIR"

################################################################################
# TESTE 1: SEM NANOMOTIF (baseline)
################################################################################

if [ "$RUN_WITHOUT" = true ]; then
    echo ""
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}[1/2] Correndo SEM Nanomotif (baseline)${NC}"
    echo -e "${GREEN}========================================${NC}"
    echo ""
    
    nextflow run main.nf \
        -profile test_comparison_no_nanomotif,docker \
        -work-dir "$WORK_DIR/no_nanomotif" \
        --outdir results_no_nanomotif \
        -resume
    
    echo ""
    echo -e "${GREEN}✓ Teste SEM Nanomotif completo!${NC}"
    echo "Resultados em: $NF_CORE_MAG_DIR/results_no_nanomotif"
fi

################################################################################
# TESTE 2: COM NANOMOTIF
################################################################################

if [ "$RUN_WITH" = true ]; then
    echo ""
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}[2/2] Correndo COM Nanomotif${NC}"
    echo -e "${GREEN}========================================${NC}"
    echo ""
    
    nextflow run main.nf \
        -profile test_comparison_with_nanomotif,docker \
        -work-dir "$WORK_DIR/with_nanomotif" \
        --outdir results_with_nanomotif \
        --nanomotif_pileup "$PILEUP_FILE" \
        -resume
    
    echo ""
    echo -e "${GREEN}✓ Teste COM Nanomotif completo!${NC}"
    echo "Resultados em: $NF_CORE_MAG_DIR/results_with_nanomotif"
fi

################################################################################
# COMPARAÇÃO DE RESULTADOS
################################################################################

if [ "$RUN_WITHOUT" = true ] && [ "$RUN_WITH" = true ]; then
    echo ""
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}  Comparação de Resultados${NC}"
    echo -e "${GREEN}========================================${NC}"
    echo ""
    
    # Comparar número de bins
    echo -e "${YELLOW}Número de bins:${NC}"
    echo -n "SEM Nanomotif: "
    find results_no_nanomotif -name "*.fa" -path "*/GenomeBinning/*" 2>/dev/null | wc -l || echo "0"
    echo -n "COM Nanomotif: "
    find results_with_nanomotif -name "*.fa" -path "*/GenomeBinning/*" 2>/dev/null | wc -l || echo "0"
    
    echo ""
    echo -e "${YELLOW}Qualidade dos bins (BUSCO):${NC}"
    if [ -f "results_no_nanomotif/QC/BUSCO/short_summary.txt" ]; then
        echo "SEM Nanomotif:"
        grep -A2 "Results:" results_no_nanomotif/QC/BUSCO/short_summary.txt 2>/dev/null | head -3 || echo "Não disponível"
    fi
    
    if [ -f "results_with_nanomotif/QC/BUSCO/short_summary.txt" ]; then
        echo ""
        echo "COM Nanomotif:"
        grep -A2 "Results:" results_with_nanomotif/QC/BUSCO/short_summary.txt 2>/dev/null | head -3 || echo "Não disponível"
    fi
    
    echo ""
    echo -e "${YELLOW}Motivos de metilação identificados:${NC}"
    if [ -f "results_with_nanomotif/Nanomotif/bin-motifs.tsv" ]; then
        echo "Total de motivos: $(tail -n +2 results_with_nanomotif/Nanomotif/bin-motifs.tsv 2>/dev/null | wc -l || echo 0)"
        echo ""
        echo "Primeiras linhas:"
        head -5 results_with_nanomotif/Nanomotif/bin-motifs.tsv 2>/dev/null || echo "Ficheiro não encontrado"
    else
        echo "Ficheiro bin-motifs.tsv não encontrado"
    fi
    
    echo ""
    echo -e "${YELLOW}Contaminação detetada (se ativado):${NC}"
    if [ -f "results_with_nanomotif/Nanomotif/contamination/bin_contamination.tsv" ]; then
        echo "Contigs contaminantes: $(tail -n +2 results_with_nanomotif/Nanomotif/contamination/bin_contamination.tsv 2>/dev/null | wc -l || echo 0)"
        cat results_with_nanomotif/Nanomotif/contamination/bin_contamination.tsv 2>/dev/null || echo "Ficheiro vazio"
    else
        echo "Nenhum ficheiro de contaminação encontrado"
    fi
fi

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  Testes Completos!${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo "Próximos passos:"
echo "  1. Comparar MultiQC reports:"
echo "     - results_no_nanomotif/multiqc/multiqc_report.html"
echo "     - results_with_nanomotif/multiqc/multiqc_report.html"
echo ""
echo "  2. Analisar diferenças nos bins:"
echo "     - diff -r results_no_nanomotif/GenomeBinning/ results_with_nanomotif/GenomeBinning/"
echo ""
echo "  3. Ver motivos de metilação:"
echo "     - cat results_with_nanomotif/Nanomotif/bin-motifs.tsv"
echo ""
