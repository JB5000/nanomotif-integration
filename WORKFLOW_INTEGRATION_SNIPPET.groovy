// =============================================================================
// NANOMOTIF INTEGRATION SNIPPET FOR nf-core/mag
// =============================================================================
// Este snippet mostra como integrar o módulo nanomotif no workflow mag.nf
// Adicionar após o binning e antes do bin quality control
// =============================================================================

// 1. IMPORTS (adicionar no topo do ficheiro workflows/mag.nf)
// --------------------------------------------------------------------------

include { NANOMOTIF_MOTIF_DISCOVERY      } from '../modules/local/nanomotif/main'
include { NANOMOTIF_DETECT_CONTAMINATION } from '../modules/local/nanomotif_contamination/main'  // opcional


// 2. DENTRO DO WORKFLOW (após binning)
// --------------------------------------------------------------------------

workflow MAG {
    
    // ... código existente de binning ...
    // METABAT2()
    // MAXBIN2()
    // etc.
    
    // ========================================================================
    // NANOMOTIF: Methylation-based bin analysis
    // ========================================================================
    
    if (params.run_nanomotif && params.nanomotif_pileup) {
        
        log.info "Running Nanomotif methylation motif discovery..."
        
        // Preparar input channel
        // Combinar assembly, pileup e contig_bin para cada sample
        ch_nanomotif_input = ch_metabat2_bins
            .map { meta, bins, depths ->
                def contig_bin_file = file("${params.outdir}/GenomeBinning/${meta.assembler}/${meta.binner}/${meta.id}/contig_to_bin.tsv")
                def assembly_file = file("${params.outdir}/Assembly/${meta.assembler}/${meta.id}_contigs.fa")
                def pileup_file = file(params.nanomotif_pileup)
                
                [meta, assembly_file, pileup_file, contig_bin_file]
            }
        
        // Executar nanomotif
        NANOMOTIF_MOTIF_DISCOVERY (
            ch_nanomotif_input
        )
        
        // Outputs disponíveis:
        // NANOMOTIF_MOTIF_DISCOVERY.out.motifs        - todos os motivos
        // NANOMOTIF_MOTIF_DISCOVERY.out.motifs_scored - motivos com score
        // NANOMOTIF_MOTIF_DISCOVERY.out.bin_motifs    - motivos por bin (principal)
        
        // ====================================================================
        // OPTIONAL: Contamination detection
        // ====================================================================
        
        if (params.nanomotif_contamination) {
            
            ch_contamination_input = NANOMOTIF_MOTIF_DISCOVERY.out.bin_motifs
                .join(ch_nanomotif_input)
            
            NANOMOTIF_DETECT_CONTAMINATION (
                ch_contamination_input
            )
            
            // Use contamination info to filter bins before QC
            ch_filtered_bins = NANOMOTIF_DETECT_CONTAMINATION.out.cleaned_bins
        }
        
        // ====================================================================
        // Pass to downstream processes
        // ====================================================================
        
        ch_bins_for_qc = params.nanomotif_contamination ? 
            ch_filtered_bins : 
            ch_metabat2_bins
    
    } else {
        ch_bins_for_qc = ch_metabat2_bins
    }
    
    // Continue com bin QC (CheckM, BUSCO, etc.)
    // CHECKM(ch_bins_for_qc)
    // ...
}


// 3. PARÂMETROS (adicionar em nextflow.config)
// --------------------------------------------------------------------------

params {
    // Nanomotif methylation analysis
    run_nanomotif              = false
    nanomotif_pileup           = null
    nanomotif_contamination    = false
    
    // Advanced nanomotif options
    nanomotif_min_motif_score  = 1.0
    nanomotif_min_methylation  = 0.7
}


// 4. SCHEMA VALIDATION (adicionar em nextflow_schema.json)
// --------------------------------------------------------------------------

