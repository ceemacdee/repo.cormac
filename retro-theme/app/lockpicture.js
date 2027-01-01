// node lockpicture.js <slide-to-unlock.jpg> <out.png> [clock]: the picture for iOS's own Lock Screen: the wallpaper with the slider, and
// the grey bar of app/index.html drawn tall enough for iOS's date and clock. "clock" draws roughly where iOS puts those, to look at.
const { chromium } = require('playwright'), path = require('path');
(async () => {
  const [from, out, clock] = process.argv.slice(2), b = await chromium.launch(), p = await b.newPage({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 3 });
  await p.goto('file://' + path.resolve(from));
  await p.evaluate(clock => {
    const src = document.images[0].src;
    document.head.innerHTML = '<style>*{margin:0}body{width:390px;height:844px;overflow:hidden;position:relative;font-family:Helvetica Neue,Helvetica,Arial,sans-serif;color:#fff;text-align:center;background:none}img{position:absolute;left:0;top:0;width:390px;height:844px}.top{position:absolute;box-sizing:border-box;left:0;right:0;top:0;height:214px;background:linear-gradient(rgba(0,0,0,.6) 47px,rgba(0,0,0,0) 47px),linear-gradient(transparent 47px,rgba(51,51,51,.68) 47px,rgba(45,45,45,.67) 100px,rgba(25,25,25,.64) 130px,rgba(0,0,0,.6) 130.3px);border-bottom:1px solid rgba(0,0,0,.8)}</style>';
    document.body.removeAttribute('style');
    document.body.innerHTML = `<img src="${src}"><div class="top"></div>` + (clock ? '<div style="position:absolute;width:100%;top:88px;font-size:22px;font-weight:500">Friday 1 January</div><div style="position:absolute;width:100%;top:108px;font-size:92px;line-height:96px;font-weight:500">10:35</div>' : '');
  }, clock);
  await p.waitForTimeout(400); await p.screenshot({ path: out }); await b.close();
})();
