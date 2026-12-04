# Deployment playbook

How the Volnay site is hosted, how to move it onto its own domain, and what we
learned getting here. The same steps apply to the subsidiary sites.

## Where things are now

| Site | Hosting | Address today | Custom domain |
| --- | --- | --- | --- |
| Volnay | GitHub Pages, repo `outout/volnay-site`, branch `main`, root folder | https://www.volnaytx.com/ (github.io redirects there) | `www.volnaytx.com`, live since 2026-12-03, HTTPS enforced |

`volnaytx.com` moved from the old Wix Studio site to GitHub Pages on 2026-12-03:
in Wix DNS the `@` A records went from Wix (`185.230.63.171`, `.186`, `.107`) to
GitHub's four addresses, and `www` from `cdn3.wixdns.net` to `outout.github.io`.
DNS is still managed in Wix (Wix nameservers) and email still runs on Microsoft
365, untouched. The old Wix site "volnay" still holds the domain assignment and
the Premium plan but no longer receives visitors. To go back to it, restore
those two records. A Wix copy of the new site also exists (see Lessons learned).

### Subsidiary sites (public on github.io for team review; no domain yet)

| Site | Repo (public, Pages on) | Address today | Local folder | Domain |
| --- | --- | --- | --- | --- |
| Armyla (trimmed: hero + contact) | `outout/armyla-bio` | https://www.armyla.bio/ | `armyla-site/`, branch `live` (remote `live`) | `www.armyla.bio` |
| Armyla (full, for review) | `outout/armyla-site` | https://outout.github.io/armyla-site/ | `armyla-site/`, branch `main` | none |
| Envira (trimmed: hero + contact) | `outout/envira-bio` | https://www.envira.bio/ | `envira-site/`, branch `live` (remote `live`) | `www.envira.bio` |
| Envira (full, for review) | `outout/envira-site` | https://outout.github.io/envira-site/ | `envira-site/`, branch `main` | none |
| Trutina (trimmed: hero + contact, no top nav) | `outout/trutina-bio` | https://www.trutinapharma.com/ | `trutina-site/`, branch `live` (remote `live`) | `www.trutinapharma.com`, live since 2026-12-03 (Squarespace DNS), HTTPS enforced |
| Trutina (full, for review) | `outout/trutina-site` | https://outout.github.io/trutina-site/ | `trutina-site/`, branch `main` | none |
| Kolo (single page: dial loader, hero, How it works, Where KOLO fits, Platform applications, Our goal/contact) | `outout/kolo-bio` | https://www.kolo-bio.com/ | `kolo-site/`, branch `main` | `www.kolo-bio.com`, live since 2026-12-04 (Wix DNS, Arun's account), HTTPS enforced |

Trutina's domains are not in Wix: `trutinapharma.com` has Squarespace DNS
(Google email, no website records) and `trutina.bio` has GoDaddy DNS (parked,
Rackspace email). Point whichever is chosen at the DNS provider it already uses,
and keep its MX/TXT records.

Made public on 2026-11-30 so the team can review before any DNS change. Each
local folder is its own git repo and is ignored by the Volnay repo. A
`.gitignore` allow-list lets in only `index.html`, `thanks.html`, `assets/` and
`.nojekyll`, so spreadsheets, guides, AI images and drafts in the same folder
never reach GitHub. Updating a site: edit in its folder, commit, push.

Contact forms: Envira, Trutina and Armyla forms open the visitor's mail app
with the message filled in, so they work on any host. (Armyla's form was a
Netlify form posting to `/thanks.html`; GitHub Pages can't receive posts, so it
was switched to the same approach.)

**Going live on a domain (per site, after approval):**

1. In the site folder, in the same sitting as the DNS change: `../tools/domain.sh on www.<domain>`
2. At the domain's DNS provider: `www` CNAME → `outout.github.io`, `@` A records
   → `185.199.108.153`, `185.199.109.153`, `185.199.110.153`, `185.199.111.153`.
   Leave MX/TXT (email) records alone.
3. Enforce HTTPS once the certificate is issued, then check the site and email.

To take a site offline again: `gh api -X DELETE repos/outout/<repo>/pages`, and
optionally `gh repo edit outout/<repo> --visibility private --accept-visibility-change-consequences`.

## Going live on the domain (done for Volnay on 2026-12-03; the steps, for reference)

Do both halves in one sitting: once GitHub has the domain, the github.io
address redirects to it, so the site is unreachable until DNS points at GitHub.

1. **Screenshot the current DNS records** in Wix (Domains → volnaytx.com →
   Manage DNS records), so you can switch back.
2. **GitHub:** from the repo root run

   ```bash
   tools/domain.sh on www.volnaytx.com
   ```

   It writes `CNAME`, points the link previews (`og:url`, `og:image`) at the
   domain, commits, pushes and sets the Pages custom domain.