{
    "run_nanomotif": {
        "type": "boolean",
        "default": false,
        "fa_icon": "fas fa-dna",
        "description": "Run Nanomotif methylation motif discovery on genome bins",
        "help_text": "Requires modkit pileup file with methylation data from Nanopore sequencing"
    },
    "nanomotif_pileup": {
        "type": "string",
        "format": "file-path",
        "description": "Path to modkit pileup file (BED format) with methylation data",
        "help_text": "Generate with: modkit pileup input.bam output.bed --cpg --ref assembly.fa"
    },
    "nanomotif_contamination": {
        "type": "boolean",
        "default": false,
        "description": "Run Nanomotif contamination detection",
        "help_text": "Uses methylation patterns to identify contamination in bins"
    }
}


// 5. EXEMPLO DE USO
// --------------------------------------------------------------------------

// Comando básico com nanomotif
nextflow run nf-core/mag \\
    --input samplesheet.csv \\
    --outdir results \\
    --run_nanomotif true \\
    --nanomotif_pileup pileup.bed \\
    -profile docker

// Com deteção de contaminação
nextflow run nf-core/mag \\
    --input samplesheet.csv \\
    --outdir results \\
    --run_nanomotif true \\
    --nanomotif_pileup pileup.bed \\
    --nanomotif_contamination true \\
    -profile docker


// 6. SAMPLESHEET UPDATE (opcional - se quiser pileup per-sample)
// --------------------------------------------------------------------------

// Formato atual do samplesheet.csv:
// sample,group,short_reads_1,short_reads_2,long_reads

// Formato estendido com pileup:
// sample,group,short_reads_1,short_reads_2,long_reads,pileup

// Exemplo:
sample1,group1,reads_R1.fq.gz,reads_R2.fq.gz,nanopore.fq.gz,sample1_pileup.bed
sample2,group1,reads_R1.fq.gz,reads_R2.fq.gz,nanopore.fq.gz,sample2_pileup.bed


// 7. TESTES (criar conf/test_nanomotif.config)
// --------------------------------------------------------------------------

params {
    config_profile_name        = 'Nanomotif test profile'
    config_profile_description = 'Minimal test for nanomotif integration'
    
    // Input
    input  = 'https://raw.githubusercontent.com/nf-core/test-datasets/mag/samplesheet.csv'
    outdir = './results_nanomotif'
    
    // Enable nanomotif
    run_nanomotif        = true
    nanomotif_pileup     = 'https://raw.githubusercontent.com/nf-core/test-datasets/mag/pileup.bed'
    
    // Speed up
    skip_spades                   = true
    skip_spadeshybrid             = true
    skip_taxonomic_classification = true
    skip_gtdbtk                   = true
}

// Correr teste:
// nextflow run nf-core/mag -profile test_nanomotif,docker


// 8. MULTIQC INTEGRATION
// --------------------------------------------------------------------------

// Adicionar em modules.config para publicar outputs do nanomotif
process {
    withName: 'NANOMOTIF_MOTIF_DISCOVERY' {
        publishDir = [
            path: { "${params.outdir}/Nanomotif/motifs" },
            mode: params.publish_dir_mode,
            pattern: "*.tsv"
        ]
    }
}


// =============================================================================
// NOTAS DE IMPLEMENTAÇÃO
// =============================================================================

/*
DEPENDÊNCIAS UPSTREAM:
- Requer modkit pileup gerado ANTES do pipeline
- Basecalling precisa incluir metilação (Dorado/Guppy com --modified-bases)

PONTO DE INTEGRAÇÃO:
- Após binning completo (MetaBAT2/MaxBin2/CONCOCT)
- Antes de bin refinement (DAS Tool)
- Paralelo ou antes de QC (CheckM/BUSCO)

OUTPUTS GERADOS:
- bin-motifs.tsv: Principal output, motivos por bin
- motifs-scored.tsv: Todos os motivos com scores
- bin_contamination.tsv: Contigs marcados como contaminação (se ativado)

PERFORMANCE:
- Leve a médio (~5-30 min dependendo do tamanho)
- Pode correr em paralelo com outros processos de QC

LIMITAÇÕES:
- Apenas para dados Nanopore com metilação
- Não aplicável a dados Illumina
- Requer pileup pré-gerado

VALOR ACRESCENTADO:
- Controlo de qualidade único baseado em epigenética
- Complementa CheckM/GUNC/BUSCO
- Recuperação de plasmídeos e elementos móveis
*/
