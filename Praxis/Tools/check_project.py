#!/usr/bin/env python3
"""Static checks; this is not an Xcode compile or runtime test."""
import json, plistlib, re, pathlib, xml.etree.ElementTree as ET
root=pathlib.Path(__file__).resolve().parents[1]; app=root/'Praxis'; proj=root/'Praxis.xcodeproj'; pbx=(proj/'project.pbxproj').read_text()
info=plistlib.loads((app/'Info.plist').read_bytes()); assert info['CFBundleDisplayName']=='Praxis Lab'; assert info['NSMicrophoneUsageDescription'] and info['NSSpeechRecognitionUsageDescription']; assert 'CURRENT_PROJECT_VERSION = 8' in pbx
assert 'IPHONEOS_DEPLOYMENT_TARGET = 12.0' in pbx and '"ARCHS[sdk=iphoneos*]" = arm64' in pbx
files=list(app.glob('*.swift')); source='\n'.join(p.read_text() for p in files)
assert 'import SwiftUI' not in source
for p in files:
    match=re.search(r'([0-9A-F]{24}) = \{ isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = '+re.escape(p.name)+r';',pbx); assert match,p.name
    b=re.search(r'([0-9A-F]{24}) = \{ isa = PBXBuildFile; fileRef = '+match[1]+r';',pbx); assert b,p.name
    phase=re.search(r'isa = PBXSourcesBuildPhase;.*?files = \((.*?)\);',pbx,re.S); assert b[1] in phase[1],p.name
classes=set(re.findall(r'\bclass (\w+Controller)\b',source)); called=set(re.findall(r'\b([A-Z]\w*Controller)\(',source)); assert called-classes <= {'UIViewController','UINavigationController','UIAlertController'},called-classes
lessons=json.loads((app/'LearningLibrary/lessons.json').read_text()); assert len(lessons)==12 and {x['id'] for x in lessons}==set(range(1,13)); assert all(all(x[k] for k in ('titleEN','titleRU','textEN','textRU')) for x in lessons)
scenarios=json.loads((app/'LearningLibrary/scenarios.json').read_text()); assert len(scenarios)==9; assert all(len(x['repliesEN'])==len(x['repliesRU'])==5 for x in scenarios)
for p in (app/'Assets.xcassets').rglob('Contents.json'):
    for im in json.loads(p.read_text()).get('images',[]):
        if 'filename' in im: assert (p.parent/im['filename']).is_file(),im
ET.parse(proj/'xcshareddata/xcschemes/Praxis.xcscheme'); ET.parse(app/'LaunchScreen.storyboard')
assert not list(app.rglob('*.m4a'))
print(f'PASS: {len(files)} Swift files; {len(lessons)} lessons; {len(scenarios)} scenarios; project and asset references. No runtime test.')

# Regression guard for the Build 7 narrow-column bug. These checks confirm
# the required width relationship in source, not Auto Layout runtime behavior.
layout=(app/'Views.swift').read_text().split('final class WelcomeController')[0]
for constraint in (
    'content.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor)',
    'content.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor)',
    'content.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor)',
    'stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: pageInset)',
    'stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -pageInset)',
):
    assert constraint in layout, constraint
assert 'width.priority = .defaultHigh' not in layout
print('PASS: full-width scroll content constraints present (static only).')
