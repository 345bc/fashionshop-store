/* eslint-disable @typescript-eslint/no-require-imports */
const assert = require('node:assert/strict');
const { spawn } = require('node:child_process');
const { after, before, test } = require('node:test');
const { setTimeout: delay } = require('node:timers/promises');
const { chromium } = require('playwright-core');

const origin = 'http://127.0.0.1:18300';
const csrf = { headerName: 'X-XSRF-TOKEN', token: 'browser-csrf' };
const emptyCart = { items: [], totalQuantity: 0, subtotal: 0 };
const product = {
  id: 42, slug: 'qa-product', name: 'Áo kiểm thử', description: '', basePrice: 100000,
  colors: [{ id: 1, name: 'Đen', hexCode: '#000000' }], sizes: [{ id: 1, name: 'M' }],
  variants: [{ id: 42, colorId: 1, sizeId: 1, stockQuantity: 0, images: [] }],
  averageRating: 0, reviewsCount: 0,
};
let server;
let browser;

before(async () => {
  server = spawn(process.execPath, [require.resolve('next/dist/bin/next'), 'start', '-H', '127.0.0.1', '-p', '18300'], { stdio: ['ignore', 'pipe', 'pipe'] });
  let output = '';
  server.stdout.on('data', chunk => { output += chunk; });
  server.stderr.on('data', chunk => { output += chunk; });
  for (let attempt = 0; attempt < 100; attempt++) {
    if (server.exitCode !== null) throw new Error(output);
    if (output.includes('Ready in')) break;
    await delay(200);
  }
  assert.match(output, /Ready in/, 'Run npm run build before running browser tests');
  const executablePath = process.env.BROWSER_EXECUTABLE;
  browser = await chromium.launch(executablePath ? { executablePath } : { channel: 'chrome' });
});

after(async () => {
  await browser?.close();
  server?.kill();
});

async function pageWithApi(t, fixture, viewport = { width: 390, height: 844 }) {
  const page = await browser.newPage({ viewport });
  page.setDefaultTimeout(10000);
  t.after(() => page.close());
  await page.route('**/api/v1/**', async route => {
    const path = new URL(route.request().url()).pathname.slice('/api/v1'.length);
    const custom = await fixture?.(path, route.request());
    let payload = { data: [] };
    let status = 200;
    if (path === '/auth/me' || path === '/auth/refresh') {
      status = 401;
      payload = { message: 'Bạn chưa đăng nhập' };
    } else if (path === '/auth/csrf') {
      payload = { data: csrf };
    } else if (path === '/cart' || path === '/cart/quote') {
      payload = { data: emptyCart };
    } else if (path.endsWith('/bought-together')) {
      payload = { data: { products: [] } };
    } else if (path === '/product/similars') {
      payload = { data: { content: [] } };
    }
    await route.fulfill({ status, json: payload, ...custom });
  });
  return page;
}

async function assertFocus(page, locator) {
  await page.waitForFunction(element => document.activeElement === element, await locator.elementHandle());
}

async function assertNoHorizontalOverflow(page) {
  const overflow = await page.evaluate(() => document.documentElement.scrollWidth - window.innerWidth);
  assert.ok(overflow <= 1, `Viewport has ${overflow}px of horizontal overflow`);
}

