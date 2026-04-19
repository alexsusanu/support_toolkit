#!/usr/bin/env python3
"""Convert MadCap HTML help files to clean Markdown for txtai KB."""

from pathlib import Path
from bs4 import BeautifulSoup
from markdownify import markdownify as md
import re
import shutil
import os

SRC = Path("Content")
DEST = Path("md_kb")
IMG_EXTENSIONS = {'.png', '.jpg', '.jpeg', '.gif', '.svg', '.webp'}

def extract_content(html_path, md_path):
    """Extract main content from MadCap HTML, ignoring navigation/chrome."""
    with open(html_path, 'r', encoding='utf-8', errors='ignore') as f:
        soup = BeautifulSoup(f.read(), 'html.parser')
    
    # Get title
    title = soup.title.string if soup.title else html_path.stem
    
    # MadCap puts content in body-container or main-section
    content = (
        soup.find('div', class_='body-container') or
        soup.find('div', class_='topic-layout') or
        soup.find('div', class_='main-section') or
        soup.find('main') or
        soup.body
    )
    
    if not content:
        return None, []
    
    # Remove navigation, menus, scripts, etc.
    for tag in content.find_all(['script', 'style', 'nav', 'header', 'footer']):
        tag.decompose()
    for cssclass in ['menu', 'breadcrumb', 'navigation', 'sidebar', 'toc', 'off-canvas']:
        for tag in content.find_all(class_=lambda x: x and cssclass in str(x).lower()):
            tag.decompose()
    
    # Remove MadCap dropdown icons (transparent.gif)
    for img in content.find_all('img'):
        src = img.get('src', '')
        if 'transparent.gif' in src or 'Stylesheets/Images' in src:
            img.decompose()
    
    # Collect images to copy and fix paths
    images_to_copy = []
    for img in content.find_all('img'):
        src = img.get('src', '')
        if not src or src.startswith(('http://', 'https://', 'data:')):
            continue
        
        # Resolve image path relative to the HTML file
        img_src_path = (html_path.parent / src).resolve()
        if img_src_path.exists() and img_src_path.suffix.lower() in IMG_EXTENSIONS:
            # Calculate new path relative to md file location
            try:
                img_rel_to_src = img_src_path.relative_to(SRC.resolve())
                img_dest = DEST / img_rel_to_src
                images_to_copy.append((img_src_path, img_dest))
                
                # Calculate relative path from MD file to image
                md_dir = md_path.parent.resolve()
                img_dest_abs = img_dest.resolve()
                new_src = os.path.relpath(img_dest_abs, md_dir)
                img['src'] = new_src
            except ValueError:
                pass  # Image outside SRC, skip
    
    # Convert to markdown
    markdown = md(str(content), heading_style="ATX")
    
    # Clean up - but preserve image references
    markdown = re.sub(r'\n{3,}', '\n\n', markdown)  # Multiple newlines
    markdown = re.sub(r'^\s+', '', markdown)  # Leading whitespace
    markdown = re.sub(r'\[?\]?\(#\)', '', markdown)  # Empty links
    markdown = re.sub(r'::: \{[^}]*\}\n?', '', markdown)  # Pandoc div markers
    markdown = re.sub(r':::\n?', '', markdown)  # Closing div markers
    
    # Add title as H1 if not present
    if not markdown.startswith('#'):
        markdown = f"# {title}\n\n{markdown}"
    
    return markdown.strip(), images_to_copy

def main():
    # Clean and recreate dest
    if DEST.exists():
        shutil.rmtree(DEST)
    DEST.mkdir(exist_ok=True)
    
    file_count = 0
    img_count = 0
    all_images = set()
    
    for htm_file in SRC.rglob("*.htm"):
        rel_path = htm_file.relative_to(SRC)
        md_path = DEST / rel_path.with_suffix('.md')
        
        md_path.parent.mkdir(parents=True, exist_ok=True)
        
        content, images = extract_content(htm_file, md_path)
        if content and len(content) > 50:  # Skip near-empty files
            md_path.write_text(content, encoding='utf-8')
            print(f"✓ {md_path}")
            file_count += 1
            
            # Copy images
            for src_img, dest_img in images:
                if src_img not in all_images:
                    all_images.add(src_img)
                    dest_img.parent.mkdir(parents=True, exist_ok=True)
                    shutil.copy2(src_img, dest_img)
                    img_count += 1
    
    print(f"\n=== Converted {file_count} files, copied {img_count} images to {DEST}/ ===")

if __name__ == "__main__":
    main()
