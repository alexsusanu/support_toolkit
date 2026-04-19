#!/usr/bin/env python3
"""
Convert PDF/DOCX files to Markdown.

Setup:
    python3 -m venv venv
    source venv/bin/activate  # Linux/WSL
    venv\\Scripts\\activate     # Windows
    pip install pymupdf tqdm

Requirements:
    - pymupdf (for PDF)
    - tqdm (progress bar)
    - pandoc installed on system (for DOCX)

Usage:
    # Single file
    python convert_to_md.py document.pdf
    python convert_to_md.py document.docx
    
    # Multiple files
    python convert_to_md.py file1.pdf file2.docx file3.pdf
    
    # Entire folder (recursive)
    python convert_to_md.py /path/to/folder
    
    # Split into multiple files (one per page/section)
    python convert_to_md.py document.pdf --split
    
    # Custom output directory
    python convert_to_md.py document.pdf --output /path/to/output
    
    # Skip already converted files
    python convert_to_md.py /path/to/folder --skip-existing
    
    # Verbose logging
    python convert_to_md.py document.pdf --verbose
"""

import sys
import subprocess
import logging
import argparse
import time
from pathlib import Path
from datetime import datetime
from tqdm import tqdm

# Setup logging
LOG_FILE = Path(__file__).parent / "convert_to_md.log"
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s [%(levelname)s] %(message)s',
    handlers=[
        logging.FileHandler(LOG_FILE),
        logging.StreamHandler()
    ]
)
log = logging.getLogger(__name__)


class ConversionStats:
    def __init__(self):
        self.success = 0
        self.failed = 0
        self.skipped = 0
        self.total_pages = 0
        self.start_time = time.time()
        self.errors = []
    
    def summary(self):
        elapsed = time.time() - self.start_time
        return (
            f"\n{'='*50}\n"
            f"CONVERSION COMPLETE\n"
            f"{'='*50}\n"
            f"✓ Success:  {self.success}\n"
            f"✗ Failed:   {self.failed}\n"
            f"⊘ Skipped:  {self.skipped}\n"
            f"Pages:      {self.total_pages}\n"
            f"Time:       {elapsed:.1f}s\n"
            f"{'='*50}"
        )


def pdf_to_md(pdf_path: Path, output_dir: Path, split: bool, stats: ConversionStats) -> bool:
    try:
        import fitz  # pymupdf
    except ImportError:
        log.error("pymupdf not installed. Run: pip install pymupdf")
        return False
    
    try:
        log.info(f"PDF: {pdf_path.name}")
        doc = fitz.open(pdf_path)
        total_pages = len(doc)
        stats.total_pages += total_pages
        log.info(f"     Pages: {total_pages}")
        
        # Create images folder - replace spaces with underscores
        safe_name = pdf_path.stem.replace(' ', '_')
        images_folder_name = f"{safe_name}_images"
        images_dir = output_dir / images_folder_name
        images_dir.mkdir(parents=True, exist_ok=True)
        img_count = 0
        
        if split:
            out_dir = output_dir / pdf_path.stem
            out_dir.mkdir(parents=True, exist_ok=True)
            
            for i, page in enumerate(tqdm(doc, desc=f"     Extracting", unit="pg", ncols=60)):
                text = page.get_text()
                
                # Extract images from page
                for img_idx, img in enumerate(page.get_images()):
                    xref = img[0]
                    base_image = doc.extract_image(xref)
                    img_bytes = base_image["image"]
                    img_ext = base_image["ext"]
                    img_name = f"page{i+1:04d}_img{img_idx+1}.{img_ext}"
                    img_path = images_dir / img_name
                    img_path.write_bytes(img_bytes)
                    # URL encode path for markdown
                    text += f"\n\n![{img_name}]({images_folder_name}/{img_name})\n"
                    img_count += 1
                
                out_file = out_dir / f"page_{i+1:04d}.md"
                out_file.write_text(text, encoding='utf-8')
            
            log.info(f"     Output: {out_dir}/ ({total_pages} files, {img_count} images)")
        else:
            text_parts = []
            for i, page in enumerate(tqdm(doc, desc=f"     Extracting", unit="pg", ncols=60)):
                page_text = page.get_text()
                
                # Extract images from page
                for img_idx, img in enumerate(page.get_images()):
                    xref = img[0]
                    base_image = doc.extract_image(xref)
                    img_bytes = base_image["image"]
                    img_ext = base_image["ext"]
                    img_name = f"page{i+1:04d}_img{img_idx+1}.{img_ext}"
                    img_path = images_dir / img_name
                    img_path.write_bytes(img_bytes)
                    # URL encode path for markdown
                    page_text += f"\n\n![{img_name}]({images_folder_name}/{img_name})\n"
                    img_count += 1
                
                text_parts.append(page_text)
            
            text = "\n\n---\n\n".join(text_parts)
            out_file = output_dir / f"{safe_name}.md"
            out_file.parent.mkdir(parents=True, exist_ok=True)
            out_file.write_text(text, encoding='utf-8')
            
            size_kb = out_file.stat().st_size / 1024
            log.info(f"     Output: {out_file} ({size_kb:.1f} KB, {img_count} images)")
        
        # Remove images dir if empty
        if img_count == 0:
            images_dir.rmdir()
        
        doc.close()
        stats.success += 1
        return True
        
    except Exception as e:
        log.error(f"     FAILED: {e}")
        stats.errors.append((pdf_path, str(e)))
        stats.failed += 1
        return False