3. **Wix DNS**, change only these:
   - `www`: CNAME → `outout.github.io`
   - `@`: four A records → `185.199.108.153`, `185.199.109.153`,
     `185.199.110.153`, `185.199.111.153`

   Wix may ask to disconnect the domain from the old Wix site first.
4. **Leave the email records alone** (see below), then check they are still there.
5. **HTTPS:** when GitHub has issued the certificate (minutes to an hour), tick
   "Enforce HTTPS" under the repo's Settings → Pages, or run
   `gh api -X PUT repos/outout/volnay-site/pages -F https_enforced=true`.
   Check progress with `gh api repos/<owner>/<repo>/pages --jq .https_certificate.state`.
   **If it is still `none` after ~30 minutes** while DNS is correct, the request
   is stuck: remove and re-add the domain to restart it (see "Stuck HTTPS
   certificate" below).
6. **Check:** `https://www.volnaytx.com/` and `https://volnaytx.com/` both show
   the new site, and mail still arrives.

**To switch back:** restore the DNS records from the screenshot and run
`tools/domain.sh off www.volnaytx.com`.

## Email: what must not change

The website and email use separate DNS records. Changing only `@` A and `www`
CNAME leaves email untouched. These must stay exactly as they are:

| Type | Name | Value |
| --- | --- | --- |
| MX | `@` | `volnaytx-com.mail.protection.outlook.com` (priority 0) |
| TXT | `@` | `v=spf1 include:spf.protection.outlook.com -all` |
| TXT | `@` | `MS=ms75830427` (Microsoft domain verification) |
| CNAME | `_dmarc` | `_dmarc.wixemails.com` |

The `@` TXT record also holds two `anthropic-domain-verification-…` values
(Claude Team domain verification, added 2026-11-30). They can be removed now
that `volnaytx.com` is verified, but they do no harm.

Email breaks only if these are deleted or edited, or if the nameservers move
away from Wix without copying them over first.

## Updating the site

Edit, commit, push to `main`. GitHub Pages rebuilds in about a minute.

## Lessons learned

- **Rewriting history doesn't fully erase it on GitHub.** On 2026-11-30 the
  Volnay repo's history was squashed into one commit and force-pushed (a full
  backup bundle was kept locally). The old commits vanish from the branch but
  stay reachable at `github.com/outout/VolnayWebsite/commit/<id>` for anyone who
  knows the ID, until GitHub Support purges them or the repo is deleted and
  recreated.
- **Moved to a fresh repo.** Later that day the site moved to the new repo
  `outout/volnay-site` (address `https://outout.github.io/volnay-site/`). The
  old repo `outout/VolnayWebsite` was kept but made private, with GitHub Pages
  switched off, so `https://outout.github.io/VolnayWebsite/` no longer serves
  anything and its old commits are no longer publicly visible. Deleting it would
  need the `delete_repo` permission (`gh auth refresh -h github.com -s delete_repo`).
- **`index.html` is the page.** It used to forward to `Main.dc.html`, which
  changed the address in the browser. Now the page itself is `index.html` and
  `Main.dc.html` forwards to it for old links.
- **A browser can cache GitHub's permanent redirect.** After the custom domain
  is removed, a browser that saw the redirect may keep sending you to the
  domain. A private window or clearing the site's data fixes it.
- **GitHub commits on your behalf.** Removing a custom domain in the Pages
  settings makes GitHub commit "Delete CNAME" to `main`. Pull before pushing
  (`tools/domain.sh` does this).
- **Setting the domain redirects immediately.** github.io starts redirecting the
  moment the custom domain is saved, whatever DNS says. Never set it ahead of
  the DNS change.
- **Free GitHub Pages sites are public,** and so is the repository behind them.
  Anything pushed to `main` (spreadsheets and drafts included) can be
  downloaded from the github.io address. Keep working files and anything not yet
  approved for publication out of the repository. Removing a file later does
  not remove it from git history.
- **Wix was tried and dropped** for a single static page: the Wix connector
  can't take a 1.7 MB file, the Wix CLI login was refused upload permission
  (`OAUTH_APP.APP_CREATE`), and the drag-and-drop page creates an unclaimed site
  that expires after an hour unless claimed. Wix only makes sense if non-technical
  people will edit in its visual editor.
- **Wix, second attempt (2026-12-03): the upload works.** Wix's code sandbox
  can't reach GitHub, but Wix's media importer can. Import
  `https://codeload.github.com/outout/volnay-site/zip/refs/heads/main` into the
  Wix site's Media (as `application/zip`), get a download URL for it inside
  Wix, unzip, keep only `index.html`, `Main.dc.html`, `favicon.ico`,
  `support.js`, `vendor/`, `assets/`, and drop them on the Wix headless site
  "Volnay Therapeutics" (`dd7c7098-13d6-4fe3-bd07-0bddcac62d2f`). It is live at
  https://headless-jzliituuaqb-jabukenet-1409.wix-site-host.com/. Putting
  `volnaytx.com` on it needs a Premium plan on that site; today the plan and the
  domain are on the old Wix Studio site "volnay".
