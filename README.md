# Nanomotif integration workspace

Objetivo: avaliar se o `nanomotif` é adequado para produção e preparar integração no `nf-core/mag`, começando pelo módulo.

## Estrutura criada

- `upstream/nanomotif/` -> clone oficial do projeto `MicrobialDarkMatter/nanomotif`
- `upstream/nf-core-mag/` -> clone oficial do pipeline `nf-core/mag`
- `upstream/nf-core-mag/modules/local/nanomotif_motif_discovery/` -> módulo inicial criado
- `evaluation/` -> notas de avaliação técnica e plano de integração

## Estado atual

- ✅ Repositórios clonados
- ✅ Módulo inicial `NANOMOTIF_MOTIF_DISCOVERY` criado
- 🔄 Fase seguinte: ligar módulo ao workflow e validar com dados reais + benchmark

## Módulo criado

- `modules/local/nanomotif_motif_discovery/main.nf`
- `modules/local/nanomotif_motif_discovery/environment.yml`

Este módulo executa:

```bash
nanomotif motif_discovery -t <threads> <assembly> <pileup> -c <contig_bin> --out nanomotif_out
```

Output principal:

- `nanomotif_out/bin-motifs.tsv`
