/* eslint-disable @typescript-eslint/no-require-imports */
const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const Module = require('node:module');
const ts = require('typescript');
const { NextRequest } = require('next/server');

// Execute production modules; only the HTTP transport and browser storage are replaced.
function load(relative, dependencies = {}) {
  const filename = path.resolve(__dirname, '..', relative);
  const loaded = new Module(filename, module);
  loaded.paths = Module._nodeModulePaths(path.dirname(filename));
  const original = loaded.require.bind(loaded);
  loaded.require = name => Object.hasOwn(dependencies, name) ? dependencies[name] : original(name);
  loaded._compile(ts.transpileModule(fs.readFileSync(filename, 'utf8'), {
    compilerOptions: { module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2022 },
  }).outputText, filename);
  return loaded.exports;
}
async function http(fake, work) {
  const previous = global.fetch;
  global.fetch = fake;
  try { return await work(); } finally { global.fetch = previous; }
}
function services() {
  const api = load('src/api/apiClient.js');
  const dependencies = { '@/api/apiClient': api, '../api/apiClient': api };
  return {
    cart: load('src/service/cartService.ts', dependencies),
    account: load('src/service/accountService.ts', dependencies),
    tracking: load('src/service/orderTrackingService.ts', dependencies),
    product: load('src/service/productService.js', dependencies),
  };
}
async function transport(handler, work) {
  return http(async (url, options) => {
    if (url.endsWith('/auth/csrf')) return Response.json({ data: { headerName: 'X-XSRF-TOKEN', token: 'business-test' } });
    assert.equal(options.credentials, 'include');
    if (options.method !== 'GET') assert.equal(options.headers.get('X-XSRF-TOKEN'), 'business-test');
    return handler(new URL(url), options);
  }, () => work(services()));
}
const lines = [{ variantId: 101, quantity: 2 }];
const order = { code: `ORD-${'A'.repeat(28)}`, checkoutToken: 'test-only-order-token' };
const draft = {
  recipientName: 'Khách kiểm thử', recipientPhone: '0900000000', recipientEmail: 'buyer@example.test',
  address: 'Địa chỉ kiểm thử', note: '', shippingMethod: 'STANDARD', items: lines,
  checkoutKey: 'business-test-key', voucherCode: 'TEST50',
};

test('KH01 | Tìm kiếm kết hợp danh mục, màu, kích thước và khoảng giá', async () => {
  await transport((url, options) => {
    assert.equal(url.pathname, '/api/v1/product/cards');
    assert.equal(url.searchParams.get('q'), 'áo & váy');
    assert.deepEqual(url.searchParams.getAll('categoryIds'), ['2', '3']);
    assert.deepEqual(url.searchParams.getAll('colorIds'), ['4', '5']);
    assert.deepEqual(url.searchParams.getAll('sizeIds'), ['6']);
    assert.equal(url.searchParams.get('minPrice'), '100000');
    assert.equal(url.searchParams.get('maxPrice'), '500000');
    assert.equal(url.searchParams.get('page'), '1');
    assert.equal(url.searchParams.get('sort'), 'price_asc');
    assert.equal(options.method, 'GET');
    return Response.json({ data: { content: [] } });
  }, async ({ product }) => assert.deepEqual((await product.getProductCards({ q: 'áo & váy', categoryIds: [2, 3], colorIds: [4, 5], sizeIds: [6], minPrice: 100000, maxPrice: 500000, page: 1, sort: 'price_asc' })).data.content, []));
});
test('KH02 | Sản phẩm không tồn tại giữ nguyên lỗi 404', async () => {
  await transport(() => Response.json({ message: 'Không tìm thấy sản phẩm', code: 'PRODUCT_NOT_FOUND' }, { status: 404 }),
    async ({ product }) => assert.rejects(product.getProductDetail('missing'), e => e.status === 404 && e.code === 'PRODUCT_NOT_FOUND'));
});

async function storage(work) {
  const previous = Object.getOwnPropertyDescriptor(global, 'localStorage');
  const data = new Map();
  Object.defineProperty(global, 'localStorage', { configurable: true, value: {
    getItem: key => data.get(key) ?? null, setItem: (key, value) => data.set(key, String(value)), removeItem: key => data.delete(key),
  } });
  try { await work(load('src/cart/guestStorage.ts'), data); }
  finally { if (previous) Object.defineProperty(global, 'localStorage', previous); else delete global.localStorage; }
}
test('KH03 | Giỏ khách giữ nguyên biến thể và số lượng sau khi đọc lại', () => storage(async s => {
  const cart = { mergeKey: crypto.randomUUID(), items: lines };
  s.writeGuestCart(cart);
  assert.deepEqual(s.readGuestCart().items, lines);
  assert.equal(s.readGuestCart().mergeKey, cart.mergeKey);
}));
test('KH04 | Lọc số lượng âm, bằng 0, thập phân, quá 999 và mã biến thể sai', () => storage(async s => {
  s.writeGuestCart({ mergeKey: crypto.randomUUID(), items: [
    ...lines, { variantId: 2, quantity: 0 }, { variantId: 3, quantity: -1 }, { variantId: 4, quantity: 1.5 },
    { variantId: 5, quantity: 1000 }, { variantId: 0, quantity: 1 }, { variantId: '6', quantity: 1 },
  ] });
  assert.deepEqual(s.readGuestCart().items, lines);
}));
test('KH05 | Giỏ khách chấp nhận số lượng biên 1 và 999', () => storage(async s => {
  const items = [{ variantId: 1, quantity: 1 }, { variantId: 2, quantity: 999 }];
  s.writeGuestCart({ mergeKey: crypto.randomUUID(), items });
  assert.deepEqual(s.readGuestCart().items, items);
}));
test('KH06 | Dữ liệu giỏ bị hỏng không làm ứng dụng ném lỗi', () => storage(async (s, data) => {
  data.set(s.GUEST_CART_KEY, '{broken');
  assert.deepEqual(s.readGuestCart().items, []);
}));
test('KH07 | Chỉ xóa giỏ khách ứng với đúng lần gộp', () => storage(async s => {
  const key = crypto.randomUUID();
  s.writeGuestCart({ mergeKey: key, items: lines });
  s.clearMergedGuestCart(crypto.randomUUID());
  assert.deepEqual(s.readGuestCart().items, lines);
  s.clearMergedGuestCart(key);
  assert.deepEqual(s.readGuestCart().items, []);
}));