- **Single-file build** (`tools/build_single.py` → `dist/index.html`) inlines
  scripts and images, for hosts that take one file. When inlining scripts, the
  text `<!--`, `<script` and `<x-dc` inside them must be escaped, or the page
  breaks (`support.js` re-reads the page source and takes the first `<x-dc`).
- **Verify the email domain, not `www`.** Services that verify by DNS (Claude
  Team, Google, Microsoft) need the bare domain `volnaytx.com`, because that is
  what email addresses use. A TXT record can't go on `www` anyway: `www` is a
  CNAME, and a CNAME can't share its name with any other record. In Wix, all
  TXT values on `@` live in one record, so adding a value means saving that
  record again with the existing SPF and `MS=` values kept exactly.
- **kolo-bio.com is also in Arun's Wix account** (unassigned domain, no email
  records). On 2026-12-04 the three Wix A records (`185.230.63.171`, `.186`,
  `.107`) were edited to GitHub's addresses plus a fourth added, and `www` changed
  from `cdn3.wixdns.net` to `outout.github.io`. Restore those to switch back.
  Kolo has one version only (no separate full/trimmed repos). Built from the
  Claude Design bundle `Kolo — Homepage.html`: Hero A, the "Our goal" block and
  the Hero B dial (used as the page loader). On 2026-12-04 the bundle's body
  sections were added between the hero and "Our goal": How it works (`#how`),
  Where KOLO fits (`#science`, comparison table) and Platform applications
  (`#applications`). They came from the bundle's full homepage board as a
  template with `{{…}}` placeholders and `sc-` tags; these were converted to
  plain HTML, with a small script for the How it works stage picker (arc,
  highlighted stage, "Clinical advantage" list). The design's lying patient in
  How it works was swapped for the seated patient used in the hero.
- **Kolo top bar and favicon (2026-12-04).** The logo is 44px tall on desktop
  and 34px on phones, with 5px of padding in the bar. Rules on `header nav` must
  be written `header nav.wrap`, or the `.wrap` padding rule wins and drops them;
  the 560px media query sets only side padding for the same reason. The favicon
  is the ring alone, cut from the left 242px of `assets/kolo-logo.png`
  (32, 48 and 192px plus a 180px Apple touch icon). Note that `sips --cropOffset 0 0`
  is ignored and crops from the centre; `1 1` works.
- **armyla.bio and envira.bio live in Arun's Wix account** (not the Volnay one),
  so the Wix connector can't reach them. On 2026-12-03 their records were
  changed by hand in the Wix dashboard (signed in as Arun in the app's browser):
  the three Wix A records edited to GitHub's addresses plus a fourth added, and
  `www` → `outout.github.io`. Neither has email records. Wix now shows "Your
  domain is set to point away from Wix" on armyla.bio; that is expected, don't
  click "Try Again".
- **Two versions per subsite (2026-12-03).** The public domains show a trimmed
  page (hero and contact only; the other sections carry `data-hide` and one CSS
  rule hides them, nothing deleted). The full page stays at the old github.io
  address for review. A Pages site serves one address, so each version has its
  own repo: in the local folder, branch `main` → `origin` (`<name>-site`, full)
  and branch `live` → remote `live` (`<name>-bio`, trimmed, with the domain).
  Edit the trimmed site with `git switch live`, commit, `git push live live:main`;
  the full one on `main` with `git push origin main`. Moving a domain between
  repos: remove it from the old repo first (`-F cname=null`), then set it on the
  new one; the site is briefly down while GitHub issues the certificate.
- **Stuck HTTPS certificate (kolo-bio.com, 2026-12-04).** DNS was right and CAA
  allowed Let's Encrypt, but after 30 minutes `https_certificate.state` was still
  `none` and the `pages/health` endpoint returned only nulls. Setting the same
  `cname` again did nothing. What worked: remove the domain and add it back,
  ```
  gh api -X PUT repos/outout/kolo-bio/pages -F cname=null
  gh api -X PUT repos/outout/kolo-bio/pages -f cname=www.kolo-bio.com
  ```
  The state went straight to `authorization_pending` and was `approved` within
  minutes; then `-F https_enforced=true`. GitHub commits "Delete CNAME" and
  "Create CNAME" to the branch while doing this, so `git pull` locally afterwards.
  The site is unreachable for a few seconds; DNS needs no change.
- **Subsite repos need `!CNAME` in their allow-list `.gitignore`**, or
  `tools/domain.sh` can't commit the CNAME file (it now uses `git add -f`).
- **Local preview:** macOS blocks tools started by the app from reading
  `~/Desktop`, so preview from a copy outside Desktop.
