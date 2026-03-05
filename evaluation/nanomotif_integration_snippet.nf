/*
 * Snippet de integração (rascunho)
 * Local: workflows/mag.nf
 */

include { NANOMOTIF_MOTIF_DISCOVERY } from '../modules/local/nanomotif_motif_discovery/main'

// Exemplo de gate condicional
if (params.run_nanomotif) {
    // TODO:
    // 1) construir canal com [meta, assembly, pileup, contig_bin]
    // 2) garantir contig_bin por sample/assembly
    // 3) executar módulo

    NANOMOTIF_MOTIF_DISCOVERY(ch_nanomotif_input)
    ch_versions = ch_versions.mix(NANOMOTIF_MOTIF_DISCOVERY.out.versions)

    // outputs principais
    ch_nanomotif_bin_motifs = NANOMOTIF_MOTIF_DISCOVERY.out.bin_motifs
}
