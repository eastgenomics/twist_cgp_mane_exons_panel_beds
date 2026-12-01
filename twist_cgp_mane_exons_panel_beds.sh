#!/usr/bin/env bash
# =============================================================================
# twist_cgp_mane_exons_panel_beds.sh
#
# Builds the Twist CGP (Atlas) MANE exon BEDs for VEP 115 (RefSeq
# GCF_000001405.40-RS_2024_08). This script is the provenance for:
#
#   GCF_000001405.40_GRCh38.p14_genomic_2024_08.twist_cgp_mane.exons_5bp_v1.0.0.bed
#       4 columns: chrom, start, end, transcript
#       Used as eggd_vep `panel_bed` (eggd_vep reads the transcript filter
#       from column 4). Released as
#       project-JG3GG884YjyzxQFFf00YB8by:file-JG46Gy04Yjyz3F4pf5x9XY2F
#
#   GCF_000001405.40_GRCh38.p14_genomic_2024_08.twist_cgp_mane.symbols.exons_5bp_v1.0.0.bed
#       6 columns: chrom, start, end, gene symbol, transcript, exon number
#       Used as eggd_athena `exons_file`. Released as
#       project-JG3GG884YjyzxQFFf00YB8by:file-JG48z3Q4YjyvvjZ7gVXGYx5Z
#
# Both are cut from 7-column intermediate BEDs (the 6 columns of the source
# exons TSV plus a MANE tag), which this script also writes.
#
# -----------------------------------------------------------------------------
# WHAT THE FILES CONTAIN
# -----------------------------------------------------------------------------
# Genes:       the 562 symbols in sheet "Genes", column A, of Twist's panel
#              content spreadsheet. 26 are old symbols; they are mapped to the
#              current HGNC ID through the HGNC "prev_symbol" column. Two genes
#              are listed twice (COP1 = RFWD2, ELOC = TCEB1), giving 560 genes.
# Transcripts: every MANE v1.4 Select (560) and MANE Plus Clinical (16)
#              transcript of those 560 genes = 576 transcripts
#              (574 coding NM_, 2 non-coding NR_: TERC and MALAT1).
# Rows:        for the 574 NM_ transcripts, the rows of the VEP 115 exons TSV,
#              copied unchanged. Each row is one CODING SEGMENT of an exon
#              (CDS +/- 5 bp), so exons that are entirely UTR are not present
#              and partly-UTR exons are trimmed to their coding bases
#              (8,482 rows).
#              The 2 NR_ transcripts have no CDS, so they are absent from the
#              exons TSV; their single exon (+/- 5 bp) is taken from the
#              RS_2024_08 GFF instead (2 rows). Total 8,484 rows.
# Coordinates: GRCh38, 0-based BED start, chromosomes without "chr"; sorted
#              1-22, X, Y (no panel gene is on Y, so rows are on 1-22 and X).
#
# Known caveat (MUC16 NM_001401501.2, RYBP NM_012234.7): MANE v1.4 places
# these two transcripts on GRCh38 fix patches (chr19_MU273384v1_fix,
# chr3_KN538364v1_fix) because the primary chromosome sequence does not match
# the transcript there. The exons TSV, and so these BEDs, hold RefSeq's
# alignment of the same transcript to the primary chromosome. That alignment
# has 93 of MUC16's 113 coding segments (43,746 of 46,050 coding bp) and 4 of
# RYBP's 5 (657 of 687 coding bp). The exon numbers in column 6 follow that
# primary-chromosome alignment, not MANE's numbering.
#
# -----------------------------------------------------------------------------
# INPUTS (each is downloaded by DNAnexus ID and its SHA-256 checked below)
# -----------------------------------------------------------------------------
#  1. GCF_000001405.40_GRCh38.p14_genomic_2024_08.exons_5bp.tsv
#     VEP 115 exons file with HGNC IDs (CDS +/- 5 bp per row).
#     Provenance: Confluence page 4884496433 (DV space).
#  2. GCF_000001405.40_GRCh38.p14_genomic_2024_08.symbols.exons_5bp.tsv
#     The same rows with gene symbols in column 4 instead of HGNC IDs.
#     Provenance: Confluence page 4886986761.
#  3. GCF_000001405.40_GRCh38.p14_genomic_2024_08.gff.gz
#     RefSeq annotation release GCF_000001405.40-RS_2024_08 (the release in
#     the VEP 115 RefSeq cache). Source of the TERC and MALAT1 exons.
#     Provenance: Confluence page 4886331406; from
#     https://ftp.ncbi.nlm.nih.gov/refseq/H_sapiens/annotation/annotation_releases/GCF_000001405.40-RS_2024_08/
#  4. MANE.GRCh38.v1.4.refseq_genomic.gff.gz
#     MANE v1.4, built on RS_2024_08. Source of the MANE Select / Plus
#     Clinical tags (the RS_2024_08 GFF's own tags are not used: it tags
#     TERC/MALAT1 as RefSeq Select and has the MANE tag for MUC16/RYBP only
#     on their patch copies).
#     From https://ftp.ncbi.nlm.nih.gov/refseq/MANE/MANE_human/release_1.4/
#  5. hgnc_complete_set_20261126.txt
#     HGNC complete set, downloaded on 2026-11-26 from
#     https://storage.googleapis.com/public-download-files/hgnc/tsv/tsv/hgnc_complete_set.txt
#     (that URL always serves the latest release, so the dated copy on
#     DNAnexus is the controlled input).
#  6. Twist_CGP_DNA_PanelContent.xlsx
#     Twist Oncology DNA CGP panel content spreadsheet; the gene list is
#     sheet "Genes", column A. Its "Genes" sheet has the same 562 symbols and
#     purposes as "Twist Onoclogy DNA CGP Panel - Content.XLSX" in Twist's
#     twist_Oncology_DNA_CGP_Panel_Bed_Files.zip
#     (project-JG3GG884YjyzxQFFf00YB8by:file-JG441p84Yjyy26qGZ0KbzjV6),
#     although the two workbooks are not byte-identical.
#
# -----------------------------------------------------------------------------
# REQUIREMENTS
# -----------------------------------------------------------------------------
#   dx (dxpy) logged in; GNU awk, sort, cut, comm, sha256sum, zcat;
#   Python 3 with openpyxl (set PYTHON to choose the interpreter).
#   Checked with: dx v0.416.0, GNU Awk 5.0.1, GNU coreutils 8.30,
#   Python 3.8.10, openpyxl 3.1.5.
#
# USAGE
#   bash twist_cgp_mane_exons_panel_beds.sh <empty_work_dir>
#
# The script stops on any error, and on any count or checksum that differs
# from the released build. It ends by comparing the SHA-256 of each output
# with the released file.
# =============================================================================

