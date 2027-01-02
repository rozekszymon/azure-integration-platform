// Renders .drawio files to PNG with draw.io's own viewer (offline, from the jgraph/drawio webapp).
const { chromium } = require('playwright');
const fs = require('fs'); const path = require('path');
const webapp = process.env.DRAWIO_WEBAPP || '/tmp/drawio/repo/src/main/webapp';
(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({ deviceScaleFactor: 2, viewport: { width: 1600, height: 1000 } });
  page.on('pageerror', e => console.log('pageerror', e.message));
  const tmp = path.join(webapp, '_render.html');
  fs.writeFileSync(tmp, '<!DOCTYPE html><html><body style="margin:0;background:#08080a"><div id="d" style="display:inline-block;padding:20px"></div><script src="js/viewer-static.min.js"></script></body></html>');
  for (const file of process.argv.slice(2)) {
    await page.goto('file://' + tmp);
    await page.waitForFunction(() => typeof GraphViewer === 'function');
    let xml = fs.readFileSync(file, 'utf8');
    // The .drawio keeps draw.io's built-in icon paths; inline them only for this offline render.
    xml = xml.replace(/image=(img\/lib\/[^;"]+\.svg)/g, (m, p) =>
      'image=data:image/svg+xml,' + fs.readFileSync(path.join(webapp, p)).toString('base64'));
    const info = await page.evaluate((xml) => {
      const el = document.getElementById('d');
      const node = mxUtils.parseXml(xml).documentElement;
      const v = new GraphViewer(el, node, { highlight: 'none', nav: false, toolbar: null, border: 10, resize: true });
      return [el.querySelectorAll('svg').length, el.innerHTML.length];
    }, xml);
    await page.waitForTimeout(2000);
    const out = file.replace(/\.drawio$/, '.png');
    await (await page.$('#d')).screenshot({ path: out }); console.log(out, info);
  }
  await browser.close();
})();
