# InstaBox CI/CD & Custom Domain Deployment Guide

This repository (`Abraham-bill-clinton/tarot-instabox`) is configured to automatically build and deploy to your InstaBox server (`work-machine`) on every push to `main`.

---

## 1. One-Time GitHub Secret Setup (`INSTABOX_API_KEY`)

1. In PowerShell on your PC (logged into the InstaBox account that owns `work-machine`), create an API key:
   ```powershell
   npx instabox@latest keys create --name github-actions
   ```
2. Copy the generated key (`ibk_...`).
3. Open your GitHub repository → **Settings → Secrets and variables → Actions → New repository secret**:
   - **Name:** `INSTABOX_API_KEY`
   - **Value:** `<paste your ibk_... key>`
4. Trigger the workflow: either push to `main` or go to **Actions → Deploy to InstaBox → Run workflow**.

> If your repo is **private**, either make it public or add a GitHub Personal Access Token / Deploy Key so `git clone` inside `work-machine` can pull it.

---

## 2. Custom Domain Mapping (Option A: Cloudflare Worker)

This maps your custom domain to `https://3000-agrmdp776jekg4udnfs6nu3kxu.instabox.tech` with free HTTPS and **keeps InstaBox free-tier auto-wake working**.

1. Add your domain to **Cloudflare** (free plan).
2. In **DNS → Records**, add a proxied placeholder record for your subdomain:
   - **Type:** `AAAA`
   - **Name:** `tarot` (for `tarot.yourdomain.com`)
   - **IPv6 address:** `100::`
   - **Proxy status:** **Proxied** (orange cloud)
3. Deploy the worker from `cloudflare-worker/`:
   ```powershell
   cd cloudflare-worker
   npx wrangler login
   npx wrangler deploy
   ```
   Or paste `cloudflare-worker/worker.js` directly into **Cloudflare Dashboard → Workers & Pages → Create Worker**.
4. In **Workers & Pages → tarot-instabox-proxy → Settings → Domains & Routes**, add your custom domain or route:
   - `tarot.yourdomain.com/*`

*(Whenever a user visits `https://tarot.yourdomain.com`, Cloudflare forwards the request to InstaBox's ingress proxy, which automatically wakes `work-machine` if it was idle-paused.)*

---

## 3. Useful Server Commands

```powershell
# SSH into work-machine
npx instabox@latest ssh work-machine

# View live app logs (inside SSH)
pm2 logs tarot

# Restart app (inside SSH)
pm2 restart tarot

# Check published ports
npx instabox@latest port list work-machine
```