set -euo pipefail
export LC_ALL=C                       # fixed byte-order sorting, any machine

WORKDIR=${1:?usage: $0 <empty_work_dir>}
PYTHON=${PYTHON:-python3}

mkdir -p "$WORKDIR"
cd "$WORKDIR"

# Stop with a message if a count is not what the released build produced.
expect() {  # expect <description> <expected> <actual>
    if [[ "$2" != "$3" ]]; then
        echo "FAILED: $1: expected $2, got $3" >&2
        exit 1
    fi
    echo "ok: $1 = $3"
}

# -----------------------------------------------------------------------------
# Step 0. Download the inputs by DNAnexus ID and check their SHA-256.
# -----------------------------------------------------------------------------
REF=project-Fkb6Gkj433GVVvj73J7x8KbV       # 001_Reference
PANELS=project-JG3GG884YjyzxQFFf00YB8by    # 004_261125_GCF_000001405.40_GRCh38.p14_genomic_2024_08_atlas_panel_beds
                                           # (the HGNC file and Twist spreadsheet are not in 001_Reference)
RS2408=project-JG3F1J04J0j73kfZP6B9GpGZ    # 004_261125_GCF_000001405.40_GRCh38-RS_2024_08 (MANE v1.4 is not in 001_Reference)

base=GCF_000001405.40_GRCh38.p14_genomic_2024_08
tsv=${base}.exons_5bp.tsv
sym_tsv=${base}.symbols.exons_5bp.tsv
gff=${base}.gff.gz
mane=MANE.GRCh38.v1.4.refseq_genomic.gff.gz
hgnc=hgnc_complete_set_20261126.txt
xlsx=Twist_CGP_DNA_PanelContent.xlsx

# file name <tab> DNAnexus ID <tab> expected SHA-256
inputs="\
$tsv	$REF:file-JG3Kpq04J0jBKq33J45QJ2z6	9ef06c3c17adf6e48934721ed38dfb9a4127e4447aab26b8345eb77666721db7
$sym_tsv	$REF:file-JG3Kvf04J0j1gbFbXyJqy14Q	abd86bc57fb7a265d10278c2cdc93cb416fa3b14cdbc20c6fcbc661fca19fb8f
$gff	$REF:file-JG3F9B84J0j5414Jf8xPj2xB	b13607bdad3a7e2a5e9a666b19ced424800ddc43dd3b68d8725ef3ea6125162a
$mane	$RS2408:file-JG3Q5j84B4X661v3Kg34ppK1	27b89d5e2e2be63bfef23902d85f6cebeece6e9f80ab05c2be119fd7d41558a7
$hgnc	$PANELS:file-JG439k04YjyVK6x4Jk9pFG7g	46b83736ec351f15e22331575dce2f08416c5233765b26a08c65e6b42e56b651
$xlsx	$PANELS:file-JG439jj4YjyVK6x4Jk9pFG7b	2f61ab3ed6a099f141fe37b574eb7540753baa85226ee9947ad0beb5a7171fa4"

while IFS=$'\t' read -r name id sha; do
    [[ -e "$name" ]] || dx download "$id" -o "$name" --no-progress
    echo "$sha  $name" | sha256sum -c - || { echo "FAILED: $name checksum" >&2; exit 1; }
done <<< "$inputs"

# Both exons TSVs must have exactly 6 columns: steps 5 and 7 select columns by number.
expect "columns in the exons TSV"         6 "$(awk -F'\t' '{print NF}' $tsv | sort -u)"
expect "columns in the symbols exons TSV" 6 "$(awk -F'\t' '{print NF}' $sym_tsv | sort -u)"

# -----------------------------------------------------------------------------
# Step 1. Twist CGP gene symbols: sheet "Genes", column A, header skipped.
# -----------------------------------------------------------------------------
"$PYTHON" -I -c "
import openpyxl
ws = openpyxl.load_workbook('$xlsx', read_only=True)['Genes']
for r in ws.iter_rows(min_row=2, max_col=1, values_only=True):
    if r[0]: print(str(r[0]).strip())
" > twist_cgp_genes.txt

expect "Twist gene symbols" 562 "$(wc -l < twist_cgp_genes.txt)"

# -----------------------------------------------------------------------------
# Step 2. Map each symbol to a current HGNC ID.
#
# HGNC complete set columns used (header names in brackets): 1 = HGNC ID (hgnc_id),
# 2 = approved symbol (symbol), 6 = status (status),
# 10 = previous symbols (prev_symbol; "A|B|C", sometimes quoted).
# Only "Approved" genes are considered.
# A symbol that is a current approved symbol is mapped to that gene, even if
# it is also another gene's previous symbol (e.g. TCF3, TRAF2). Otherwise it
# is looked up among previous symbols. If an old symbol matched two genes,
# both are written comma-separated, so the grep below would count it.
#
# Output twist_cgp_hgnc.tsv: symbol, HGNC ID, approved symbol, current|previous
# -----------------------------------------------------------------------------
awk -F'\t' -v OFS='\t' 'NR==FNR {want[$1]; next} FNR==1 {next} $6=="Approved" {
    if ($2 in want) cur[$2]=$1"\t"$2
    n=split($10,p,"|"); for (i=1;i<=n;i++) {gsub(/"/,"",p[i]); if (p[i] in want) prev[p[i]]=prev[p[i]] (prev[p[i]]?",":"") $1"\t"$2}}
  END {for (s in want) print s, (s in cur ? cur[s]"\tcurrent" : (s in prev ? prev[s]"\tprevious" : "NONE\t-\tunmapped"))}' \
  twist_cgp_genes.txt $hgnc | sort > twist_cgp_hgnc.tsv

expect "symbols matched as current"  536 "$(awk -F'\t' '$4=="current"'  twist_cgp_hgnc.tsv | wc -l)"
expect "symbols matched as previous" 26  "$(awk -F'\t' '$4=="previous"' twist_cgp_hgnc.tsv | wc -l)"
expect "unmapped symbols"            0   "$(awk -F'\t' '$4=="unmapped"' twist_cgp_hgnc.tsv | wc -l)"
expect "ambiguous previous symbols"  0   "$(grep -c ',' twist_cgp_hgnc.tsv || true)"
expect "distinct HGNC IDs"           560 "$(cut -f2 twist_cgp_hgnc.tsv | sort -u | wc -l)"

# -----------------------------------------------------------------------------
# Step 3. MANE v1.4 Select and Plus Clinical transcripts of those HGNC IDs.
#
# Reads the transcript-level records of the MANE GFF (not gene, exon or CDS
# rows) that carry a MANE tag, keeps those whose HGNC ID is in step 2's list,
# and writes: HGNC ID, transcript, MANE_Select | MANE_Plus_Clinical.
# -----------------------------------------------------------------------------
zcat $mane | awk -F'\t' -v OFS='\t' 'NR==FNR {h[$2]; next} $3!="exon" && $3!="CDS" && $3!="gene" && $9~/tag=MANE/ {
    match($9,/HGNC:HGNC:[0-9]+/); x=substr($9,RSTART+5,RLENGTH-5); if (!(x in h)) next
    match($9,/transcript_id=[^;]+/)
    print x, substr($9,RSTART+14,RLENGTH-14), ($9~/MANE Plus Clinical/ ? "MANE_Plus_Clinical" : "MANE_Select")}' \
  twist_cgp_hgnc.tsv - | sort -u > twist_cgp_mane_transcripts.tsv

expect "MANE Select transcripts"        560 "$(awk -F'\t' '$3=="MANE_Select"'        twist_cgp_mane_transcripts.tsv | wc -l)"
expect "MANE Plus Clinical transcripts" 16  "$(awk -F'\t' '$3=="MANE_Plus_Clinical"' twist_cgp_mane_transcripts.tsv | wc -l)"

# Transcripts with no row in the exons TSV. Only the two non-coding NR_
# transcripts are expected, because the TSV holds coding segments only.
missing=$(comm -23 <(cut -f2 twist_cgp_mane_transcripts.tsv | sort -u) <(cut -f5 $tsv | sort -u) | paste -sd ' ')
expect "transcripts missing from the exons TSV" "NR_001566.3 NR_002819.5" "$missing"

# -----------------------------------------------------------------------------
# Step 4. TERC NR_001566.3 and MALAT1 NR_002819.5 exons from the RS_2024_08
# GFF, in the same layout as the TSV rows.
#
# Keeps exon records on primary chromosomes (NC_0000..) for the NR_
# transcripts listed in step 3. GFF is 1-based inclusive, BED is 0-based
# half-open, so start = GFF start - 1 - 5 and end = GFF end + 5.
# The chromosome is read from the accession: NC_000003.12 -> 3,
# NC_000023 -> X, NC_000024 -> Y. The exon number is the last field of the
# exon ID (exon-NR_001566.3-1 -> 1).
#
# Output nr_exons_5bp.tsv: chrom, start, end, HGNC ID, symbol, transcript,
# exon number, MANE tag.
# -----------------------------------------------------------------------------
zcat $gff | awk -F'\t' -v OFS='\t' 'NR==FNR {tag[$2]=$3; next}
  $3=="exon" && $1~/^NC_0000/ && match($9,/transcript_id=NR_[^;]+/) {
    t=substr($9,RSTART+14,RLENGTH-14); if (!(t in tag)) next
    match($9,/HGNC:HGNC:[0-9]+/); h=substr($9,RSTART+5,RLENGTH-5)
    match($9,/gene=[^;]+/);       g=substr($9,RSTART+5,RLENGTH-5)
    match($9,/ID=exon-[^;]+/);    n=substr($9,RSTART,RLENGTH); sub(/.*-/,"",n)
    split($1,a,/[_.]/); c=a[2]+0; c=(c==23 ? "X" : (c==24 ? "Y" : c))
    print c, $4-1-5, $5+5, h, g, t, n, tag[t]}' twist_cgp_mane_transcripts.tsv - > nr_exons_5bp.tsv

cat nr_exons_5bp.tsv
expect "TERC and MALAT1 exon rows" 2 "$(wc -l < nr_exons_5bp.tsv)"

# -----------------------------------------------------------------------------
# Step 5. Build the 7-column BEDs (HGNC ID version and symbols version).
#
# 5a. Keep the TSV rows whose transcript (column 5) is one of the step 3
#     transcripts, and append the MANE tag as column 7. The rows are
#     otherwise unchanged.
# 5b. Append the TERC and MALAT1 rows; nr_exons_5bp.tsv has both the HGNC ID
#     (column 4) and the symbol (column 5), so each file takes the one it
#     needs.
# -----------------------------------------------------------------------------
out=${base}.twist_cgp_mane

awk -F'\t' -v OFS='\t' 'NR==FNR {tag[$2]=$3; next} $5 in tag {print $0, tag[$5]}' \
  twist_cgp_mane_transcripts.tsv $tsv     > ${out}.exons_5bp_unsorted.bed
awk -F'\t' -v OFS='\t' 'NR==FNR {tag[$2]=$3; next} $5 in tag {print $0, tag[$5]}' \
  twist_cgp_mane_transcripts.tsv $sym_tsv > ${out}.symbols.exons_5bp_unsorted.bed

expect "coding segment rows (HGNC version)"    8482 "$(wc -l < ${out}.exons_5bp_unsorted.bed)"
expect "coding segment rows (symbols version)" 8482 "$(wc -l < ${out}.symbols.exons_5bp_unsorted.bed)"

cut -f1-4,6-8 nr_exons_5bp.tsv >> ${out}.exons_5bp_unsorted.bed           # chrom start end HGNC   transcript exon tag
cut -f1-3,5-8 nr_exons_5bp.tsv >> ${out}.symbols.exons_5bp_unsorted.bed   # chrom start end symbol transcript exon tag

# -----------------------------------------------------------------------------
# Step 6. Sort by chromosome (1-22, X, Y), then start, then end.
#   -k1,1V  natural order on chromosome (2 before 10; X and Y last)
#   -k2,2n  numeric start;  -k3,3n  numeric end
#   -s      stable: rows with identical coordinates keep their input order
# -----------------------------------------------------------------------------
sort -s -k1,1V -k2,2n -k3,3n ${out}.exons_5bp_unsorted.bed         > ${out}.exons_5bp.bed
sort -s -k1,1V -k2,2n -k3,3n ${out}.symbols.exons_5bp_unsorted.bed > ${out}.symbols.exons_5bp.bed

expect "rows in 7-column BED"         8484 "$(wc -l < ${out}.exons_5bp.bed)"
expect "rows in 7-column symbols BED" 8484 "$(wc -l < ${out}.symbols.exons_5bp.bed)"

# -----------------------------------------------------------------------------
# Step 7. Released files: keep only the columns each app reads.
#   eggd_vep panel_bed:     chrom, start, end, transcript             (1,2,3,5)
#   eggd_athena exons_file: chrom, start, end, symbol, transcript, exon (1-6)
# -----------------------------------------------------------------------------
cut -f 1,2,3,5 ${out}.exons_5bp.bed         > ${out}.exons_5bp_v1.0.0.bed
cut -f 1-6     ${out}.symbols.exons_5bp.bed > ${out}.symbols.exons_5bp_v1.0.0.bed

# -----------------------------------------------------------------------------
# Step 8. Compare every output with the released build (SHA-256).
# -----------------------------------------------------------------------------
sha256sum -c - <<EOF
a1c297ae4eaa005f649745294178ea38396f6c014ba27a412edc44a46321c256  ${out}.exons_5bp.bed
91b870f68668711ab1608e97a295b9ee8203b4f610bc74fb7ad5364e130394c8  ${out}.symbols.exons_5bp.bed
8df1b878bbfc0f3f58a3d706e92296b1dcb076e07b26bc0097f267de0d222e3b  ${out}.exons_5bp_v1.0.0.bed
331f953959012f2ac3e7d17f9c74da5a405bd1168ec1af0bf2d3624c00735238  ${out}.symbols.exons_5bp_v1.0.0.bed
EOF
