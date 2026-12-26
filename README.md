# Antibot Armor Pro — Server-Side GTM (sGTM) Bot Filter & Webhook Safe-Pass

Official Apache-2.0 **Server-Side Google Tag Manager (sGTM)** Variable Template for **[Antibot Armor Pro — Global Edition](https://antibotarmor.com)**.

- Evaluates self-hosted edge headers (`x-antibot-armor-verdict`, `x-antibot-armor-score`, `x-adsec-bot-score`), `x-device-bot`, and 20 headless/scraper `User-Agent` signatures (`HeadlessChrome`, `Playwright`, `Puppeteer`, `Selenium`, `python-requests`, `curl`, etc.).
- **Built-in CRM & Checkout Webhook Safe-Pass:** preserves authenticated server-to-server O2O webhooks (`Shopify`, `Stripe`, `HubSpot`, `GoHighLevel`) so real paid orders are never falsely dropped as headless HTTP bots.
- Docs & Free 15-Second Funnel X-Ray: https://antibotarmor.com/docs.html
