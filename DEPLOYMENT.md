# Deployment playbook

How the Volnay site is hosted, how to move it onto its own domain, and what we
learned getting here. The same steps apply to the subsidiary sites.

## Where things are now

| Site | Hosting | Address today | Custom domain |
| --- | --- | --- | --- |
| Volnay | GitHub Pages, repo `outout/VolnayWebsite`, branch `main`, root folder | https://outout.github.io/VolnayWebsite/ | `www.volnaytx.com`, switched off until the team approves |

`volnaytx.com` itself still serves the old Wix editor site. Its DNS is managed
in Wix (Wix nameservers) and its email runs on Microsoft 365.

### Subsidiary sites (prepared, not live)

| Site | Repo (private, Pages off) | Local folder | Domain |
| --- | --- | --- | --- |
| Armyla | `outout/armyla-site` | `armyla-site/` | to be decided |
| Envira | `outout/envira-site` | `envira-site/` | to be decided |
| Trutina | `outout/trutina-site` | `trutina-site/` | to be decided |

Each local folder is its own git repo and is ignored by the Volnay repo. A
`.gitignore` allow-list lets in only `index.html`, `thanks.html`, `assets/` and
`.nojekyll`, so spreadsheets, guides, AI images and drafts in the same folder
never reach GitHub. Their details are not public yet: nothing goes live without
team approval.

**Going live (per site, after approval):**

1. Make the repo public: `gh repo edit outout/<repo> --visibility public --accept-visibility-change-consequences`
   (free GitHub Pages needs a public repo; the site is public the moment Pages is on).
2. Turn on Pages from `main`, root:
   `gh api -X POST repos/outout/<repo>/pages -f 'source[branch]=main' -f 'source[path]=/'`
3. In the site folder, in the same sitting as the DNS change: `../tools/domain.sh on www.<domain>`
4. At the domain's DNS provider: `www` CNAME → `outout.github.io`, `@` A records
   → `185.199.108.153`, `185.199.109.153`, `185.199.110.153`, `185.199.111.153`. Leave MX/TXT (email) records alone.
5. Enforce HTTPS once the certificate is issued, then check the site and email.

**Known issue before go-live:** the Armyla contact form posts to `/thanks.html`
(a Netlify-style form). GitHub Pages can't receive form posts, so it needs the
same treatment as the Volnay form (formsubmit.co or a mailto fallback). Envira
and Trutina forms open the visitor's mail app and work anywhere. Armyla's
`href="/"` links only work once it has its own domain.

## Going live on the domain (when approved)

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
   `gh api -X PUT repos/outout/VolnayWebsite/pages -F https_enforced=true`.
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

Email breaks only if these are deleted or edited, or if the nameservers move
away from Wix without copying them over first.

## Updating the site

Edit, commit, push to `main`. GitHub Pages rebuilds in about a minute.

## Lessons learned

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
- **Single-file build** (`tools/build_single.py` → `dist/index.html`) inlines
  scripts and images, for hosts that take one file. When inlining scripts, the
  text `<!--`, `<script` and `<x-dc` inside them must be escaped, or the page
  breaks (`support.js` re-reads the page source and takes the first `<x-dc`).
- **Local preview:** macOS blocks tools started by the app from reading
  `~/Desktop`, so preview from a copy outside Desktop.
