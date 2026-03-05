#!/usr/bin/env python3
"""
Extract methylation sites from Dorado-basecalled BAM files.

Takes BAM with methylation tags (MM/ML) and extracts lightweight TSV
containing: position, reference, methylation_type, probability

Usage:
    python extract_methylation_sites.py input.bam output.tsv.gz
    
Input requirements:
    - BAM file from Dorado basecalling with --modified-bases 6mA,4mC,5mC_5hmCG
    - Must have MM (modification probability) and ML (modification likelihood) tags
    
Output:
    - TSV.gz with columns: ref_id, position, base, methyl_type, probability
    - Lightweight (~1-5% of original BAM size)
"""

import gzip
import argparse
import sys
import logging
from collections import defaultdict
from pathlib import Path

try:
    import pysam
except ImportError:
    print("Error: pysam required. Install with: pip install pysam")
    sys.exit(1)


def setup_logging(verbose=False):
    """Configure logging."""
    level = logging.DEBUG if verbose else logging.INFO
    logging.basicConfig(
        level=level,
        format='%(asctime)s - %(levelname)s - %(message)s',
        handlers=[
            logging.FileHandler('methylation_extraction.log'),
            logging.StreamHandler()
        ]
    )
    return logging.getLogger(__name__)


def decode_modifications(mm_string, ml_array, sequence):
    """
    Decode MM (modification probability) tags from BAM.
    
    MM format: e.g., "C+m?,0,1,5,10" or "A+a?,1,0,4"
    ML format: array of probabilities (0-255)
    
    Returns: list of (position, base, mod_type, probability)
    """
    modifications = []
    
    if mm_string is None or ml_array is None:
        return modifications
    
    # Parse MM string
    mod_type_map = {
        'C+m': '5mC',      # 5-methylcytosine
        'C+h': '5hmC',     # 5-hydroxymethylcytosine
        'A+a': '6mA',      # N6-methyladenine
        'C+x': '4mC',      # N4-methylcytosine
    }
    
    try:
        parts = mm_string.split(',')
        mod_info = parts[0]  # e.g., "C+m?" or "A+a?"
        
        # Extract base and modification type
        base = mod_info[0]
        mod_key = mod_info[:3]  # e.g., "C+m" or "A+a"
        
        if mod_key not in mod_type_map:
            return modifications
        
        methyl_type = mod_type_map[mod_key]
        
        # Get positions where modifications occur
        positions = [int(x) for x in parts[1:] if x]
        
        # Assign probabilities from ML array
        for i, pos in enumerate(positions):
            if i < len(ml_array):
                # Convert ML value (0-255) to probability (0-1)
                prob = ml_array[i] / 255.0
                
                # Verify position matches expected base
                if pos < len(sequence) and sequence[pos] == base:
                    modifications.append((pos, base, methyl_type, prob))
    
    except (IndexError, ValueError) as e:
        logging.warning(f"Failed to parse MM/ML tags: {e}")
    
    return modifications


