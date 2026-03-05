#!/usr/bin/env bash

# Nanomotif Test Commands
# Comandos práticos para testar o Nanomotif rapidamente

set -euo pipefail

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  Nanomotif Testing Suite${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""

# ============================================
# 1. INSTALAÇÃO
# ============================================

test_installation() {
    echo -e "${YELLOW}[1/5] Testando instalação...${NC}"
    
    if command -v nanomotif &> /dev/null; then
        echo -e "${GREEN}✓ Nanomotif encontrado${NC}"
        nanomotif --version
    else
        echo -e "${RED}✗ Nanomotif não instalado${NC}"
        echo "Instalar com: conda install -c bioconda nanomotif"
        return 1
    fi
    echo ""
}

# ============================================
# 2. TESTE COM DADOS DE EXEMPLO
# ============================================

test_example_data() {
    echo -e "${YELLOW}[2/5] Testando com dados de exemplo...${NC}"
    
    cd upstream/nanomotif
    
    if [ ! -f "nanomotif/datasets/geobacillus-plasmids.assembly.fasta" ]; then
        echo -e "${RED}✗ Dados de exemplo não encontrados${NC}"
        return 1
    fi
    
    echo "Executando nanomotif motif_discovery..."
    nanomotif motif_discovery \
        nanomotif/datasets/geobacillus-plasmids.assembly.fasta \
        nanomotif/datasets/geobacillus-plasmids.pileup.bed \
        -c nanomotif/datasets/geobacillus-contig-bin.tsv \
        -t 4 \
        --out ../../evaluation/test_output
    
    echo -e "${GREEN}✓ Teste concluído${NC}"
    echo "Outputs em: evaluation/test_output/"
    ls -lh ../../evaluation/test_output/
    
    cd - > /dev/null
    echo ""
}

# ============================================
# 3. VERIFICAR OUTPUTS
# ============================================

verify_outputs() {
    echo -e "${YELLOW}[3/5] Verificando outputs...${NC}"
    
    OUTDIR="evaluation/test_output"
    
    if [ ! -d "$OUTDIR" ]; then
        echo -e "${RED}✗ Diretório de output não existe${NC}"
        return 1
    fi
    
    # Verificar ficheiros esperados
    FILES=("motifs.tsv" "motifs-scored.tsv" "bin-motifs.tsv")
    
    for file in "${FILES[@]}"; do
        if [ -f "$OUTDIR/$file" ]; then
            echo -e "${GREEN}✓ $file encontrado${NC}"
            echo "  Linhas: $(wc -l < "$OUTDIR/$file")"
        else
            echo -e "${RED}✗ $file não encontrado${NC}"
        fi
    done
    
    echo ""
}

# ============================================
# 4. TESTE DE CONTAMINAÇÃO (OPCIONAL)
# ============================================

test_contamination() {
    echo -e "${YELLOW}[4/5] Testando deteção de contaminação...${NC}"
    
    OUTDIR="evaluation/test_output"
    
    if [ ! -f "$OUTDIR/bin-motifs.tsv" ]; then
        echo -e "${RED}✗ bin-motifs.tsv não encontrado. Executar primeiro motif_discovery${NC}"
        return 1
    fi
    
    cd upstream/nanomotif
    
    nanomotif detect_contamination \
        --pileup nanomotif/datasets/geobacillus-plasmids.pileup.bed \
        --assembly nanomotif/datasets/geobacillus-plasmids.assembly.fasta \
        --bin_motifs ../../evaluation/test_output/bin-motifs.tsv \
        --contig_bins nanomotif/datasets/geobacillus-contig-bin.tsv \
        --out ../../evaluation/contamination_output \
        -t 4
    
    echo -e "${GREEN}✓ Teste de contaminação concluído${NC}"
    
    if [ -f "../../evaluation/contamination_output/bin_contamination.tsv" ]; then
        echo "Contaminações detetadas:"
        cat ../../evaluation/contamination_output/bin_contamination.tsv
    fi
    
    cd - > /dev/null
    echo ""
}

# ============================================
# 5. RESUMO
# ============================================

show_summary() {
    echo -e "${YELLOW}[5/5] Resumo${NC}"
    echo ""
    echo -e "${GREEN}Testes completos!${NC}"
    echo ""
    echo "Próximos passos:"
    echo "  1. Testar com dados reais do teu projeto"
    echo "  2. Medir tempo de execução nos teus metagenomas"
    echo "  3. Comparar resultados com CheckM/GUNC"
    echo "  4. Decidir sobre integração no pipeline"
    echo ""
    echo "Ver guia completo em:"
    echo "  evaluation/EVALUATION_GUIDE.md"
    echo ""
}

# ============================================
# MAIN EXECUTION
# ============================================

main() {
    # Verificar se estamos no diretório correto
    if [ ! -d "nanomotif_integration" ]; then
        echo -e "${RED}Erro: Executar a partir de python_folder/${NC}"
        echo "cd /home/jonyb/python_folder"
        exit 1
    fi
    
    cd nanomotif_integration
    
    # Correr testes
    test_installation || exit 1
    
    # Pedir confirmação para continuar (usa dados)
    echo -e "${YELLOW}Continuar com testes que usam dados? [y/N]${NC}"
    read -r response
    if [[ ! "$response" =~ ^[Yy]$ ]]; then
        echo "Testes básicos completos. Saindo."
        exit 0
    fi
    
    test_example_data || echo -e "${RED}Teste com dados de exemplo falhou${NC}"
    verify_outputs || echo -e "${RED}Verificação de outputs falhou${NC}"
    
    # Contaminação é opcional
    echo -e "${YELLOW}Testar deteção de contaminação? [y/N]${NC}"
    read -r response
    if [[ "$response" =~ ^[Yy]$ ]]; then
        test_contamination || echo -e "${RED}Teste de contaminação falhou${NC}"
    fi
    
    show_summary
    
    cd - > /dev/null
}

# Correr se for executado diretamente
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi
