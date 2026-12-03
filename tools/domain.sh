#!/bin/sh
# Turn a custom domain on or off for a GitHub Pages site (run from the site's repo root).
#
#   tools/domain.sh on  www.volnaytx.com     # go live on the domain
#   tools/domain.sh off www.volnaytx.com     # back to the github.io address
#
# "on" writes CNAME, points link previews (og:url / og:image) at the domain,
# commits, pushes and sets the Pages custom domain. Do it in the same sitting as
# the DNS change: from that moment the github.io address redirects to the domain.
# See DEPLOYMENT.md for the DNS records and the order of steps.
set -e
MODE=$1; DOMAIN=$2
[ -n "$MODE" ] && [ -n "$DOMAIN" ] || { sed -n '2,10p' "$0"; exit 1; }

REPO=$(gh repo view --json nameWithOwner -q .nameWithOwner)
OWNER=${REPO%%/*}; NAME=${REPO#*/}
GH_URL="https://$OWNER.github.io/$NAME/"
DOMAIN_URL="https://$DOMAIN/"
HTML=$(git ls-files '*.html' | grep -v '/' || true)   # top-level pages only

case $MODE in
  on)
    printf '%s\n' "$DOMAIN" > CNAME
    for f in $HTML; do sed -i '' "s#$GH_URL#$DOMAIN_URL#g" "$f"; done
    git add -f CNAME $HTML   # -f: the subsite repos ignore everything not on their allow-list
    git commit -m "Serve from $DOMAIN"
    git pull -q --rebase --autostash origin HEAD && git push origin HEAD
    gh api -X PUT "repos/$REPO/pages" -f cname="$DOMAIN" >/dev/null ;;
  off)
    # Removing the domain makes GitHub commit "Delete CNAME" itself, so pull it in.
    gh api -X PUT "repos/$REPO/pages" -F cname=null >/dev/null
    sleep 5; git pull -q --rebase --autostash origin HEAD
    git rm -q --ignore-unmatch CNAME
    for f in $HTML; do sed -i '' "s#$DOMAIN_URL#$GH_URL#g" "$f"; done
    git add $HTML
    git commit -m "Serve from $GH_URL again"
    git push origin HEAD ;;
  *) echo "mode must be on or off"; exit 1 ;;
esac
gh api "repos/$REPO/pages" --jq '{cname, html_url, status}'