def extract_methylation_from_bam(bam_path, output_path, min_probability=0.7):
    """
    Extract methylation sites from BAM file.
    
    Args:
        bam_path: Path to input BAM file
        output_path: Path to output TSV.gz file
        min_probability: Only include sites with prob >= this threshold
    
    Returns:
        Dictionary with statistics
    """
    stats = {
        'reads_processed': 0,
        'reads_with_modifications': 0,
        'total_sites': 0,
        'high_conf_sites': 0,
        'methyl_types': defaultdict(int)
    }
    
    try:
        bam_file = pysam.AlignmentFile(bam_path, "rb")
        logging.info(f"Opened BAM: {bam_path}")
    except Exception as e:
        logging.error(f"Failed to open BAM: {e}")
        return stats
    
    with gzip.open(output_path, 'wt') as out_f:
        # Write header
        out_f.write("ref_id\tposition\tbase\tmethyl_type\tprobability\n")
        
        try:
            for read in bam_file.fetch(until_eof=True):
                stats['reads_processed'] += 1
                
                if stats['reads_processed'] % 100000 == 0:
                    logging.info(f"Processed {stats['reads_processed']} reads...")
                
                # Skip unmapped reads
                if read.is_unmapped:
                    continue
                
                # Get reference info
                ref_id = bam_file.getrname(read.reference_id) if read.reference_id >= 0 else None
                if ref_id is None:
                    continue
                
                # Extract MM/ML tags
                mm_tag = read.get_tag('MM') if read.has_tag('MM') else None
                ml_tag = read.get_tag('ML') if read.has_tag('ML') else None
                
                if mm_tag is None or ml_tag is None:
                    continue
                
                stats['reads_with_modifications'] += 1
                seq = read.query_sequence
                
                # Decode modifications
                modifications = decode_modifications(mm_tag, ml_tag, seq)
                
                for pos, base, methyl_type, prob in modifications:
                    stats['total_sites'] += 1
                    stats['methyl_types'][methyl_type] += 1
                    
                    if prob >= min_probability:
                        stats['high_conf_sites'] += 1
                        # Convert read-relative position to reference-relative (approximately)
                        ref_pos = read.reference_start + pos if read.reference_start is not None else pos
                        out_f.write(f"{ref_id}\t{ref_pos}\t{base}\t{methyl_type}\t{prob:.3f}\n")
        
        finally:
            bam_file.close()
    
    return stats


def main():
    parser = argparse.ArgumentParser(
        description='Extract methylation sites from Dorado-basecalled BAM files',
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""
Examples:
    python extract_methylation_sites.py sample.bam sample_methyl.tsv.gz
    python extract_methylation_sites.py --min-prob 0.8 sample.bam sample_methyl.tsv.gz
        """
    )
    
    parser.add_argument('input_bam', help='Input BAM file (with MM/ML tags)')
    parser.add_argument('output_tsv', help='Output TSV.gz file')
    parser.add_argument('--min-prob', type=float, default=0.7,
                        help='Minimum probability threshold (default: 0.7)')
    parser.add_argument('--verbose', '-v', action='store_true',
                        help='Verbose logging')
    
    args = parser.parse_args()
    
    logger = setup_logging(args.verbose)
    
    # Validate inputs
    input_path = Path(args.input_bam)
    if not input_path.exists():
        logger.error(f"Input BAM not found: {input_path}")
        sys.exit(1)
    
    output_path = Path(args.output_tsv)
    output_path.parent.mkdir(parents=True, exist_ok=True)
    
    logger.info(f"Extracting methylation from: {input_path}")
    logger.info(f"Output will be written to: {output_path}")
    logger.info(f"Minimum probability threshold: {args.min_prob}")
    
    # Extract methylation
    stats = extract_methylation_from_bam(
        str(input_path), 
        str(output_path),
        min_probability=args.min_prob
    )
    
    # Report statistics
    logger.info("\n" + "="*60)
    logger.info("EXTRACTION STATISTICS")
    logger.info("="*60)
    logger.info(f"Reads processed: {stats['reads_processed']:,}")
    logger.info(f"Reads with modifications: {stats['reads_with_modifications']:,}")
    logger.info(f"Total methylation sites: {stats['total_sites']:,}")
    logger.info(f"High-confidence sites (prob >= {args.min_prob}): {stats['high_conf_sites']:,}")
    
    if stats['total_sites'] > 0:
        logger.info("\nMethylation types:")
        for methyl_type, count in sorted(stats['methyl_types'].items()):
            pct = 100.0 * count / stats['total_sites']
            logger.info(f"  {methyl_type}: {count:,} ({pct:.1f}%)")
    
    logger.info("="*60)
    
    output_size_mb = output_path.stat().st_size / (1024**2)
    logger.info(f"Output file size: {output_size_mb:.2f} MB")
    
    logger.info("✓ Extraction complete")
    
    return 0


if __name__ == '__main__':
    sys.exit(main())
