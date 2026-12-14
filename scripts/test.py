#!/usr/bin/env python3
"""Static source checks plus optional packaged-IPA inspection."""
from pathlib import Path
import argparse
import plistlib
import sys
import zipfile

ROOT = Path(__file__).resolve().parents[1]
checks = []

def check(name, condition):
    checks.append((name, bool(condition)))

parser = argparse.ArgumentParser()
parser.add_argument('--require-ipa', action='store_true')
parser.add_argument('--build-log', default='')
args = parser.parse_args()
try:
    make = (ROOT / 'Makefile').read_text()
    scan = (ROOT / 'src/USBScanner.m').read_text()
    imp = (ROOT / 'src/PhotoImporter.m').read_text()
    app = (ROOT / 'src/main.m').read_text()
    info = plistlib.loads((ROOT / 'Resources/Info.plist').read_bytes())
    check('iOS 7 minimum', info['MinimumOSVersion'] == '7.0' and ':7.0' in make)
    check('arm64 target', 'ARCHS := arm64' in make)
    check('Theos IPA packaging', 'THEOS_PACKAGE_FORMAT := ipa' in make)
    check('Required frameworks', all(x in make for x in ('Foundation', 'AssetsLibrary', 'ImageIO', 'UIKit')))
    check('Image extension filter', all(x in scan for x in ('@"png"', '@"jpg"', '@"jpeg"')))
    check('Natural ordering', scan.count('localizedStandardCompare:') == 2)
    check('ImageIO validation', 'CGImageSourceCreateWithURL' in scan and 'CGImageSourceCreateThumbnailAtIndex' in scan)
    check('Only first-level directories', 'contentsOfDirectoryAtPath:root' in scan)
    check('Reuse matching albums', 'enumerateGroupsWithTypes:ALAssetsGroupAlbum' in imp)
    check('Create matching albums', 'addAssetsGroupAlbumWithName:' in imp)
    check('Store raw image data', 'writeImageDataToSavedPhotosAlbum:' in imp)
    check('Serial image operations', 'assetForURL:url' in imp and '[self importNextImage]' in imp)
    check('Completion callback for each folder', 'self.folderCompletion(name, self.imported, self.failed)' in imp)
    check('Foreground alert', 'UIAlertView' in app and '[alert show]' in app)
    check('Background local notification', 'presentLocalNotificationNow:' in app)
    check('Legacy frameworks only', '#import <Photos/' not in imp)
    check('Theos control file', (ROOT / 'control').exists())
    check('Single icon', (ROOT / 'Resources/Icon.png').is_file())
    if args.require_ipa:
        ipas = list((ROOT / 'packages').glob('*.ipa'))
        check('IPA exists', bool(ipas))
        if ipas:
            with zipfile.ZipFile(ipas[0]) as archive:
                names = archive.namelist()
                check('IPA executable', any(p.endswith('.app/USBPhotoImporter') for p in names))
                check('IPA Info.plist', any(p.endswith('.app/Info.plist') for p in names))
                check('IPA icon', any(p.endswith('.app/Icon.png') for p in names))
    if args.build_log:
        log = ROOT / args.build_log
        check('Theos build log', log.is_file() and log.stat().st_size > 0)
except Exception as exc:
    check('Test execution', False)
    print('ERROR:', exc, file=sys.stderr)
finally:
    report = ['# Test report', '', '| Check | Result |', '|---|---|']
    report += ['| {} | {} |'.format(name, 'PASS' if ok else 'FAIL') for name, ok in checks]
    report += ['', 'Passed: {}/{}'.format(sum(v for _, v in checks), len(checks)), '',
               'Note: static/build checks cannot validate USB mounting, sandbox permission, or iOS 7 Photos sorting.', '']
    (ROOT / 'test_report.md').write_text('\n'.join(report), encoding='utf-8')
    print('\n'.join(report))
sys.exit(0 if checks and all(x[1] for x in checks) else 1)
