"""Check for an enabled, exported launcher in the actual packaged manifest."""
import sys
import xml.etree.ElementTree as ET

app = ET.parse(sys.argv[1]).getroot().find('application')
ns = '{http://schemas.android.com/apk/res/android}'
def enabled(node):
    return node.get(ns + 'enabled', 'true') != 'false'

if app is None or not enabled(app):
    sys.exit('Missing or disabled application')
names = {a.get(ns + 'name') for a in app.findall('activity') if enabled(a)}
for node in app:
    if node.tag not in ('activity', 'activity-alias') or not enabled(node):
        continue
    if node.get(ns + 'exported') != 'true':
        continue
    if node.tag == 'activity-alias' and node.get(ns + 'targetActivity') not in names:
        continue
    for intent in node.findall('intent-filter'):
        actions = {a.get(ns + 'name') for a in intent.findall('action')}
        categories = {c.get(ns + 'name') for c in intent.findall('category')}
        if 'android.intent.action.MAIN' in actions and 'android.intent.category.LAUNCHER' in categories:
            print('Launcher', node.tag, node.get(ns + 'name'))
            sys.exit(0)
sys.exit('No usable launcher in manifest')