test('responsive navigation and empty cart keep keyboard focus and restore it on Escape', { timeout: 45000 }, async t => {
  const page = await pageWithApi(t);
  await page.goto(origin);
  await page.getByRole('button', { name: 'Mở menu', exact: true }).press('Enter');
  const menu = page.getByRole('dialog', { name: 'Menu điều hướng' });
  const closeMenu = menu.getByRole('button', { name: 'Đóng menu' });
  await assertFocus(page, closeMenu);
  await page.keyboard.press('Shift+Tab');
  assert.ok(await menu.evaluate(element => element.contains(document.activeElement)));
  await page.keyboard.press('Tab');
  await assertFocus(page, closeMenu);
  await page.keyboard.press('Escape');
  await assertFocus(page, page.getByRole('button', { name: 'Mở menu', exact: true }));

  const cartButton = page.getByRole('button', { name: /Mở giỏ hàng/ });
  await cartButton.press('Enter');
  const cart = page.getByRole('dialog', { name: 'Giỏ hàng' });
  await cart.getByRole('heading', { name: 'Giỏ hàng đang trống' }).waitFor();
  const closeCart = cart.getByRole('button', { name: 'Đóng giỏ hàng' });
  await assertFocus(page, closeCart);
  await page.keyboard.press('Shift+Tab');
  await assertFocus(page, cart.getByRole('link', { name: 'Khám phá sản phẩm' }));
  await page.keyboard.press('Tab');
  await assertFocus(page, closeCart);
  await page.keyboard.press('Escape');
  await cart.waitFor({ state: 'hidden' });
  await assertFocus(page, cartButton);
  for (const width of [320, 390, 768, 1440]) {
    await page.setViewportSize({ width, height: 900 });
    await assertNoHorizontalOverflow(page);
  }
});

test('catalog filters contain focus and return it to the trigger on Escape', { timeout: 45000 }, async t => {
  const page = await pageWithApi(t, path => path === '/product/cards'
    ? { json: { data: { content: [], totalElements: 0, totalPages: 0 } } }
    : undefined);
  await page.goto(origin + '/products?q=ao');
  const trigger = page.getByRole('button', { name: /Mở bộ lọc/ });
  await trigger.press('Enter');
  const filters = page.getByRole('dialog', { name: 'Bộ lọc', exact: true });
  const close = filters.getByRole('button', { name: 'Đóng bộ lọc' });
  await assertFocus(page, close);
  await page.keyboard.press('Shift+Tab');
  assert.ok(await filters.evaluate(element => element.contains(document.activeElement)));
  await page.keyboard.press('Tab');
  await assertFocus(page, close);
  await page.keyboard.press('Escape');
  await filters.waitFor({ state: 'hidden' });
  await assertFocus(page, trigger);
  assert.equal(await trigger.getAttribute('aria-expanded'), 'false');
});

test('anonymous account navigation redirects to login and failed login preserves the form', { timeout: 45000 }, async t => {
  let attempts = 0;
  const page = await pageWithApi(t, (path, request) => {
    if (path !== '/auth/login') return;
    attempts++;
    assert.equal(request.postDataJSON().email, 'qa@example.test');
    return { status: 401, json: { message: 'Sai email hoặc mật khẩu' } };
  });
  await page.goto(`${origin}/profile`);
  assert.equal(new URL(page.url()).pathname, '/login');
  assert.equal(new URL(page.url()).searchParams.get('returnTo'), '/profile');
  const submit = page.getByRole('button', { name: 'Đăng nhập', exact: true });
  await submit.press('Enter');
  assert.equal(attempts, 0);
  await page.getByLabel('Email').fill('qa@example.test');
  await page.locator('input[type=password]').fill('invalid-password');
  await submit.press('Enter');
  await page.getByText('Sai email hoặc mật khẩu', { exact: true }).waitFor();
  assert.equal(attempts, 1);
  assert.equal(await page.getByLabel('Email').inputValue(), 'qa@example.test');
});

test('404 route and product loading, forbidden, missing, failure and recovery render distinct states', { timeout: 45000 }, async t => {
  let releaseLoading;
  const loading = new Promise(resolve => { releaseLoading = resolve; });
  let retry = 0;
  const page = await pageWithApi(t, async path => {
    if (path === '/product/detail/expired') return { status: 401, json: { message: 'Phiên đã hết hạn' } };
    if (path === '/product/detail/forbidden') {
      await loading;
      return { status: 403, json: { message: 'Truy cập bị từ chối' } };
    }
    if (path === '/product/detail/missing') return { status: 404, json: { message: 'Không tìm thấy' } };
    if (path === '/product/detail/qa-product') {
      if (retry++ === 0) return { status: 503, json: { message: 'Tạm gián đoạn' } };
      return { json: { data: product } };
    }
  });
  const heading = name => page.getByRole('heading', { name });
  await page.goto(`${origin}/login`);
  const response = await page.goto(`${origin}/qa-missing-page`);
  assert.equal(response.status(), 404);
  await heading('Không tìm thấy trang').waitFor();
  await page.getByText('404', { exact: true }).waitFor();
  assert.equal(await page.getByRole('link', { name: 'Về trang chủ' }).getAttribute('href'), '/');
  await page.getByRole('button', { name: 'Quay lại' }).press('Enter');
  await page.waitForURL(`${origin}/login`);

  await page.goto(`${origin}/product/expired`);
  await heading('Vui lòng đăng nhập').waitFor();
  assert.equal(await page.getByRole('link', { name: 'Đăng nhập', exact: true }).getAttribute('href'), '/login?returnTo=%2Fproduct%2Fexpired');

  await page.goto(`${origin}/product/forbidden`);
  try {
    await page.getByRole('status', { name: 'Đang tải chi tiết sản phẩm' }).waitFor();
  } finally {
    releaseLoading();
  }
  await heading('Bạn không có quyền xem sản phẩm này').waitFor();
  await page.goto(`${origin}/product/missing`);
  await heading('Không tìm thấy sản phẩm').waitFor();
  await page.goto(`${origin}/product/qa-product`);
  await heading('Không thể tải thông tin sản phẩm').waitFor();
  await page.getByRole('button', { name: 'Thử lại' }).press('Enter');
  await heading('Áo kiểm thử').waitFor();
  assert.equal(await page.getByRole('button', { name: /Thêm vào giỏ hàng/i }).isEnabled(), false);
  await assertNoHorizontalOverflow(page);
});

test('cart failure remains retryable without replacing the page', { timeout: 45000 }, async t => {
  let cartAvailable = false;
  const page = await pageWithApi(t, path => {
    if (path === '/cart/quote' && !cartAvailable) return { status: 503, json: { message: 'Chưa thể tải giỏ hàng' } };
  });
  await page.addInitScript(() => localStorage.setItem('zella.guest-cart.v1', JSON.stringify({
    mergeKey: 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', items: [{ variantId: 42, quantity: 1 }],
  })));
  await page.goto(origin);
  await page.getByRole('button', { name: /Mở giỏ hàng/ }).press('Enter');
  const cart = page.getByRole('dialog', { name: 'Giỏ hàng' });
  try {
    await cart.getByRole('alert').getByText('Chưa thể tải giỏ hàng').waitFor();
  } catch (error) {
    t.diagnostic(await cart.innerText());
    throw error;
  }
  assert.equal(await page.getByRole('alert').getByText('Không thể kết nối đến máy chủ').count(), 0);
  cartAvailable = true;
  await cart.getByRole('button', { name: 'Thử lại' }).press('Enter');
  await cart.getByRole('heading', { name: 'Giỏ hàng đang trống' }).waitFor();
  assert.equal(await cart.getByRole('button', { name: 'Tiến hành đặt hàng' }).isEnabled(), false);
});

test('connection failure shows the standalone message in the storefront font', { timeout: 45000 }, async t => {
  const page = await pageWithApi(t);
  await page.goto(`${origin}/login`);
  const email = page.getByLabel('Email');
  await email.fill('qa@example.test');
  await page.evaluate(() => window.dispatchEvent(new Event('offline')));
  const notice = page.getByRole('alert').filter({ hasText: 'Không thể kết nối đến máy chủ' });
  await notice.waitFor();
  await email.waitFor({ state: 'hidden' });
  assert.equal(await page.getByRole('button', { name: 'Đóng thông báo' }).count(), 0);
  assert.ok(await notice.evaluate(element => getComputedStyle(element).fontFamily === getComputedStyle(document.body).fontFamily));
  await page.reload();
  await email.waitFor();
});
