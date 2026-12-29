"""UI recordings: python ui.py STEP. Records Chromium at 1280x720 with on-screen captions, writes
content/modules/ROOT/assets/attachments/STEP.mp4. The owh UI is reached through an SSH tunnel on
localhost:18080; the admin password is read over ssh into this process and never printed."""
import os, subprocess, sys, time, pathlib
from playwright.sync_api import sync_playwright

ROOT = pathlib.Path(__file__).resolve().parent
OUT = ROOT.parent / "content/modules/ROOT/assets/attachments"
SSH = ["ssh", "-F", os.path.expanduser("~/.ssh/owh-guide.conf")]
URL = "http://localhost:18080"

MARKS = []  # (start, end) seconds into the video to fast-forward, set by mark()
T0 = [0.0]

def mark(start=None):
    """mark() before a wait, mark(<returned start>) after it: that window plays 20x faster."""
    now = time.time() - T0[0]
    if start is None:
        return now
    MARKS.append((start, now))

def secret(host, path):
    return subprocess.run(SSH + [host, f"cat {path}"], capture_output=True, text=True, check=True).stdout.strip()

def renders_masked(el, n=8):
    """Pixel check, no OCR: a masked field draws two different same-length dummies identically."""
    el.fill("a" * n); shot_a = el.screenshot(caret="hide", animations="disabled")
    el.fill("b" * n); shot_b = el.screenshot(caret="hide", animations="disabled")
    el.fill("")
    return shot_a == shot_b

def fill_secret(page, selector, value):
    """Type a secret only into a field that renders masked; video frames are not scanned, so this is the guard."""
    el = page.locator(selector)
    masked = el.evaluate(
        "e => e.type === 'password' || ['disc','circle','square'].includes(getComputedStyle(e).webkitTextSecurity)")
    if not masked or not renders_masked(el, max(len(value), 8)):
        raise RuntimeError(f"refusing to type a secret into unmasked field {selector}")
    try:
        page.fill(selector, value)
    except Exception:
        raise RuntimeError(f"filling {selector} failed") from None  # keep the value out of tracebacks

def caption(page, text, wait=2.0):
    page.evaluate("""t => {
      let d = document.getElementById('owh-cap');
      if (!d) { d = document.createElement('div'); d.id = 'owh-cap';
        d.style.cssText = 'position:fixed;left:0;right:0;bottom:0;z-index:99999;padding:14px 24px;' +
          'background:rgba(20,20,20,.88);color:#ffd866;font:600 20px/1.35 system-ui,sans-serif;pointer-events:none';
        document.body.appendChild(d); }
      d.textContent = t; }""", text)
    time.sleep(wait)

def login(page, user="admin", pw_path="~/.config/owh/admin-password"):
    page.goto(URL + "/login"); page.wait_for_selector("#username")
    caption(page, "Sign in to the owh UI (password from ~/.config/owh/admin-password)")
    page.fill("#username", user); fill_secret(page, "#password", secret("guide", pw_path))
    page.keyboard.press("Enter"); page.wait_for_url(lambda u: "/login" not in u); time.sleep(1.5)

def add_operator(page, search, title, channel):
    page.goto(URL + "/catalog"); page.wait_for_load_state("networkidle")
    page.fill("input[placeholder='Search operators…']", search); time.sleep(2)
    page.locator("article, .pf-v5-c-card").filter(has_text=title).first.get_by_role("button", name="Add to cluster").click()
    page.wait_for_selector("#channel-select"); page.select_option("#channel-select", channel); time.sleep(1)
    caption(page, f"Add {title} to sno422 on channel {channel}")
    page.get_by_role("button", name="Add operator").click(); time.sleep(2)

def record(step, body, squeeze=False, args=()):
    with sync_playwright() as p:
        b = p.chromium.launch(args=list(args))
        ctx = b.new_context(viewport={"width": 1280, "height": 720}, ignore_https_errors=True,
                            record_video_dir=str(ROOT / "casts"), record_video_size={"width": 1280, "height": 720})
        T0[0] = time.time(); MARKS.clear()
        page = ctx.new_page()
        try:
            body(page)
        finally:
            video = page.video.path(); ctx.close(); b.close()
    out = OUT / f"{step}.mp4"
    # Marked waits play 20x faster; everything else at normal speed.
    vf, cut = [], 0.0
    if MARKS:
        parts, labels = [], []
        for i, (a, b) in enumerate(MARKS):
            parts.append(f"[0:v]trim={cut}:{a},setpts=PTS-STARTPTS[n{i}];[0:v]trim={a}:{b},setpts=(PTS-STARTPTS)/20[f{i}]")
            labels += [f"[n{i}]", f"[f{i}]"]; cut = b
        parts.append(f"[0:v]trim=start={cut},setpts=PTS-STARTPTS[tail]"); labels.append("[tail]")
        vf = ["-filter_complex", ";".join(parts) + ";" + "".join(labels) + f"concat=n={len(labels)}:v=1[v]", "-map", "[v]"]
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", video, *vf, "-movflags", "+faststart", "-pix_fmt", "yuv420p",
                    "-c:v", "libx264", "-crf", "28", "-r", "15", str(out)], check=True)
    os.remove(video); print(out, out.stat().st_size)

