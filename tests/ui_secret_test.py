"""fill_secret must refuse unmasked fields and never put the value in its error."""
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent / "recordings"))
from ui import fill_secret, renders_masked
from playwright.sync_api import sync_playwright

HTML = """<style>.mask{-webkit-text-security:disc}</style>
<input id=plain type=text><input id=pw type=password>
<input id=css type=text class=mask><input id=missed type=text class=other>"""
SECRET = "s3cret-value-xyz"
with sync_playwright() as p:
    b = p.chromium.launch(); page = b.new_page(); page.set_content(HTML)
    try:
        fill_secret(page, "#plain", SECRET); sys.exit("FAIL: typed into an unmasked field")
    except RuntimeError as e:
        assert SECRET not in str(e), "FAIL: secret in error message"
        assert page.input_value("#plain") == "", "FAIL: value reached the unmasked field"
    try:  # the masking rule targets another class: must be refused, not typed in clear
        fill_secret(page, "#missed", SECRET); sys.exit("FAIL: typed into a field the mask missed")
    except RuntimeError:
        assert page.input_value("#missed") == "", "FAIL: value reached the unmasked field"
    # The pixel check on its own: clear text draws differently, masked fields do not.
    assert not renders_masked(page.locator("#plain")), "FAIL: pixel check missed clear text"
    assert renders_masked(page.locator("#pw")) and renders_masked(page.locator("#css")), "FAIL: pixel check refused a masked field"
    fill_secret(page, "#pw", SECRET); assert page.input_value("#pw") == SECRET
    fill_secret(page, "#css", SECRET); assert page.input_value("#css") == SECRET
    b.close()
print("PASS")
