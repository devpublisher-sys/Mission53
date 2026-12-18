#!/usr/bin/env python3
"""Host-independent structural checks; not a Swift compiler or XCTest."""
import json, re, struct, xml.etree.ElementTree as ET
from pathlib import Path
root=Path(__file__).resolve().parent.parent
p=root/'Mission53.xcodeproj/project.pbxproj'
tokens=re.findall(r'"(?:\\.|[^"\\])*"|[{}()=;,]|[^\s{}()=;,]+', '\n'.join(p.read_text().splitlines()[1:]))
it=iter(tokens)
token=next(it,None)
def eat(expected=None):
    global token
    actual=token
    if expected is not None: assert actual==expected,(expected,actual)
    assert actual is not None
    token=next(it,None)
    return actual
def value():
    if token=='{':
        eat('{'); result={}
        while token!='}':
            key=value(); eat('='); result[key]=value(); eat(';')
        eat('}'); return result
    if token=='(':
        eat('('); result=[]
        while token!=')':
            result.append(value())
            if token==',': eat(',')
            else: assert token==')'
        eat(')'); return result
    t=eat()
    return json.loads(t) if t.startswith('"') else t
project=value()
assert token is None
objects=project['objects']; project_obj=objects[project['rootObject']]
assert project_obj['isa']=='PBXProject'
targets={objects[t]['name']:objects[t] for t in project_obj['targets']}
assert set(targets)=={'Mission53','Mission53Tests','Mission53UITests'}
for name,target in targets.items():
    phases=[objects[x] for x in target['buildPhases']]
    sources={objects[objects[b]['fileRef']]['path'] for phase in phases if phase['isa']=='PBXSourcesBuildPhase' for b in phase['files']}
    actual={str(f.relative_to(root/name)) for f in (root/name).rglob('*.swift')}
    assert sources==actual,(name,sources,actual)
    for cfg in objects[target['buildConfigurationList']]['buildConfigurations']:
        assert objects[cfg]['buildSettings']['IPHONEOS_DEPLOYMENT_TARGET']=='17.0'
    print(f'{name}: all {len(sources)} Swift files referenced; iOS 17.0')
scheme=ET.parse(root/'Mission53.xcodeproj/xcshareddata/xcschemes/Mission53.xcscheme')
for ref in scheme.iter('BuildableReference'):
    assert objects[ref.attrib['BlueprintIdentifier']]['name']==ref.attrib['BlueprintName']
assert len(list(scheme.iter('TestableReference')))==2
print('Shared scheme: app and both test targets resolve')
for f in root.rglob('*.json'): json.loads(f.read_text())
icon=root/'Mission53/Assets.xcassets/AppIcon.appiconset/AppIcon.png'
b=icon.read_bytes()
assert b[:8]==b'\x89PNG\r\n\x1a\n' and struct.unpack('>II',b[16:24])==(1024,1024) and b[25]==2
print('Assets: JSON valid; icon 1024x1024 RGB PNG')
plan=(root/'Mission53/Data/TrainingPlan.swift').read_text()
ids=re.findall(r'\.init\(id:"([^"]+)"',plan)
assert len(ids)==16 and len(set(ids))==16
assert '(1...28).map' in plan
dayids=re.search(r'let ids = (\[.*\])',plan).group(1)
schedule=json.loads(dayids);assert len(schedule)==7
assert all(x in ids for day in schedule for x in day)
assert len(schedule*4)==28
print('Program seed: 16 unique exercises, 7-day template, 28 days, all references resolve')
print('PASS: static structure only. No Swift build or runtime execution performed.')