def s02_05(page):
    login(page)
    caption(page, "Module 2 / step 5: the owh UI — dashboard")
    page.goto(URL + "/settings"); page.wait_for_load_state("networkidle")
    caption(page, "Settings: the pull secret is configured; only its registry names are shown", 3)
    page.goto(URL + "/catalog"); page.wait_for_load_state("networkidle")
    caption(page, "Operator Catalog: synced from the Red Hat and certified indexes")
    page.fill("input[placeholder='Search operators…']", "cert-manager"); time.sleep(2.5)
    caption(page, "Search finds cert-manager with its channels and supported OCP versions", 3)

def s03_01(page):
    login(page)
    page.goto(URL + "/clusters"); page.wait_for_load_state("networkidle")
    caption(page, "Module 3 / step 1: register the cluster the package is for (no kubeconfig needed to build)")
    page.get_by_role("button", name="Register cluster").first.click()
    page.fill("#cluster-name", "sno422")
    page.get_by_role("button", name="Select OCP version").click(); page.get_by_role("option", name="OCP 4.22").click()
    page.fill("#cluster-desc", "disconnected SNO, OpenShift 4.22")
    caption(page, "Name, OpenShift version (picks the 4.22 catalogs), optional description")
    page.get_by_role("button", name="Register", exact=True).click(); time.sleep(2)
    add_operator(page, "cert-manager", "cert-manager Operator for Red Hat OpenShift", "stable-v1")
    add_operator(page, "nmstate", "Kubernetes NMState Operator", "stable")
    page.goto(URL + "/clusters"); page.wait_for_load_state("networkidle")
    page.locator("tr", has_text="sno422").get_by_role("button", name="View").click(); page.wait_for_load_state("networkidle")
    caption(page, "sno422 now lists its desired operators and channels", 3.5)

def s03_02(page):
    login(page)
    page.goto(URL + "/clusters"); page.wait_for_load_state("networkidle")
    page.locator("tr", has_text="sno422").get_by_role("button", name="View").click(); page.wait_for_load_state("networkidle")
    caption(page, "Module 3 / step 2: Run Mirror fetches every image, then builds the package")
    page.get_by_role("button", name="Run Mirror").click(); page.wait_for_selector("#pkg-name")
    page.fill("#pkg-name", "sno422-base")
    page.fill("#target-reg", "registry.owh.internal:8443/owh")
    caption(page, "Nothing to push now (the cluster is air-gapped); package it for the disconnected Quay", 3)
    page.get_by_role("button", name="Start mirroring").click()
    caption(page, "Mirroring: operator bundles, operand images and a filtered catalog (20x speed)", 1)
    w = mark(); page.wait_for_selector("text=Package ready", timeout=45 * 60 * 1000); mark(w)
    caption(page, "Package ready: a content-addressed tar.gz with images, catalog and cluster resources", 4)

def s04_02(page):
    quay = subprocess.run(SSH + ["guide", "hostname -f"], capture_output=True, text=True, check=True).stdout.strip() + ":8443"
    login(page)
    page.goto(URL + "/clusters"); page.wait_for_load_state("networkidle")
    page.locator("tr", has_text="sno422").get_by_role("button", name="View").click(); page.wait_for_load_state("networkidle")
    caption(page, "Module 4 / step 2: connected mode — the builder pushes straight into Quay, no tar to carry")
    page.get_by_role("button", name="Run Mirror").click(); page.wait_for_selector("#pkg-name")
    page.fill("#pkg-name", "sno422-connected")
    page.fill("#push-reg", f"{quay}/owh")
    page.select_option("#pkg-parent", "")
    caption(page, f"Push now to {quay}/owh (the package records what was pushed)", 3)
    page.get_by_role("button", name="Start mirroring").click()
    caption(page, "Fetch, then push every image and the filtered catalog (20x speed)", 1)
    w = mark(); page.wait_for_selector("text=Package ready", timeout=45 * 60 * 1000); mark(w)
    caption(page, "Done: images are in the connected Quay; clusters that reach it can pull now", 4)

def quay_host():
    return subprocess.run(SSH + ["guide", "hostname -f"], capture_output=True, text=True, check=True).stdout.strip()

def quay_login(page, text):
    q = f"https://{quay_host()}:8443"
    page.goto(q + "/signin/"); page.wait_for_selector("#signin-username")
    caption(page, text)
    page.fill("#signin-username", "owh"); fill_secret(page, "#signin-password", secret("guide", "~/.config/owh/quay-password"))
    page.keyboard.press("Enter"); page.wait_for_url(lambda u: "signin" not in u); time.sleep(1)
    return q

