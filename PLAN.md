# Operator Warehouse (owh) guide — plan

Working document. Not rendered by Antora.

## Intake

- Audience: platform engineers and field architects who mirror OpenShift releases and operators into
  disconnected or proxied environments. Customer question: "How do I get OCP and operators into an
  air-gapped cluster, keep them current, and know quickly when a pull fails?"
- Products and pinned versions: owh (operator-warehouse main @ 99ac497), RHEL 10.3 builder,
  OpenShift 5.0.6 (SNO, disconnected), mirror-registry 2.0.14 (Quay 3.12.26), operator catalogs v5.0.
- Tracks and time budget: one track, about 3 hours of reading and doing, plus mirror wait time.
- Where / who builds: **content-only guide** (no RHDP GitOps chart). The reader brings a RHEL 10 host
  with internet access, a Red Hat pull secret, and a disconnected OpenShift cluster plus Quay.
  `infra/lab/lab.sh` in the owh repo shows one way to build that lab; the guide links it, it does not
  re-record it.
- Tenancy: dedicated (one reader, their own hosts).
- Participant identity: the reader's own shell on the builder (`ec2-user`) and on the disconnected host;
  owh UI as `admin` (password read from a file, never shown). No Showroom terminal tab.
- Test environment for the live pass and the videos (AWS profile `demo`, ap-northeast-1):
  - **new** builder `owh-guide` (m7i.2xlarge, RHEL 10, roughly $0.5/hr, estimate) — installed from zero on camera;
  - existing c5.metal lab host as the disconnected side: mirror-registry Quay `registry.owh.internal:8443`
    and SNO `sno50` (5.0.6).
- Git repo: new GitHub repo `hultzj/owh-showroom`, **private** until you say to make it public
  (Showroom and GitHub Pages need it public).
- Translations: none (English only).
- `automation/argocd` and `catalog-stub.yaml` are removed (content-only); `check-lab.sh` gets a
  content-only switch that skips the chart checks.

## Lab map

| Module | Outcome | Time |
|---|---|---|
| 1. Architecture | Reader can name every owh component and trace one image from source to cluster (SVG diagram) | 10 min |
| 2. Install owh | owh running on a fresh RHEL 10 builder: registry, Postgres, API/UI, worker; pull secret uploaded; catalogs synced | 30 min |
| 3. Build a package | Cluster registered, operators chosen, mirror job run, failure triage seen, base package exported | 30 min + wait |
| 4. Connected Quay | (A) owh mirrors straight into a connected Quay, no tar; (B) Quay proxy-cache org for registry.redhat.io, pull-through proven | 40 min |
| 5. Fully disconnected Quay | Tar carried across, hydrated with `owh mirror --from file://`, cluster resources applied, operator Succeeded, air gap proven | 40 min |
| 6. Day 2: add operators | New operator added after the build, **delta** package (only new blobs), hydrated and installed; delta without its parent fails clearly | 30 min |
| Cleanup / Reference / Facilitator | Teardown with look-before-delete; evidence table; how to rebuild the test lab | — |

## Videos

One captioned MP4 per exercise (about 18), no voice, 1280x720, H.264, each well under 50 MB:
terminal steps recorded with asciinema (waits cut with an idle limit), rendered with agg + ffmpeg;
UI steps recorded with Playwright. Embedded with `video::<file>.mp4[width=100%,opts=controls]`
from `content/modules/ROOT/assets/attachments/`. Every recording is checked for secrets before commit
(pull secret, passwords, tokens and kubeconfigs never appear on screen).

## Exercises (draft; every Expected result is UNVERIFIED until the live pass)

### Module 2 — Install
- E1 Prepare the host (`infra/builder/setup.sh`): podman, registry:3 with TLS, Postgres, its own checks.
- E2 Deploy owh (`owh/run.sh`): migrations applied, `owh serve` + `owh worker` up. Proof: login 200; negative: wrong password 401.
- E3 UI login, upload pull secret (stored encrypted; proof: the DB value has no `auths`). Negative: a viewer cannot create a cluster (403).
- E4 Sync catalogs; search an operator in the UI.

### Module 3 — Build a package
- E1 Register a cluster (name, OCP 5.0); add operators.
- E2 Run the cluster mirror job; watch per-image attempts.
- E3 Negative: a job with a nonexistent image → classified failure + diagnosis (rules; LLM optional) + the Slack message.
- E4 Export the base package; inspect its contents (plan, ISC, digest lock, cluster-resources, blobs).

### Module 4 — Connected Quay
- E1 Install mirror-registry on the builder (connected Quay).
- E2 `owh mirror` registry-to-registry into it; proof: tags, including the catalog pin tag `vX-<digest12>`.
- E3 Proxy cache: enable `FEATURE_PROXY_CACHE`, create org `rh-proxy` with upstream registry.redhat.io + pull secret; pull an operator image through it; proof: the repo appears in the org. Negative: an image the upstream does not have → 404 through the proxy.
- Caveat to verify: whether owh's generated IDMS can target a proxy org directly. If not, the guide says so and shows the manual IDMS.

### Module 5 — Fully disconnected Quay
- E1 Carry the tar across (checksum compared on both sides).
- E2 Hydrate: `owh mirror --from file://DIR --to docker://registry.owh.internal:8443/owh`.
- E3 Apply: owh deploy preflight + apply; OperatorHub default sources off.
- E4 Prove: CatalogSource READY on a pinned digest; CSV Succeeded; negative: the node cannot reach quay.io.

### Module 6 — Day 2
- E1 Add an operator not yet on the cluster; mirror job (the cache makes it fast).
- E2 Export a delta (parent = the module 3 package); compare sizes and blob counts.
- E3 Hydrate + apply the delta; new CSV Succeeded; existing operators untouched.
- E4 Negative: push the delta to an empty registry → "needs its parent pushed first".

## Open items for the live pass
- Pick the module 6 operator that resolves cleanly in the v5.0 catalog (no unmirrored dependencies).
- The new builder's security group must reach the lab host (scp of the tar): add the rule, as for the current builder.
