# Avaliação: Nanomotif no nf-core/mag

## Resumo rápido

Integração **é possível**, mas depende de duas adaptações chave no `nf-core/mag`:

1. gerar (ou receber como input) `modkit pileup` por amostra/assembly;
2. produzir `contig_bin.tsv` por amostra/assembly no formato esperado pelo `nanomotif`.

Sem `pileup` de metilação, o `nanomotif` não pode correr.

## Onde integrar no fluxo

Ponto recomendado no `workflows/mag.nf` (clone local):

- Após a etapa de binning/post-binning, quando já existem:
  - assembly por amostra,
  - relação contig-bin (ou informação suficiente para gerar),
  - metadados estabilizados.

Canal candidato para base da integração:

- `ch_input_for_postbinning` (bins finais)
- `BINNING_PREPARATION.out.grouped_mappings` (assembly + bams/bais)

## Módulo inicial criado

No clone de trabalho:

- `upstream/nf-core-mag/modules/local/nanomotif_motif_discovery/main.nf`
- `upstream/nf-core-mag/modules/local/nanomotif_motif_discovery/environment.yml`

Inputs esperados do módulo:

- `tuple val(meta), path(assembly), path(pileup), path(contig_bin)`

Output principal:

- `bin-motifs.tsv`

## Gap técnico para fechar

- `nf-core/mag` não gera `modkit pileup` por padrão.
- O mapa `contig_to_bin_map.tsv` atual é agregado/global; para `nanomotif` é melhor um `contig_bin.tsv` por unidade de análise.
- Definir escopo inicial: correr apenas em assemblies long-read/hybrid com dados ONT (onde metilação faz sentido).

## Plano mínimo (MVP)

1. Criar subworkflow local `NANOMOTIF` com:
   - geração de `contig_bin.tsv` por sample/assembly;
   - execução de `NANOMOTIF_MOTIF_DISCOVERY`.
2. Adicionar parâmetro booleano no `nf-core/mag` (ex: `--run_nanomotif`).
3. Integrar módulo no `workflows/mag.nf` atrás de gate condicional.
4. Publicar resultados em `outdir/Nanomotif/`.
5. Validar com 1 dataset ONT pequeno e medir custo (tempo/RAM).

## Critérios para decidir se "é bom"

- Taxa de sucesso por amostra (sem falhas de execução)
- Tempo por assembly e memória em ambiente HPC
- Consistência biológica dos motivos (bin-motifs.tsv)
- Ganho prático para decontaminação/refino de bins
- Facilidade de manutenção no pipeline (complexidade operacional)
