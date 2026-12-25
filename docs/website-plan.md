# Website plan

Status: plan. Nothing is built or deployed.

## Goal

One page that shows what DATUM looks like and how to install it. It runs as a
Cloudflare Worker on the ratbase account, at `datum.ratbase.workers.dev`.

## What to build

A static page in `site/`, served by Workers static assets. It has no framework,
no build step, no Worker script and no database.

```
site/
  index.html        the page, with its CSS inline
  img/              screenshots as WebP, light and dark
  fonts/            Geist, Geist Mono and Doto as WOFF2
wrangler.jsonc      name "datum", the ratbase account_id, assets directory "./site"
```

## Page

1. Name, one sentence, and a large desktop screenshot. A light and dark switch
   changes the page and every screenshot.
2. Six features, each with a real screenshot: launcher, panels, overview, session
   menu, window tabs, Settings.
3. Install: the three commands from the README, with a copy button.
4. What it needs, what it was tested on, and a link to GitHub.

The page uses the tokens in `shell/theme/palettes/` and the rules in
[design-system.md](design-system.md).

## Steps

1. Write the page and convert the screenshots from `mockups/png/live/`.
2. Check it with `wrangler dev` on phone and desktop widths, in both modes, with
   the keyboard.
3. Deploy with `wrangler deploy`. Pin `account_id`, because the login can see more
   than one account.
4. Add the address to the README and to the GitHub repo.

## Later, only if needed

- Deploy from GitHub Actions on each push to `site/`.
- A custom domain.
- Visit counts with Cloudflare Web Analytics.

## Decide first

- The license. A public page invites people to install DATUM, and it has none.