def s04_04(page):
    # Quay is reached through an ssh tunnel on local :8443 under its real hostname (Quay redirects to SERVER_HOSTNAME).
    q = quay_login(page, "Module 4 / step 4: sign in to the connected Quay as owh (password from ~/.config/owh/quay-password)")
    page.goto(q + "/organizations/new/"); page.wait_for_selector("input[placeholder='Organization name']")
    caption(page, "Create an organization that will act as a pull-through cache for registry.redhat.io", 1)
    page.get_by_placeholder("Organization name").press_sequentially("rh-proxy", delay=60); time.sleep(1)
    page.get_by_role("button", name="Create Organization").click(); time.sleep(2)
    page.goto(q + "/organization/rh-proxy/?tab=settings"); page.wait_for_selector("input[ng-model=\"currentConfig['upstream_registry']\"]")
    page.locator("text=Proxy Cache").first.scroll_into_view_if_needed()
    caption(page, "Organization settings > Proxy Cache: upstream registry.redhat.io, credentials from your pull secret", 2.5)
    auth = subprocess.run(SSH + ["guide", "jq -r '.auths[\"registry.redhat.io\"].auth' ~/.config/owh/pull-secret.json | base64 -d"],
                          capture_output=True, text=True, check=True).stdout.strip()
    user, pw = auth.split(":", 1)
    page.add_style_tag(content="input[ng-model*='upstream_registry_username']{-webkit-text-security:disc}")
    page.locator("input[ng-model=\"currentConfig['upstream_registry']\"]").press_sequentially("registry.redhat.io", delay=40)
    fill_secret(page, "input[ng-model=\"currentConfig['upstream_registry_username']\"]", user)
    fill_secret(page, "input[ng-model=\"currentConfig['upstream_registry_password']\"]", pw)
    caption(page, "The username and password are masked; Quay checks them against registry.redhat.io on Save", 2.5)
    page.get_by_role("button", name="Save").last.click(); time.sleep(3)
    page.mouse.wheel(0, 400); time.sleep(1)
    caption(page, f"Saved. {q[8:]}/rh-proxy/<repository> now pulls through from registry.redhat.io on first use", 4)

def s06_01(page):
    login(page)
    caption(page, "Module 6 / step 1: the cluster needs one more operator after the base package shipped")
    add_operator(page, "loki", "Loki Operator", "stable-6.7")
    page.goto(URL + "/clusters"); page.wait_for_load_state("networkidle")
    page.locator("tr", has_text="sno422").get_by_role("button", name="View").click(); page.wait_for_load_state("networkidle")
    caption(page, "sno422 now wants cert-manager, nmstate and Loki", 2.5)
    page.get_by_role("button", name="Run Mirror").click(); page.wait_for_selector("#pkg-name")
    page.fill("#pkg-name", "sno422-delta-loki")
    page.fill("#target-reg", "registry.owh.internal:8443/owh")
    page.select_option("#pkg-parent", label="Delta from sno422-base (registry.owh.internal:8443/owh)")
    caption(page, "Delta from sno422-base: blobs already pushed to the disconnected Quay are left out", 3.5)
    page.get_by_role("button", name="Start mirroring").click()
    caption(page, "Fetch Loki's bundle and images, rebuild the filtered catalog (20x speed)", 1)
    w = mark(); page.wait_for_selector("text=Package ready", timeout=45 * 60 * 1000); mark(w)
    caption(page, "Delta ready: only the new blobs, plus a catalog that lists all three operators", 4)

def s90_02(page):
    q = quay_login(page, "Cleanup: sign in to the connected Quay as owh to delete the rh-proxy organization")
    page.goto(q + "/organization/rh-proxy/?tab=settings"); page.wait_for_selector("text=Begin deletion")
    page.get_by_text("Begin deletion").scroll_into_view_if_needed()
    caption(page, "Organization settings > Delete organization: Begin deletion", 2)
    page.locator("a.co-modify-link", has_text="Begin deletion").click(); page.wait_for_selector("input[placeholder='Enter namespace here']")
    page.get_by_placeholder("Enter namespace here").press_sequentially("rh-proxy", delay=60)
    caption(page, "Type the organization name to confirm. Cached images in rh-proxy go with it", 2.5)
    page.locator(".modal.in").get_by_role("button", name="Delete organization").click(); time.sleep(3)
    page.goto(q + "/organization/rh-proxy/"); time.sleep(3)
    caption(page, "rh-proxy is gone", 2.5)
    page.goto(q + "/user/owh/"); page.wait_for_selector("text=redhat-operator-index"); time.sleep(1)
    caption(page, "The owh namespace and the images owh pushed in Module 4 are untouched", 4)

STEPS = {"90-02-ui": s90_02, "06-01-ui": s06_01, "04-04-ui": s04_04, "04-02-ui": s04_02, "02-05-ui": s02_05, "03-01-ui": s03_01, "03-02-ui": s03_02}
SQUEEZE = {"03-02-ui"}
if __name__ == "__main__":
    step = sys.argv[1]
    args = [f"--host-resolver-rules=MAP {quay_host()} 127.0.0.1"] if step in ("04-04-ui", "90-02-ui") else []
    record(step, STEPS[step], step in SQUEEZE, args)
