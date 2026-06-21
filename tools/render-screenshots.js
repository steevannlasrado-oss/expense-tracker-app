const puppeteer = require('puppeteer');
const path = require('path');
const fs = require('fs');

(async () => {
  const browser = await puppeteer.launch({
    headless: 'new',
    args: ['--no-sandbox', '--disable-setuid-sandbox']
  });

  const page = await browser.newPage();
  const htmlPath = path.resolve(__dirname, 'screenshot-template.html');
  const fileUrl = 'file:///' + htmlPath.replace(/\\/g, '/');

  await page.goto(fileUrl, { waitUntil: 'networkidle0' });

  // Ensure output directory exists
  const outDir = path.resolve(__dirname, '..', 'assets', 'screenshots');
  if (!fs.existsSync(outDir)) {
    fs.mkdirSync(outDir, { recursive: true });
  }

  // Screenshot 1: Dashboard
  const dashboardEl = await page.$('#screen-dashboard');
  if (dashboardEl) {
    await dashboardEl.screenshot({
      path: path.join(outDir, 'screenshot-main.png'),
      omitBackground: false
    });
    console.log('✓ Saved screenshot-main.png');
  }

  // Screenshot 2: Transaction List
  const listEl = await page.$('#screen-list');
  if (listEl) {
    await listEl.screenshot({
      path: path.join(outDir, 'screenshot-list.png'),
      omitBackground: false
    });
    console.log('✓ Saved screenshot-list.png');
  }

  await browser.close();
  console.log('Done. Screenshots saved to:', outDir);
})();