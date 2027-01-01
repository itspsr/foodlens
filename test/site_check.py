"""Check the static Pages site with Python's standard library."""
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import urlsplit

root = Path(__file__).resolve().parents[1] / 'docs'

class Page(HTMLParser):
    def __init__(self, path):
        super().__init__()
        self.path = path
        self.links = []
        self.ids = set()
        self.headings = 0
        self.meta = set()
        self.feed(path.read_text(encoding='utf-8'))

    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        if 'id' in a:
            assert a['id'] not in self.ids
            self.ids.add(a['id'])
        if tag == 'h1':
            self.headings += 1
        if tag == 'img':
            assert 'alt' in a and a['width'] and a['height']
        if tag == 'meta' and a.get('content'):
            self.meta.add(a.get('name'))
        for attr in ['href', 'src']:
            if attr in a:
                self.links.append(a[attr])

pages = {f: Page(f) for f in root.glob('*.html')}
assert len(pages) >= 3
for path, page in pages.items():
    assert page.headings == 1
    assert {'description', 'viewport', 'keywords'} <= page.meta
    for link in page.links:
        parsed = urlsplit(link)
        if parsed.scheme:
            assert parsed.scheme == 'https'
            continue
        target = path.parent / parsed.path if parsed.path else path
        if target.is_dir():
            target = target / 'index.html'
        assert target.is_file(), (path, link)
        if parsed.fragment:
            assert parsed.fragment in pages[target].ids, (path, link)
    print(path.name, len(page.links), 'links checked')