process.env.WORKFLOW_COOKIE_SECRET = 'business-test-only-secret-with-at-least-32-characters';
const cookie = load('src/utils/server/workflowCookie.ts');
const flow = load('src/app/api/checkout-flow/route.ts', { '@/utils/server/workflowCookie': cookie });
function flowRequest(body) {
  return new NextRequest('http://localhost:3000/api/checkout-flow', {
    method: 'POST', headers: { Origin: 'http://localhost:3000', 'Content-Type': 'application/json', Cookie: `${cookie.WORKFLOW_COOKIE}=${cookie.signWorkflow('checkout')}` }, body: JSON.stringify(body),
  });
}
for (const [id, label, items] of [
  ['KH08', 'giỏ rỗng', []], ['KH09', 'số lượng bằng 0', [{ variantId: 1, quantity: 0 }]],
  ['KH10', 'số lượng âm', [{ variantId: 1, quantity: -1 }]], ['KH11', 'số lượng thập phân', [{ variantId: 1, quantity: 1.5 }]],
  ['KH12', 'số lượng vượt 999', [{ variantId: 1, quantity: 1000 }]], ['KH13', 'mã biến thể bằng 0', [{ variantId: 0, quantity: 1 }]],
]) test(`${id} | Chặn đặt hàng với ${label}`, () => http(async () => assert.fail('Không được gọi backend khi giỏ sai'), async () => {
  const response = await flow.POST(flowRequest({ phase: 'checkout', items }));
  assert.equal(response.status, 400);
  assert.equal(response.cookies.get(cookie.WORKFLOW_COOKIE), undefined);
}));
function csrfResponse() {
  return Response.json({ data: { headerName: 'X-XSRF-TOKEN', token: 'quote-token' } }, { headers: { 'Set-Cookie': 'XSRF-TOKEN=quote-token; Path=/' } });
}
test('KH14 | Chỉ mở đặt hàng khi backend báo sản phẩm có thể mua', () => http(async (url, options) => {
  if (url.endsWith('/auth/csrf')) return csrfResponse();
  assert.equal(new URL(url).pathname, '/api/v1/cart/quote');
  assert.deepEqual(JSON.parse(options.body), { items: lines });
  assert.equal(options.headers['X-XSRF-TOKEN'], 'quote-token');
  return Response.json({ data: { items: [{ ...lines[0], purchasable: true }] } });
}, async () => {
  const response = await flow.POST(flowRequest({ phase: 'checkout', items: lines }));
  assert.equal(response.status, 200);
  assert.equal(cookie.verifyWorkflow(response.cookies.get(cookie.WORKFLOW_COOKIE).value).phase, 'checkout');
}));
test('KH15 | Không mở đặt hàng nếu backend báo hết hàng', () => http(async url => url.endsWith('/auth/csrf') ? csrfResponse() : Response.json({ data: { items: [{ purchasable: false }] } }), async () => {
  const response = await flow.POST(flowRequest({ phase: 'checkout', items: lines }));
  assert.equal(response.status, 409);
  assert.equal(response.cookies.get(cookie.WORKFLOW_COOKIE), undefined);
}));
test('KH16 | Backend mất kết nối không cấp quyền đặt hàng', () => http(async () => { throw new TypeError('offline'); }, async () => {
  const response = await flow.POST(flowRequest({ phase: 'checkout', items: lines }));
  assert.equal(response.status, 503);
  assert.equal(response.cookies.get(cookie.WORKFLOW_COOKIE), undefined);
}));
test('KH17 | Gửi tạo đơn không đưa giá và tổng tiền do khách tự khai', async () => {
  await transport((url, options) => {
    assert.equal(url.pathname, '/api/v1/checkout/orders');
    assert.deepEqual(JSON.parse(options.body), draft);
    assert.equal(options.method, 'POST');
    return Response.json({ data: { ...order, status: 'PENDING', paymentStatus: 'PENDING' } });
  }, async ({ cart }) => assert.equal((await cart.createCheckout(draft)).code, order.code));
});
test('KH18 | Mã giảm giá bị từ chối không trả kết quả thành công giả', async () => {
  await transport((url, options) => {
    assert.equal(url.pathname, '/api/v1/checkout/orders/voucher');
    assert.deepEqual(JSON.parse(options.body), { code: 'EXPIRED', items: lines });
    return Response.json({ code: 'VOUCHER_EXPIRED', message: 'Mã đã hết hạn' }, { status: 409 });
  }, async ({ cart }) => assert.rejects(cart.quoteVoucher(lines, 'EXPIRED'), e => e.status === 409 && e.code === 'VOUCHER_EXPIRED'));
});
test('KH19 | Báo giá giữ nguyên số tiền và ưu đãi do backend trả về', async () => {
  const pricing = { subtotal: 600000, shippingFee: 0, membershipDiscountAmount: 30000, couponDiscountAmount: 50000, discountAmount: 80000, totalAmount: 520000 };
  await transport((url, options) => {
    assert.equal(url.pathname, '/api/v1/checkout/orders/quote');
    assert.deepEqual(JSON.parse(options.body), { voucherCode: 'TEST50', shippingMethod: 'STANDARD', items: lines });
    return Response.json({ data: pricing });
  }, async ({ cart }) => assert.deepEqual(await cart.quoteCheckout(lines, 'STANDARD', 'TEST50'), pricing));
});
test('KH20 | Hủy đơn khách vãng lai phải gửi token của đơn', async () => {
  await transport((url, options) => {
    assert.equal(url.pathname, `/api/v1/checkout/orders/${order.code}/cancel`);
    assert.equal(options.headers.get('X-Checkout-Token'), order.checkoutToken);
    assert.equal(options.method, 'POST');
    return Response.json({ data: { code: order.code, status: 'CANCELLED' } });
  }, async ({ cart }) => {
    const result = await cart.checkoutStatus(order, true);
    assert.equal(result.status, 'CANCELLED');
    assert.equal(result.checkoutToken, order.checkoutToken);
  });
});
for (const [id, code] of [['KH21', '00'], ['KH22', '02']]) test(`${id} | Chấp nhận kết quả xác minh VNPay ${code}`, async () => {
  await transport((url, options) => {
    assert.ok(url.pathname.endsWith('/payment/verify'));
    assert.equal(url.searchParams.get('vnp_TxnRef'), 'test-reference');
    assert.equal(options.headers.get('X-Checkout-Token'), order.checkoutToken);
    return Response.json({ data: { RspCode: code } });
  }, async ({ cart }) => assert.equal(await cart.verifyCheckoutReturn(order, new URLSearchParams({ vnp_TxnRef: 'test-reference' })), undefined));
});
test('KH23 | Từ chối mã xác minh thanh toán thất bại', async () => {
  await transport(() => Response.json({ data: { RspCode: '97' } }), async ({ cart }) => assert.rejects(cart.verifyCheckoutReturn(order, new URLSearchParams()), /Không xác minh/));
});
test('KH24 | Đơn chưa thanh toán không được chuyển thành công', () => http(async () => Response.json({ data: { status: 'PENDING', paymentStatus: 'PENDING' } }), async () => {
  const response = await flow.POST(flowRequest({ phase: 'paid', ...order }));
  assert.equal(response.status, 409);
  assert.equal(response.cookies.get(cookie.WORKFLOW_COOKIE), undefined);
}));
test('KH25 | Đơn đã thanh toán mới nhận cookie trang thành công', () => http(async (_url, options) => {
  assert.equal(options.headers['X-Checkout-Token'], order.checkoutToken);
  return Response.json({ data: { status: 'CONFIRMED', paymentStatus: 'PAID' } });
}, async () => {
  const response = await flow.POST(flowRequest({ phase: 'paid', ...order }));
  assert.equal(response.status, 200);
  assert.equal(cookie.verifyWorkflow(response.cookies.get(cookie.WORKFLOW_COOKIE).value).phase, 'paid');
}));
test('KH26 | Chuẩn hóa mã và số điện thoại khi tra cứu đơn', async () => {
  await transport((url, options) => {
    assert.equal(url.pathname, '/api/v1/checkout/orders/lookup');
    assert.deepEqual(JSON.parse(options.body), { code: 'ORD-TEST', phone: '0900000000' });
    return Response.json({ data: { code: 'ORD-TEST' } });
  }, async ({ tracking }) => assert.equal((await tracking.lookupOrder(' ord-test ', ' 0900000000 ')).code, 'ORD-TEST'));
});
test('KH27 | Sai thông tin tra cứu giữ nguyên lỗi từ backend', async () => {
  await transport(() => Response.json({ code: 'ORDER_NOT_FOUND', message: 'Không tìm thấy đơn' }, { status: 404 }),
    async ({ tracking }) => assert.rejects(tracking.lookupOrder('ORD-TEST', '0999999999'), e => e.code === 'ORDER_NOT_FOUND'));
});
test('KH28 | Gửi yêu cầu trả đúng mặt hàng, số lượng và lý do', async () => {
  await transport((url, options) => {
    assert.equal(url.pathname, '/api/v1/me/orders/10/returns');
    assert.deepEqual(JSON.parse(options.body), { orderId: 10, reason: 'Sai kích thước', items: [{ orderItemId: 30, quantity: 1 }] });
    return Response.json({ data: { status: 'PENDING' } });
  }, async ({ account }) => assert.equal((await account.requestReturn(10, 'Sai kích thước', [{ orderItemId: 30, quantity: 1 }])).status, 'PENDING'));
});
test('KH29 | Đánh giá giữ nguyên số sao và nội dung khách nhập', async () => {
  await transport((url, options) => {
    assert.equal(url.pathname, '/api/v1/me/orders/10/items/30/review');
    assert.equal(options.method, 'PUT');
    assert.deepEqual(JSON.parse(options.body), { rating: 4, comment: 'Đúng màu đã chọn' });
    return Response.json({ data: { id: 8, rating: 4 } });
  }, async ({ account }) => assert.equal((await account.saveReview(10, 30, 4, 'Đúng màu đã chọn')).rating, 4));
});
test('KH30 | Không đủ điểm đổi ưu đãi phải trả lỗi', async () => {
  await transport((url, options) => {
    assert.equal(url.pathname, '/api/v1/me/loyalty/redeem');
    assert.deepEqual(JSON.parse(options.body), { rewardId: 5, key: 'redeem-test' });
    return Response.json({ code: 'INSUFFICIENT_POINTS', message: 'Chưa đủ điểm' }, { status: 409 });
  }, async ({ account }) => assert.rejects(account.redeemReward(5, 'redeem-test'), e => e.code === 'INSUFFICIENT_POINTS'));
});
test('KH31 | Hủy đơn tài khoản giữ nguyên lỗi khi không đủ điều kiện', async () => {
  await transport((url, options) => {
    assert.equal(url.pathname, '/api/v1/me/orders/10/cancel');
    assert.equal(options.method, 'POST');
    return Response.json({ code: 'INVALID_ORDER_STATUS', message: 'Không thể hủy' }, { status: 409 });
  }, async ({ account }) => assert.rejects(account.cancelOrder(10), e => e.code === 'INVALID_ORDER_STATUS'));
});
