# twist_cgp_mane_exons_panel_beds

Builds the Twist CGP (Atlas) exon BEDs for VEP 115 (RefSeq GCF_000001405.40-RS_2024_08), and checks that the
result is byte-identical to the released files.

| Output | Columns | Used by | Released as |
|---|---|---|---|
| `GCF_000001405.40_GRCh38.p14_genomic_2024_08.twist_cgp_mane.exons_5bp_v1.0.0.bed` | chrom, start, end, transcript | eggd_vep `panel_bed` | `project-JG3GG884YjyzxQFFf00YB8by:file-JG46Gy04Yjyz3F4pf5x9XY2F` |
| `GCF_000001405.40_GRCh38.p14_genomic_2024_08.twist_cgp_mane.symbols.exons_5bp_v1.0.0.bed` | chrom, start, end, symbol, transcript, exon | eggd_athena `exons_file` | `project-JG3GG884YjyzxQFFf00YB8by:file-JG48z3Q4YjyvvjZ7gVXGYx5Z` |

Both are cut from 7-column intermediate BEDs (the source exons TSV columns plus a MANE tag). The work folder
also keeps those intermediates (`…twist_cgp_mane.exons_5bp.bed`, `…twist_cgp_mane.symbols.exons_5bp.bed`) and
the step files `twist_cgp_genes.txt`, `twist_cgp_hgnc.tsv`, `twist_cgp_mane_transcripts.tsv` and
`nr_exons_5bp.tsv`.

## What the BEDs contain

- **Genes:** the 562 symbols on Twist's CGP gene list (sheet `Genes`, column A), mapped to current HGNC IDs.
  26 are old symbols, mapped through HGNC `prev_symbol`; two genes are listed under both names
  (COP1/RFWD2, ELOC/TCEB1), giving 560 genes.
- **Transcripts:** the MANE v1.4 Select (560) and MANE Plus Clinical (16) transcripts of those genes: 576,
  of which 574 are coding (NM_) and 2 non-coding (NR_: TERC, MALAT1). Tags come from the MANE v1.4 GFF, not
  the RS_2024_08 GFF, which tags TERC/MALAT1 as RefSeq Select and has the MANE tag for MUC16/RYBP only on
  their patch copies.
- **Rows:** for the coding transcripts, the rows of the VEP 115 exons TSV, unchanged. Each row is one coding
  segment (the coding part of one exon) ±5 bp, so UTR-only exons are absent (8,482 rows). TERC and MALAT1
  have no coding sequence, so their single exon ±5 bp is taken from the RS_2024_08 GFF (2 rows). 8,484 rows
  in total.
- **Format:** GRCh38, 0-based start, no `chr` prefix, sorted by chromosome (1–22, X, Y), start, end. No panel
  gene is on Y.

## Steps

0. Download the six inputs by DNAnexus ID and check their SHA-256.
1. Read the gene symbols from the Twist spreadsheet.
2. Map each symbol to an approved HGNC ID; current symbols win over previous symbols.
3. List the MANE v1.4 Select and Plus Clinical transcripts of those HGNC IDs.
4. Build the TERC and MALAT1 rows from their RS_2024_08 GFF exons (start − 1 − 5, end + 5).
5. Keep the exons TSV rows for the step 3 transcripts, add the MANE tag, and append the TERC and MALAT1 rows.
6. Sort.
7. Cut the released files: columns 1, 2, 3, 5 (panel BED) and 1–6 (symbols BED).
8. Check the SHA-256 of all four outputs against the released files.

The script stops if any input checksum, the exons TSV column count, a count after steps 1–6, or an output
checksum differs from the released build.

## Inputs

| File | DNAnexus | Origin |
|---|---|---|
| `GCF_000001405.40_GRCh38.p14_genomic_2024_08.exons_5bp.tsv` | `project-Fkb6Gkj433GVVvj73J7x8KbV:file-JG3Kpq04J0jBKq33J45QJ2z6` | VEP 115 exons file (Confluence page 4884496433) |
| `GCF_000001405.40_GRCh38.p14_genomic_2024_08.symbols.exons_5bp.tsv` | `project-Fkb6Gkj433GVVvj73J7x8KbV:file-JG3Kvf04J0j1gbFbXyJqy14Q` | Same rows with gene symbols (page 4886986761) |
| `GCF_000001405.40_GRCh38.p14_genomic_2024_08.gff.gz` | `project-Fkb6Gkj433GVVvj73J7x8KbV:file-JG3F9B84J0j5414Jf8xPj2xB` | NCBI RefSeq RS_2024_08 (page 4886331406) |
| `MANE.GRCh38.v1.4.refseq_genomic.gff.gz` | `project-JG3F1J04J0j73kfZP6B9GpGZ:file-JG3Q5j84B4X661v3Kg34ppK1` | NCBI MANE release 1.4 |
| `hgnc_complete_set_20261126.txt` | `project-JG3GG884YjyzxQFFf00YB8by:file-JG439k04YjyVK6x4Jk9pFG7g` | HGNC complete set, downloaded 2026-11-26 (see below) |
| `Twist_CGP_DNA_PanelContent.xlsx` | `project-JG3GG884YjyzxQFFf00YB8by:file-JG439jj4YjyVK6x4Jk9pFG7b` | Twist CGP panel content (same Genes sheet as Twist's design zip) |

The HGNC download URL (`https://storage.googleapis.com/public-download-files/hgnc/tsv/tsv/hgnc_complete_set.txt`)
always serves the latest release, so re-downloading it will not reproduce these BEDs. The dated copy on
DNAnexus is the controlled input.

## Usage

Requires `dx` (logged in), GNU awk/coreutils, and Python 3 with `openpyxl`.

```bash
bash twist_cgp_mane_exons_panel_beds.sh <empty_work_dir>
# PYTHON=/path/to/python3 bash twist_cgp_mane_exons_panel_beds.sh <empty_work_dir>   # to choose the interpreter
```

## Known caveat: MUC16 and RYBP

MANE v1.4 places MUC16 (NM_001401501.2) and RYBP (NM_012234.7) on GRCh38 fix patches, because the main
chromosome sequence does not match those transcripts. The pipeline reference (GIABv3 no-alt,
`project-Fkb6Gkj433GVVvj73J7x8KbV:file-Gb7578Q4XGyQ8xfvyxJkBgx7` .fai) has no fix-patch contigs, so these BEDs
use RefSeq's alignment of the same transcripts to the main chromosomes. That alignment is incomplete and its
exon numbers differ from MANE's; the script header gives the counts.
