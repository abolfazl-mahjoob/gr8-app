"""Prepare temporary Windows review checkout only; never merge this branch."""
from pathlib import Path
import shutil

p = Path('pubspec.yaml')
s = p.read_text(encoding='utf-8')
assert s.count('  gr8_api_client:\n') == 1
s = s.replace('  gr8_api_client:\n', '  pdfrx: 2.4.8\n  pdfrx_engine: 0.4.7\n  cryptography: 2.9.0\n  gr8_api_client:\n')
sample = Path('assets/review')
assert (sample / 'sample.pdf').is_file()
folders = sorted({f.parent.as_posix() for f in sample.rglob('*') if f.is_file()})
s += ''.join(f'    - {folder}/\n' for folder in folders)
p.write_text(s, encoding='utf-8')
shutil.copyfile('tools/pdfium_probe/pdfium_document.dart.in', 'lib/features/documents/data/pdfium_document.dart')
shutil.copyfile('tools/windows_review/preview.dart.in', 'review_main.dart')
# Extend synthetic fixture lifetime for manual review; no production auth change.
p = Path('test/features/auth/support/test_identity.dart')
s = p.read_text(encoding='utf-8')
s = s.replace('accessExpiresAt: now.add(const Duration(minutes: 5))', 'accessExpiresAt: now.add(const Duration(hours: 8))')
s = s.replace("return credentials('b');", "return credentials(refreshToken == List.filled(43, 'b').join() ? 'a' : 'b');")
p.write_text(s, encoding='utf-8')
# Make the temporary app unmistakably a review build.
p = Path('lib/app/app.dart')
s = p.read_text(encoding='utf-8').replace("title: 'GR8',", "title: 'GR8 REVIEW - OFFLINE',")
p.write_text(s, encoding='utf-8')
p = Path('windows/runner/main.cpp')
s = p.read_text(encoding='utf-8').replace('L"gr8_app"', 'L"GR8 REVIEW - OFFLINE"')
p.write_text(s, encoding='utf-8')
