from pathlib import Path
import json

path = Path('releases_windows.json')
text = path.read_text(encoding='utf-8')
data = json.loads(text)
stable = [item for item in data if item.get('channel') == 'stable']
stable.sort(key=lambda item: tuple(int(x) for x in item['version'].lstrip('v').split('.')), reverse=True)
if stable:
    print(stable[0]['version'])
    print(stable[0]['archive'])
else:
    print('none')