def docx_to_md(docx_path: Path, output_dir: Path, split: bool, stats: ConversionStats) -> bool:
    # Check pandoc
    try:
        subprocess.run(['pandoc', '--version'], capture_output=True, check=True)
    except (subprocess.CalledProcessError, FileNotFoundError):
        log.error("pandoc not installed. Install from: https://pandoc.org/installing.html")
        return False
    
    try:
        log.info(f"DOCX: {docx_path.name}")
        out_file = output_dir / f"{docx_path.stem}.md"
        out_file.parent.mkdir(parents=True, exist_ok=True)
        
        result = subprocess.run(
            ['pandoc', str(docx_path), '-t', 'markdown', '-o', str(out_file)],
            capture_output=True, text=True
        )
        
        if result.returncode != 0:
            raise Exception(result.stderr)
        
        if split:
            content = out_file.read_text(encoding='utf-8')
            sections = content.split('\n# ')
            
            if len(sections) > 1:
                out_dir = output_dir / docx_path.stem
                out_dir.mkdir(parents=True, exist_ok=True)
                
                if sections[0].strip():
                    (out_dir / "00_intro.md").write_text(sections[0], encoding='utf-8')
                
                for i, section in enumerate(sections[1:], 1):
                    section_file = out_dir / f"{i:02d}_section.md"
                    section_file.write_text('# ' + section, encoding='utf-8')
                
                out_file.unlink()
                log.info(f"      Output: {out_dir}/ ({len(sections)} files)")
                stats.success += 1
                return True
        
        size_kb = out_file.stat().st_size / 1024
        log.info(f"      Output: {out_file} ({size_kb:.1f} KB)")
        stats.success += 1
        return True
        
    except Exception as e:
        log.error(f"      FAILED: {e}")
        stats.errors.append((docx_path, str(e)))
        stats.failed += 1
        return False


def find_files(paths: list[Path], recursive: bool = True) -> list[Path]:
    """Find all PDF/DOCX files from given paths."""
    files = []
    extensions = {'.pdf', '.docx', '.doc'}
    
    for path in paths:
        if path.is_file():
            if path.suffix.lower() in extensions:
                files.append(path)
        elif path.is_dir():
            pattern = '**/*' if recursive else '*'
            for ext in extensions:
                files.extend(path.glob(f"{pattern}{ext}"))
    
    return sorted(set(files))


def main():
    parser = argparse.ArgumentParser(
        description='Convert PDF/DOCX files to Markdown',
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog=__doc__
    )
    parser.add_argument('paths', nargs='+', type=Path, help='Files or folders to convert')
    parser.add_argument('--output', '-o', type=Path, default=None, help='Output directory (default: PDF_to_MD in same folder)')
    parser.add_argument('--split', '-s', action='store_true', help='Split into multiple files')
    parser.add_argument('--skip-existing', action='store_true', help='Skip if .md already exists')
    parser.add_argument('--verbose', '-v', action='store_true', help='Verbose output')
    parser.add_argument('--no-recursive', action='store_true', help='Do not scan subfolders')
    
    args = parser.parse_args()
    
    if args.verbose:
        logging.getLogger().setLevel(logging.DEBUG)
    
    # Find all files
    files = find_files(args.paths, recursive=not args.no_recursive)
    
    if not files:
        log.error("No PDF/DOCX files found")
        sys.exit(1)
    
    log.info(f"Found {len(files)} file(s) to convert")
    log.info(f"Log file: {LOG_FILE}")
    print()
    
    stats = ConversionStats()
    
    for file_path in files:
        # Determine output directory - always use PDF_to_MD subfolder
        if args.output:
            output_dir = args.output
        else:
            output_dir = file_path.parent / "PDF_to_MD"
        
        output_dir.mkdir(parents=True, exist_ok=True)
        
        # Check if already exists
        expected_output = output_dir / f"{file_path.stem}.md"
        if args.skip_existing and expected_output.exists():
            log.info(f"SKIP: {file_path.name} (already exists)")
            stats.skipped += 1
            continue
        
        # Convert based on type
        ext = file_path.suffix.lower()
        if ext == '.pdf':
            pdf_to_md(file_path, output_dir, args.split, stats)
        elif ext in ['.docx', '.doc']:
            docx_to_md(file_path, output_dir, args.split, stats)
    
    # Summary
    print(stats.summary())
    
    if stats.errors:
        print("\nFailed files:")
        for path, error in stats.errors:
            print(f"  - {path}: {error}")
    
    log.info(f"Completed: {stats.success} success, {stats.failed} failed, {stats.skipped} skipped")


if __name__ == '__main__':
    main()
