process NANOMOTIF_MOTIF_DISCOVERY {
    tag "${meta.assembler}-${meta.id}"
    label 'process_medium'

    conda "${moduleDir}/environment.yml"
    container "${ workflow.containerEngine == 'singularity' && !task.ext.singularity_pull_docker_container ?
        'https://depot.galaxyproject.org/singularity/nanomotif:1.2.2--pyhdfd78af_0' :
        'biocontainers/nanomotif:1.2.2--pyhdfd78af_0' }"

    input:
    tuple val(meta), path(assembly), path(pileup), path(contig_bin)

    output:
    tuple val(meta), path("${prefix}/motifs.tsv")          , emit: motifs
    tuple val(meta), path("${prefix}/motifs-scored.tsv")   , emit: motifs_scored
    tuple val(meta), path("${prefix}/bin-motifs.tsv")      , emit: bin_motifs
    path "versions.yml"                                     , emit: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    prefix = task.ext.prefix ?: "${meta.assembler}-${meta.id}"
    """
    nanomotif motif_discovery \\
        ${assembly} \\
        ${pileup} \\
        -c ${contig_bin} \\
        -t ${task.cpus} \\
        --out ${prefix} \\
        ${args}

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        nanomotif: \$(nanomotif --version 2>&1 | sed 's/nanomotif //g')
    END_VERSIONS
    """

    stub:
    prefix = task.ext.prefix ?: "${meta.assembler}-${meta.id}"
    """
    mkdir -p ${prefix}
    touch ${prefix}/motifs.tsv
    touch ${prefix}/motifs-scored.tsv
    touch ${prefix}/bin-motifs.tsv

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        nanomotif: \$(nanomotif --version 2>&1 | sed 's/nanomotif //g')
    END_VERSIONS
    """
}
