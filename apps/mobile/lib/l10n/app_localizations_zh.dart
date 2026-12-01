// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class L10nZh extends L10n {
  L10nZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => '新山批发';

  @override
  String get retry => '再试一次';

  @override
  String get cancel => '取消';

  @override
  String get ok => '好';

  @override
  String get save => '保存';

  @override
  String get next => '下一步';

  @override
  String get back => '返回';

  @override
  String get optional => '可以不填';

  @override
  String get errNetwork => '连不上网络，请检查网络再试';

  @override
  String get errUnknown => '出了点问题，请再试一次';

  @override
  String get errAuth => '验证码不对或过期了，请再试一次';

  @override
  String get errNotAllowed => '你没有权限做这件事';

  @override
  String get errPriceChanged => '刚刚有批发商改了价钱，请再看一次总额';

  @override
  String get errCartHasProblems => '购物车里有问题，请先处理红色的部分';

  @override
  String get errCartEmpty => '购物车是空的';

  @override
  String get errUnlockCooldown => '现在还不能换掉已选的批发商';

  @override
  String get errTooManyWholesalers => '免费版选的批发商太多了';

  @override
  String get errWholesalerNotAvailable => '这家批发商现在不送你那区';

  @override
  String get errInvalidTransition => '订单状态已经变了，请刷新再看';

  @override
  String get errOrderNotDelivered => '货还没送到，送到后才能评价';

  @override
  String get errNoPreviousOrder => '你还没下过单';

  @override
  String get languagePageTitle => '请选择语言 · Choose language · Pilih bahasa';

  @override
  String get loginTitle => '用手机号登录';

  @override
  String get loginSubtitle => '我们会发一个验证码到你的手机';

  @override
  String get phoneLabel => '手机号码';

  @override
  String get phoneInvalid => '这不像手机号码，请再检查一次';

  @override
  String get sendCode => '发送验证码';

  @override
  String get otpTitle => '输入验证码';

  @override
  String otpSentTo(String phone) {
    return '验证码已经发到 $phone';
  }

  @override
  String get otpLogin => '登录';

  @override
  String get otpResend => '重新发送';

  @override
  String otpResendIn(int seconds) {
    return '$seconds 秒后可以重新发送';
  }

  @override
  String get changePhone => '换号码';

  @override
  String get registerTitle => '开你的店';

  @override
  String get shopNameQuestion => '你的店叫什么名字？';

  @override
  String get shopNameHint => '例如：阿明茶餐室';

  @override
  String get shopTypeQuestion => '你的店是做什么的？';

  @override
  String get shopTypeRestaurant => '餐馆';

  @override
  String get shopTypeDrinkStall => '饮料店';

  @override
  String get shopTypeGrocery => '杂货店';

  @override
  String get shopTypeOther => '其他';

  @override
  String get zoneQuestion => '你的店在哪一区？';

  @override
  String get addressQuestion => '店的地址（送货用）';

  @override
  String get addressHint => '例如：12, Jalan Molek 1/2, Taman Molek';

  @override
  String get registerFinish => '开始用';

  @override
  String get homeReorder => '跟上次一样';

  @override
  String homeReorderLast(String date, String total) {
    return '上次：$date，$total';
  }

  @override
  String get homeShop => '买东西';

  @override
  String get homeOrders => '我的订单';

  @override
  String homeActiveOrders(int count) {
    return '$count 张进行中';
  }

  @override
  String homeCart(int count) {
    return '购物车（$count 样）';
  }

  @override
  String trialBanner(int days) {
    return '免费试用还有 $days 天，全部价钱都看得到';
  }

  @override
  String freeBanner(int count) {
    return '免费版：可以选 $count 家批发商看价钱';
  }

  @override
  String get chooseWholesalers => '选批发商';

  @override
  String get settings => '设定';

  @override
  String get browseTitle => '买东西';

  @override
  String get browseByProduct => '看商品';

  @override
  String get browseByWholesaler => '看批发商';

  @override
  String get searchHint => '找东西，例如：杯';

  @override
  String get noResults => '找不到';

  @override
  String categoryItemCount(int count) {
    return '$count 样';
  }

  @override
  String sellerCount(int count) {
    return '$count 家有卖';
  }

  @override
  String cheapestPerUnit(String sen) {
    return '最便宜每个 $sen 仙';
  }

  @override
  String get compareTitle => '比价钱';

  @override
  String perUnit(String sen) {
    return '每个 $sen 仙';
  }

  @override
  String pricePerSellUnit(String price, String unit) {
    return '$price / $unit';
  }

  @override
  String packQty(String unit, int qty) {
    return '一$unit $qty 个';
  }

  @override
  String get priceLocked => '价钱未开放';

  @override
  String rating(String avg, int count) {
    return '$avg（$count 个评价）';
  }

  @override
  String get noRatings => '还没有评价';

  @override
  String leadTime(int days) {
    String _temp0 = intl.Intl.pluralLogic(days, locale: localeName, other: '$days 天送到', one: '明天送到', zero: '今天送到');
    return '$_temp0';
  }

  @override
  String minOrderQty(int qty, String unit) {
    return '最少买 $qty $unit';
  }

  @override
  String shippingFee(String fee) {
    return '运费 $fee';
  }

  @override
  String freeShippingOver(String amount) {
    return '满 $amount 免运费';
  }

  @override
  String minOrderAmount(String amount) {
    return '最低消费 $amount';
  }

  @override
  String get outOfStock => '缺货';

  @override
  String get lowStock => '快卖完';

  @override
  String get founding => '创始会员';

  @override
  String get addToCart => '放进购物车';

  @override
  String inCart(int qty) {
    return '购物车里有 $qty';
  }

  @override
  String get updateCart => '更新购物车';

  @override
  String get removeFromCart => '拿掉';

  @override
  String get addedToCart => '已经放进购物车';

  @override
  String get lockedHint => '免费版只看得到你选的批发商的价钱';

  @override
  String get chooseThisWholesaler => '把这家加进免费名单';

  @override
  String get freeSlotsFull => '免费名单满了，去「选批发商」换一家';

  @override
  String get unitCarton => '箱';

  @override
  String get unitPack => '包';

  @override
  String get unitBag => '袋';

  @override
  String get unitRoll => '卷';

  @override
  String get unitBundle => '扎';

  @override
  String get unitBox => '盒';

  @override
  String get unitPiece => '个';

  @override
  String get unitDozen => '打';

  @override
  String get unitKg => '公斤';

  @override
  String productCount(int count) {
    return '$count 样货';
  }

  @override
  String deliveryDays(String days) {
    return '送货日：$days';
  }

  @override
  String get weekdayShort1 => '一';

  @override
  String get weekdayShort2 => '二';

  @override
  String get weekdayShort3 => '三';

  @override
  String get weekdayShort4 => '四';

  @override
  String get weekdayShort5 => '五';

  @override
  String get weekdayShort6 => '六';

  @override
  String get weekdayShort7 => '日';

  @override
  String get paymentCod => '货到付款';

  @override
  String get paymentTransfer => '转账';

  @override
  String get paymentCredit => '月结';

  @override
  String get cartTitle => '购物车';

  @override
  String get cartEmpty => '购物车是空的';

  @override
  String get goodsSubtotal => '货价';

  @override
  String get shipping => '运费';

  @override
  String get freeShipping => '免运费';

  @override
  String get total => '总额';

  @override
  String shortOfFreeShipping(String amount) {
    return '再买 $amount 就免运费';
  }

  @override
  String shortOfMinOrder(String amount) {
    return '还差 $amount 才到最低消费';
  }

  @override
  String expectedDelivery(String date) {
    return '预计 $date 送到';
  }

  @override
  String get problemProductUnavailable => '这样货下架了，请拿掉';

  @override
  String get problemNotDelivering => '这家现在不送你那区';

  @override
  String get problemWholesalerLocked => '免费版看不到这家的价钱，不能下单';

  @override
  String get problemOutOfStock => '缺货了，请拿掉';

  @override
  String problemBelowMinQty(int qty) {
    return '最少要买 $qty';
  }

  @override
  String get goToConfirm => '下一步：确认订单';

  @override
  String get fixProblemsFirst => '请先处理红色的问题';

  @override
  String get confirmTitle => '确认订单';

  @override
  String ordersWillSplit(int count) {
    return '会分成 $count 张单，每家批发商自己送货';
  }

  @override
  String get noteLabel => '备注';

  @override
  String placeOrder(String total) {
    return '确认下单 $total';
  }

  @override
  String get priceChangedTitle => '价钱改了';

  @override
  String get reorderPriceChanges => '这几样改了价：';

  @override
  String get reorderSkipped => '这几样买不到了，已经拿掉：';

  @override
  String priceChangeLine(String name, String oldPrice, String newPrice) {
    return '$name：$oldPrice → $newPrice';
  }

  @override
  String get orderPlacedTitle => '下单成功！';

  @override
  String get orderPlacedBody => '批发商确认后会通知你';

  @override
  String get viewOrders => '看我的订单';

  @override
  String get backHome => '回首页';

  @override
  String get ordersTitle => '我的订单';

  @override
  String get noOrders => '还没有订单';

  @override
  String get statusPending => '待确认';

  @override
  String get statusConfirmed => '已确认';

  @override
  String get statusOutOfStock => '缺货';

  @override
  String get statusDelivering => '送货中';

  @override
  String get statusDelivered => '已送达';

  @override
  String get statusCancelled => '已取消';

  @override
  String itemCount(int count) {
    return '$count 样货';
  }

  @override
  String outOfStockCount(int count) {
    return '$count 样缺货';
  }

  @override
  String orderTitle(String orderNo) {
    return '订单 $orderNo';
  }

  @override
  String orderedAt(String date) {
    return '下单：$date';
  }

  @override
  String get callWholesaler => '打电话给批发商';

  @override
  String get markReceived => '收到了';

  @override
  String get markReceivedConfirm => '确定货已经收到了？';

  @override
  String get cancelOrder => '取消订单';

  @override
  String get cancelOrderConfirm => '确定要取消这张单？';

  @override
  String get cancelReasonHint => '原因（可以不填）';

  @override
  String cancelledReason(String reason) {
    return '取消原因：$reason';
  }

  @override
  String get writeReview => '给批发商评分';

  @override
  String get editReview => '改评价';

  @override
  String get yourReview => '你的评价';

  @override
  String get itemOutOfStockLabel => '缺货（不算钱）';

  @override
  String paymentTerms(String terms) {
    return '付款方式：$terms';
  }

  @override
  String get reviewTitle => '评分';

  @override
  String get reviewQuestion => '这家批发商怎么样？';

  @override
  String get tagOnTime => '准时';

  @override
  String get tagGoodQuality => '货好';

  @override
  String get tagWellPacked => '包装好';

  @override
  String get tagGoodPrice => '价钱好';

  @override
  String get tagFriendly => '态度好';

  @override
  String get tagLate => '迟到';

  @override
  String get tagWrongItems => '送错货';

  @override
  String get tagDamaged => '有破损';

  @override
  String get tagMissingItems => '少了货';

  @override
  String get reviewCommentHint => '想说的话（可以不填）';

  @override
  String get submitReview => '送出';

  @override
  String get reviewThanks => '谢谢你的评价！';

  @override
  String get freeWholesalersTitle => '免费看价钱的批发商';

  @override
  String freeWholesalersBody(int count) {
    return '免费版可以选 $count 家批发商，完整看到他们的价钱，也可以向他们下单';
  }

  @override
  String freeWholesalersCooldown(String date) {
    return '要换掉已选的批发商，要等到 $date';
  }

  @override
  String selectedCount(int selected, int max) {
    return '已选 $selected/$max';
  }

  @override
  String get fullAccessNoNeed => '你现在全部价钱都看得到，不用选';

  @override
  String get saved => '保存好了';

  @override
  String get settingsTitle => '设定';

  @override
  String get language => '语言';

  @override
  String get myShop => '我的店';

  @override
  String get subscription => '订阅';

  @override
  String subTrial(String date) {
    return '免费试用到 $date';
  }

  @override
  String subActive(String date) {
    return '已订阅，下次续费 $date';
  }

  @override
  String subPastDue(String date) {
    return '订阅到期了，$date 前续费可以保留原价';
  }

  @override
  String get subFree => '免费版';

  @override
  String lockedPrice(String price) {
    return '你的月费锁定 $price，一直续费就不会涨';
  }

  @override
  String get subscribeComingSoon => '付费订阅很快推出';

  @override
  String get logout => '登出';

  @override
  String get logoutConfirm => '确定要登出？';

  @override
  String get sellerComingSoon => '批发商的功能正在做，很快就可以用';

  @override
  String get sellerPending => '你的批发商资料正在等客服审核';

  @override
  String get adminUseWeb => '客服请用网页后台';

  @override
  String get pushChannelName => '订单通知';

  @override
  String get pushChannelDescription => '新订单、订单状态和每天的送货总结';

  @override
  String get pushAskTitle => '打开通知？';

  @override
  String get pushAskSellerBody => '有新订单时手机会响，不会漏单。';

  @override
  String get pushAskBuyerBody => '批发商确认、缺货或出发送货时，马上通知你。';

  @override
  String get pushAskAllow => '打开通知';

  @override
  String get pushAskLater => '以后再说';

  @override
  String get pushDenied => '通知没有打开。想打开的话，到手机的「设定」→「通知」。';

  @override
  String get sellerErrUnsupportedFile => '这种文件看不懂。请拍照，或选 Excel、PDF、CSV 文件。';

  @override
  String get sellerErrFileTooLarge => '文件太大了（最多 10 MB）';

  @override
  String get sellerErrAiFailed => 'AI 读不懂这份价目表。请拍清楚一点再试一次。';

  @override
  String get sellerErrImportTimeout => 'AI 还没读完。请过几分钟再回来看。';

  @override
  String get sellerErrImportDone => '这份价目表已经处理过了';

  @override
  String sellerErrRowIncomplete(int row) {
    return '第 $row 行还缺名字、单位、包装数量或价钱';
  }

  @override
  String sellerErrRowInvalidProduct(int row) {
    return '第 $row 行对到的商品不对，请重新选';
  }

  @override
  String sellerErrDuplicateProduct(int row) {
    return '第 $row 行跟另一行改同一样商品，请改掉其中一行';
  }

  @override
  String get sellerErrItemNotInOrder => '这样东西不在这张订单里，请重新打开订单';

  @override
  String get sellerErrNotFound => '找不到，可能已经被删掉了';

  @override
  String sellerHomeNewOrders(int count) {
    return '新订单（$count）';
  }

  @override
  String get sellerNoNewOrders => '没有新订单';

  @override
  String sellerOldestWaiting(String duration) {
    return '最久的一张等了 $duration';
  }

  @override
  String sellerWaiting(String duration) {
    return '等了 $duration';
  }

  @override
  String sellerMinutes(int count) {
    return '$count 分钟';
  }

  @override
  String sellerHours(int count) {
    return '$count 小时';
  }

  @override
  String sellerDays(int count) {
    return '$count 天';
  }

  @override
  String sellerHomeToday(int count) {
    return '今天要送（$count）';
  }

  @override
  String sellerTodayTotal(String total) {
    return '总额 $total';
  }

  @override
  String get sellerNothingToday => '今天没有要送的单';

  @override
  String get sellerHomeProducts => '商品和价钱';

  @override
  String sellerProductsActive(int count) {
    return '上架 $count 样';
  }

  @override
  String sellerProductsOutOfStock(int count) {
    return '$count 样缺货';
  }

  @override
  String sellerProductsLowStock(int count) {
    return '$count 样快卖完';
  }

  @override
  String sellerProductsDraft(int count) {
    return '$count 样草稿';
  }

  @override
  String get sellerHomeImport => '上传价目表';

  @override
  String get sellerImportNone => '拍照或选 Excel，AI 帮你建商品';

  @override
  String get sellerImportProcessing => 'AI 正在读你的价目表…';

  @override
  String get sellerImportReview => 'AI 读好了，去确认上架';

  @override
  String get sellerImportFailed => '上次的读不到，请再上传一次';

  @override
  String sellerImportApplied(String date) {
    return '$date 上架了';
  }

  @override
  String get sellerPendingBanner => '客服正在审核你的资料。审核好之前买家还看不到你，你可以先放商品和价钱。';

  @override
  String get sellerSuspendedBanner => '你的账号暂停了，买家现在看不到你。请联系客服。';

  @override
  String get sellerOrdersTitle => '订单';

  @override
  String get sellerTabPending => '新订单';

  @override
  String get sellerTabToday => '今天要送';

  @override
  String get sellerTabAll => '全部';

  @override
  String sellerTabWithCount(String label, int count) {
    return '$label（$count）';
  }

  @override
  String sellerTodayCount(int count, String total) {
    return '$count 张单，总额 $total';
  }

  @override
  String get sellerOpenSummary => '送货单（拣货、打印）';

  @override
  String sellerDeliverOn(String date) {
    return '送货：$date';
  }

  @override
  String sellerBuyerNote(String note) {
    return '买家备注：$note';
  }

  @override
  String get sellerCall => '打电话';

  @override
  String get sellerWhatsapp => 'WhatsApp';

  @override
  String sellerWhatsappHello(String orderNo) {
    return '你好，关于你的订单 $orderNo：';
  }

  @override
  String get sellerCannotOpen => '打不开，请检查手机有没有装这个 App';

  @override
  String sellerContact(String name) {
    return '联络人：$name';
  }

  @override
  String get sellerConfirm => '确认';

  @override
  String get sellerOutOfStock => '缺货';

  @override
  String get sellerChecklistTitle => '哪几样缺货？';

  @override
  String get sellerChecklistHint => '缺货的勾起来，那几样不算钱。全部都有货就直接按确认。';

  @override
  String get sellerConfirmAllInStock => '全部有货，确认';

  @override
  String sellerConfirmWithOos(int count) {
    return '确认（$count 样缺货）';
  }

  @override
  String get sellerConfirmAllOos => '全部都缺货';

  @override
  String get sellerOosConfirmTitle => '整张单都缺货？';

  @override
  String get sellerOosConfirmBody => '买家会收到通知，这张单不会送。';

  @override
  String get sellerOosConfirmButton => '整张单缺货';

  @override
  String get sellerConfirmedMsg => '已确认，买家会收到通知';

  @override
  String get sellerOosMsg => '已标缺货，买家会收到通知';

  @override
  String get sellerStartDelivery => '出发送货';

  @override
  String get sellerMarkDelivered => '已送达';

  @override
  String get sellerDeliveredConfirm => '确定货已经送到了？';

  @override
  String get sellerDeliveringMsg => '已出发，买家会收到通知';

  @override
  String get sellerDeliveredMsg => '送到了，谢谢！';

  @override
  String get sellerMyBusiness => '我的公司';

  @override
  String get sellerNotifyTitle => '新订单怎么通知你？';

  @override
  String get sellerNotifyAuto => '自动（建议）';

  @override
  String get sellerNotifyAutoHint => '手机有装 App 就用推送，没有就用 WhatsApp';

  @override
  String get sellerNotifyPush => 'App 推送';

  @override
  String get sellerNotifyWhatsapp => 'WhatsApp';

  @override
  String sellerNotifyWhatsappTo(String phone) {
    return '发到 $phone';
  }

  @override
  String get sellerNotifyNoWhatsapp => '还没有 WhatsApp 号码，客服可以帮你加';

  @override
  String get sellerWhatsappOptIn => '同意用 WhatsApp 收订单';

  @override
  String get sellerWhatsappOptInHint => '关掉的话，我们不会发 WhatsApp 给你';

  @override
  String get sellerNotifyOwnerOnly => '只有老板可以改。客服也可以帮你改。';

  @override
  String get pushSettingsTitle => '这部手机的通知';

  @override
  String get pushStatusOn => '已经打开，有新订单手机会响';

  @override
  String get pushStatusOff => '通知还没打开';

  @override
  String get pushNotSupported => '这部手机收不到 App 推送，可以改用 WhatsApp 收订单';

  @override
  String get sellerSummaryTitle => '送货单';

  @override
  String sellerSummaryHeading(String date) {
    return '送货单 $date';
  }

  @override
  String get sellerSummaryPrevDay => '前一天';

  @override
  String get sellerSummaryNextDay => '后一天';

  @override
  String sellerSummaryPending(int count) {
    return '还有 $count 张没确认';
  }

  @override
  String get sellerSummaryGoConfirm => '去确认';

  @override
  String get sellerSummaryPicking => '拣货单';

  @override
  String get sellerSummaryPickingHint => '全部单加起来，缺货的不算';

  @override
  String sellerSummaryQty(int qty, String unit) {
    return '$qty $unit';
  }

  @override
  String get sellerSummaryEmpty => '这天没有要送的单';

  @override
  String get sellerSummaryOrders => '每张单（按区、再按店）';

  @override
  String get sellerSummaryOtherArea => '其他地区';

  @override
  String get sellerSummaryPrint => '打印';

  @override
  String get sellerSummaryShare => '分享给送货员';

  @override
  String sellerSummaryPhone(String phone) {
    return '电话：$phone';
  }

  @override
  String sellerSummaryAddress(String address) {
    return '地址：$address';
  }

  @override
  String get sellerSummaryOosMark => '（缺货）';

  @override
  String get sellerSummarySignature => '收货人签名：';

  @override
  String sellerSummaryPage(int page, int total) {
    return '第 $page / $total 页';
  }

  @override
  String get sellerSummaryColItem => '商品';

  @override
  String get sellerSummaryColQty => '数量';

  @override
  String get sellerSummaryColPack => '包装';

  @override
  String get sellerSummaryPrintFailed => '打印不了，请再试一次';

  @override
  String get sellerSummaryShareFailed => '分享不了，请再试一次';

  @override
  String get sellerProductsSearch => '找商品';

  @override
  String get sellerFilterAll => '全部';

  @override
  String get sellerFilterOutOfStock => '缺货';

  @override
  String get sellerFilterDraft => '草稿';

  @override
  String get sellerStockIn => '有货';

  @override
  String get sellerStockLow => '快卖完';

  @override
  String get sellerStockOut => '缺货';

  @override
  String get sellerStatusDraft => '草稿';

  @override
  String get sellerStatusArchived => '已下架';

  @override
  String get sellerProductsEmpty => '还没有商品。按「新增商品」一样一样加，或者上传价目表让 AI 帮你建。';

  @override
  String get sellerProductsNoMatch => '找不到符合的商品';

  @override
  String get sellerAddProduct => '新增商品';

  @override
  String get sellerEditProduct => '改商品';

  @override
  String get sellerFieldName => '商品名字';

  @override
  String get sellerFieldNameHint => '例如：16安士 PP杯 95口径';

  @override
  String get sellerFieldUnit => '用什么单位卖？';

  @override
  String sellerFieldPackQty(String unit) {
    return '一$unit有几个？';
  }

  @override
  String sellerFieldPrice(String unit) {
    return '一$unit多少钱？';
  }

  @override
  String get sellerFieldPriceHint => '例如 12.50';

  @override
  String sellerFieldMinQty(String unit) {
    return '最少要买几$unit？';
  }

  @override
  String get sellerFieldStock => '还有货吗？';

  @override
  String get sellerFieldStatus => '买家看得到吗？';

  @override
  String get sellerOnSale => '上架';

  @override
  String get sellerOffSale => '下架';

  @override
  String get sellerDraftHint => '这是草稿，买家还看不到。选「上架」再保存。';

  @override
  String get sellerOffSaleHint => '下架了买家就看不到，以后可以再上架';

  @override
  String get sellerErrName => '请写商品名字';

  @override
  String get sellerErrPrice => '请写价钱，例如 12.50';

  @override
  String get sellerErrPackQty => '最少 1 个';

  @override
  String get sellerErrForm => '还有资料没填好，请看红色的地方';

  @override
  String get sellerPhoto => '照片（可以不放）';

  @override
  String get sellerPhotoTake => '拍照';

  @override
  String get sellerPhotoPick => '选照片';

  @override
  String get sellerPhotoRemove => '拿掉照片';

  @override
  String get sellerErrPhotoFile => '照片只收 JPG、PNG、WebP，最多 5 MB';

  @override
  String get sellerErrNoPermission => '请到手机的「设定」，允许这个 App 用相机和照片';

  @override
  String get sellerImportIntro => '拍价目表的照片，或选 Excel、PDF 文件。AI 会读成商品，你检查好了才上架。';

  @override
  String get sellerImportCamera => '拍照';

  @override
  String get sellerImportCameraHint => '对着纸本价目表拍，拍清楚一点';

  @override
  String get sellerImportGallery => '选照片';

  @override
  String get sellerImportGalleryHint => '手机里的照片或截图';

  @override
  String get sellerImportFile => '选文件（Excel、PDF）';

  @override
  String get sellerImportFileHint => 'Excel、PDF 或 CSV，最多 10 MB';

  @override
  String get sellerImportUploading => '正在上传…';

  @override
  String get sellerImportUploaded => '已经上传';

  @override
  String get sellerImportWaitHint => '通常要 1 到 3 分钟。你可以先离开这一页，读好了首页会告诉你。';

  @override
  String get sellerImportStillReading => '还在读，价目表长的话要久一点…';

  @override
  String get sellerImportFailedTitle => 'AI 读不到这份价目表';

  @override
  String get sellerImportRetry => '再上传一次';

  @override
  String get sellerBackHome => '回首页';

  @override
  String get sellerErrHeic => '这是 iPhone 的 HEIC 照片，AI 看不懂。请按「选照片」再选一次这张，App 会自动转成 JPG。';

  @override
  String get sellerImportErrRefused => 'AI 不肯读这份文件。请确认是价目表，再试一次。';

  @override
  String get sellerImportErrTruncated => '价目表太长，AI 读不完。请分成几张照片或几个文件，一份一份上传。';

  @override
  String get sellerReviewTitle => '检查价目表';

  @override
  String sellerReviewSummary(int total, int create, int update, int skip) {
    return '共 $total 行：新增 $create、更新 $update、跳过 $skip';
  }

  @override
  String sellerReviewUnsure(int count) {
    return '有 $count 行 AI 不太肯定，请检查黄色的';
  }

  @override
  String get sellerReviewHint => '每一行选「新增」「更新」或「跳过」。不对的按「改」。';

  @override
  String sellerReviewRow(int row) {
    return '第 $row 行';
  }

  @override
  String get sellerReviewCheck => '请检查';

  @override
  String get sellerReviewNoName => '（没有名字）';

  @override
  String get sellerReviewNoPrice => '没有价钱';

  @override
  String sellerReviewRaw(String text) {
    return '原文：$text';
  }

  @override
  String sellerReviewMatched(String name) {
    return '会更新：$name';
  }

  @override
  String sellerReviewPriceNow(String price) {
    return '现在 $price';
  }

  @override
  String get sellerReviewNoMatch => '你的商品里没有一样的，会新增。要改旧商品的价钱，按「更新」选是哪一样。';

  @override
  String get sellerReviewNoRows => 'AI 在这份价目表里找不到商品';

  @override
  String get sellerActionCreate => '新增';

  @override
  String get sellerActionUpdate => '更新';

  @override
  String get sellerActionSkip => '跳过';

  @override
  String sellerReviewMissing(String fields) {
    return '还缺：$fields';
  }

  @override
  String get sellerMissingName => '名字';

  @override
  String get sellerMissingUnit => '单位';

  @override
  String get sellerMissingPack => '包装数量';

  @override
  String get sellerMissingPrice => '价钱';

  @override
  String get sellerMissingMatch => '要更新哪样商品';

  @override
  String get sellerReviewEdit => '改';

  @override
  String sellerReviewEditTitle(int row) {
    return '改第 $row 行';
  }

  @override
  String sellerApply(int count) {
    return '确认上架（$count 样）';
  }

  @override
  String sellerApplyDone(int created, int updated) {
    return '上架好了：新增 $created 样，更新 $updated 样';
  }

  @override
  String get sellerReviewApplied => '这份价目表已经上架了';

  @override
  String get sellerReviewGoProducts => '去看商品';

  @override
  String get sellerReviewWait => '等 AI 读完';

  @override
  String get sellerImportUploadOther => '上传另一份';

  @override
  String get sellerImportCheckFailed => '查不到这份价目表读得怎样';

  @override
  String get sellerImportRecovered => '刚才选的价目表找回来了，正在上传';

  @override
  String get sellerImportErrService => 'AI 服务暂时有问题。请过几分钟再上传一次。';

  @override
  String get sellerImportErrTimeout => 'AI 读太久还没读完。价目表很长的话，请分成几份上传；不长的话，请过几分钟再试。';

  @override
  String get sellerErrPhotoTooLarge => '照片太大了（最多 7 MB）。请用「拍照」重新拍，或选小一点的照片。';

  @override
  String get sellerErrLoginExpired => '登录过期了。请到「设定」登出，再登录一次。';

  @override
  String get sellerReviewChooseProduct => '要更新哪一样商品？';

  @override
  String get sellerReviewChangeProduct => '换一样商品';

  @override
  String get sellerReviewClearMatch => '都不是（当新商品）';

  @override
  String sellerReviewUsedByRow(int row) {
    return '第 $row 行已经对到这样';
  }

  @override
  String sellerReviewWillRelist(String status) {
    return '现在是「$status」，确认后会上架给买家看';
  }

  @override
  String sellerReviewPackChange(String before, String after) {
    return '包装会改：$before → $after';
  }

  @override
  String sellerUnitPlural(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'carton': '箱',
      'pack': '包',
      'bag': '袋',
      'roll': '卷',
      'bundle': '扎',
      'box': '盒',
      'dozen': '打',
      'kg': '公斤',
      'other': '个',
    });
    return '$_temp0';
  }

  @override
  String sellerErrTooManyImports(int minutes) {
    return '刚才上传太多份了。请等 $minutes 分钟再上传下一份。';
  }

  @override
  String get sellerErrSuspended => '你的账号暂停了，现在不能上传价目表。请联系客服。';

  @override
  String get sellerErrQuotaUnavailable => '系统现在太忙，这份还没开始读。请过几分钟再上传一次。';

  @override
  String get sellerImportErrNoProductsFile => 'AI 在这个文件里找不到商品名字和价钱。请看看是不是价目表（要有商品名字和价钱），再上传一次。';

  @override
  String get sellerReviewProductUnknown => '读不到会更新哪一样商品。请往下拉再读一次。';

  @override
  String sellerReviewIncomplete(int count) {
    return '还有 $count 行没填好（红色的）。请填好，或选「跳过」。';
  }

  @override
  String get voiceHold => '按住说话下单';

  @override
  String get voiceHoldHint => '按住按钮，说要买什么（华语、广东话、福建话、马来文、英文都可以），说完放开';

  @override
  String voiceRecording(int seconds) {
    return '正在录音 $seconds 秒…放开就送出';
  }

  @override
  String get voiceListening => 'AI 正在听…';

  @override
  String get voiceTooShort => '太短了。请按住按钮再说一次';

  @override
  String get voiceNoPermission => '要允许使用麦克风，才能语音下单';

  @override
  String get voiceDraftTitle => '确认语音订单';

  @override
  String get voiceHeard => '我听到的：';

  @override
  String voiceYouSaid(String said) {
    return '你说：「$said」';
  }

  @override
  String get voiceUnsure => 'AI 不太确定，请看一下对不对';

  @override
  String get voiceUnmatched => '这些没对上商品：';

  @override
  String get voiceFind => '找商品';

  @override
  String get voiceSwap => '换一样';

  @override
  String get voiceRemove => '删掉';

  @override
  String get voiceAddItem => '加一样';

  @override
  String get voiceNoItems => '还没有商品。按「加一样」，或回去再说一次。';

  @override
  String voiceSubmit(String total) {
    return '确认下单 $total';
  }

  @override
  String get voiceDiscard => '不要了';

  @override
  String get voiceDiscardConfirm => '不要这张语音订单？';

  @override
  String get voiceDiscarded => '已经不要了';

  @override
  String get voiceDone => '这张已经下单了';

  @override
  String get voiceRejected => '这张已经不要了';

  @override
  String voicePendingDrafts(int count) {
    return '你有 $count 张语音订单还没确认';
  }

  @override
  String get voicePickTitle => '选商品';

  @override
  String get voiceSearch => '找商品名字';

  @override
  String get voicePickEmpty => '找不到。换个名字试试';

  @override
  String voiceErrTooMany(int minutes) {
    return '刚才说太多次了。请等 $minutes 分钟再试';
  }

  @override
  String get voiceErrNoSpeech => '听不到声音。请靠近手机再说一次';

  @override
  String get voiceErrTooLong => '太长了，请一次说一分钟以内';

  @override
  String get voiceErrUnavailable => '语音下单现在不能用，请用一般方式下单';

  @override
  String get voiceErrNotUnderstood => 'AI 听不懂。请再说一次，或用一般方式下单';

  @override
  String get voiceErrRecordAgain => '录音有问题，请再录一次';

  @override
  String get voiceErrNoProducts => '现在还没有可以下单的商品';

  @override
  String get voiceErrNotPending => '这张语音订单已经处理过了';

  @override
  String get voiceErrNotFound => '找不到这张语音订单';

  @override
  String get voiceErrInvalidProduct => '这样商品现在不能下单，请换一样';

  @override
  String get subDetails => '看订阅和付款记录';

  @override
  String billTrial(int days) {
    return '免费试用中，还有 $days 天';
  }

  @override
  String get billActive => '已订阅，全部价钱都看得到';

  @override
  String get billPastDue => '订阅到期了';

  @override
  String billUntil(String date, int days) {
    return '用到 $date（还有 $days 天）';
  }

  @override
  String billGraceUntil(String date) {
    return '$date 前续费可以保留原价';
  }

  @override
  String billCurrentPrice(String price) {
    return '现在的月费 $price';
  }

  @override
  String get payChooseMonths => '付几个月？';

  @override
  String payMonths(int n) {
    return '$n 个月';
  }

  @override
  String get payTotal => '总共';

  @override
  String payButton(String amount) {
    return '付款 $amount';
  }

  @override
  String get payMethodsNote => '可以用 FPX 网银、DuitNow、Touch \'n Go、GrabPay、ShopeePay、Boost';

  @override
  String get payCheck => '我付好了，看一下';

  @override
  String get payOpenFailed => '打不开付款页，请再试一次';

  @override
  String payDone(String amount) {
    return '收到付款 $amount，谢谢！';
  }

  @override
  String get payNotYet => '还没收到付款。付好了的话，等一下再看';

  @override
  String get payHistory => '付过的';

  @override
  String get payMethodFpx => 'FPX 网银';

  @override
  String get payMethodDuitnow => 'DuitNow';

  @override
  String get payMethodEwallet => '电子钱包';

  @override
  String get payMethodCard => '银行卡';

  @override
  String get payMethodOther => '其他';

  @override
  String get payErrNotReady => '网上付款还没开通，请联络客服';

  @override
  String get payErrNothingDue => '这一项已经付过了';

  @override
  String get payErrFoundingFull => '创始会员名额满了';

  @override
  String get payErrTooMany => '按太多次了，请等一下再试';

  @override
  String get payErrGateway => '付款系统暂时不能用，请等一下再试';

  @override
  String get sellerBillingTitle => '收费和账单';

  @override
  String get sellerBillingHint => '佣金账单、创始会员上架费';

  @override
  String sellerBillingOutstanding(String amount) {
    return '还有 $amount 佣金没付';
  }

  @override
  String sellerCommissionRate(String rate) {
    return '你的佣金：每张单 $rate';
  }

  @override
  String get sellerCommissionRule => '只算已送达的货价，不算运费；缺货和取消的不算。每个月 1 号收到上个月的账单。';

  @override
  String get sellerThisMonthOrders => '已送达的单';

  @override
  String get sellerThisMonthGoods => '货价（不含运费）';

  @override
  String get sellerThisMonthCommission => '这个月到现在的佣金';

  @override
  String get sellerInvoices => '每月账单';

  @override
  String get sellerNoInvoices => '还没有账单';

  @override
  String get listingFeeTitle => '创始会员上架费';

  @override
  String get listingFeePaid => '已付，谢谢！';

  @override
  String listingFeePaidNo(int no) {
    return '创始会员第 $no 号，上架费已付';
  }

  @override
  String listingFeeDue(String fee, int no) {
    return '你是创始会员第 $no 号，上架费 $fee（一次）';
  }

  @override
  String listingFeeJoin(String fee, int seats) {
    return '付 $fee（一次）成为创始会员，佣金比较低。还有 $seats 个名额';
  }

  @override
  String get listingFeeFull => '创始会员名额满了';

  @override
  String get invoiceTitle => '佣金账单';

  @override
  String get invoicePdf => '印 / 存 PDF';

  @override
  String get invoiceDraft => '草稿';

  @override
  String get invoiceIssued => '待付款';

  @override
  String get invoiceOverdue => '逾期';

  @override
  String get invoicePaid => '已付';

  @override
  String get invoiceVoid => '作废';

  @override
  String invoiceDue(String date) {
    return '$date 前付';
  }

  @override
  String invoicePaidOn(String date) {
    return '$date 付了';
  }

  @override
  String get invoiceCommission => '佣金';

  @override
  String get invoiceLines => '每张单';

  @override
  String invoiceLineText(String goods, String rate) {
    return '货价 $goods x $rate';
  }

  @override
  String get invoiceColOrder => '订单';

  @override
  String get invoiceColShop => '店';

  @override
  String get invoiceColGoods => '货价';

  @override
  String get invoiceColRate => '比例';

  @override
  String get sellerOrdersLoadMore => '再看更早的订单';

  @override
  String sellerShopWhatsapp(String phone) {
    return 'WhatsApp：$phone';
  }

  @override
  String get sellerReviewAppliedRows => '这一份已经上架了，下面的内容不能再改。要改价钱请到「商品和价钱」。';

  @override
  String get plErrEmptyFile => '这个文件是空的（0 KB），里面什么都没有。请重新存一次再上传，或直接拍照。';

  @override
  String get plErrFileNotFound => '上传的文件不见了，AI 拿不到。请再上传一次。';

  @override
  String get plErrInvalidFilePath => '文件存放的位置不对，系统读不到。请重新上传；还是不行请联系客服。';

  @override
  String get plErrDownloadFailed => '系统暂时拿不到你上传的文件。请过几分钟再上传一次。';

  @override
  String get plErrSpreadsheetUnreadable => '这个 Excel 文件打不开（可能坏了或设了密码）。请在电脑上打开，另存成 .xlsx 再上传，或拍照上传。';

  @override
  String get plErrEmptySpreadsheet => '这个表格里面没有资料。请确认选对了文件、价目表有写在表格里，再上传。';

  @override
  String get plErrTooManyRows => '这个表格太长了（最多大约 1200 样商品）。请分成几个文件，一份一份上传。';

  @override
  String get plErrAiInvalidOutput => 'AI 读出来的结果乱掉了。请再上传一次；照片的话请拍正、拍清楚一点。';

  @override
  String get plErrNoProductsPhoto => 'AI 在照片里找不到商品名字和价钱。请把整张价目表拍清楚（不要反光、不要太远），再试一次。';

  @override
  String get plErrAiBusy => '现在很多人在用 AI，排不到。请等 5 分钟再上传一次。';

  @override
  String get plErrAiUnavailable => 'AI 服务暂时停了。请过半小时再上传；急的话可以先在「商品和价钱」自己加。';

  @override
  String get plErrAiFailed => 'AI 读的时候出错了，这份没读完。请再上传一次。';

  @override
  String get plErrAiAuthFailed => 'AI 服务的设定出了问题（不是你的错）。请联系客服，我们修好后再上传。';

  @override
  String get plErrAiRequestRejected => 'AI 不收这份文件（可能页数太多或格式特别）。请拍照上传，或另存成 PDF 再试。';

  @override
  String get plErrAiNotConfigured => '价目表 AI 还没开放。请先在「商品和价钱」自己加，或请客服帮你加。';

  @override
  String get plErrDbError => '系统存资料的时候出错了。请过几分钟再上传一次。';

  @override
  String get plErrInternal => '系统出错了，这份没读到。请再上传一次；一直这样请联系客服。';

  @override
  String get plErrStartFailed => '这份价目表没有开始读（叫不到 AI）。请再上传一次。';

  @override
  String get plErrNetwork => '上传的时候网络断了，AI 没开始读。请检查网络，再上传一次。';

  @override
  String get plErrInvalidImportId => '这份价目表的编号不对。请回到首页，重新上传。';

  @override
  String get plErrImportNotFound => '找不到这份价目表（可能已经删掉了）。请重新上传。';

  @override
  String get plErrImportNotProcessing => '这份价目表已经读过了。请回首页看结果，或上传新的一份。';

  @override
  String get plErrConfigMissing => '价目表功能的设定还没弄好（不是你的错）。请联系客服。';

  @override
  String get plErrMethodNotAllowed => 'App 版本太旧了。请更新 App 再上传。';

  @override
  String get companySectionTitle => '我的公司';

  @override
  String companyMemberOf(String roles) {
    return '你是这家公司的成员：$roles';
  }

  @override
  String get companyComingSoon => '审批和申请在「公司采购」里；收货下一版推出。';

  @override
  String get companyPlanManaged => '方案由贵公司管理';

  @override
  String get companySuspended => '公司已停权';

  @override
  String get companyRoleAdmin => '管理员';

  @override
  String get companyRoleApprover => '审批';

  @override
  String get companyRoleFinance => '财务';

  @override
  String get companyRoleRequester => '申请人';

  @override
  String get navHome => '首页';

  @override
  String get navBrowse => '分类';

  @override
  String get navCart => '购物车';

  @override
  String get navOrders => '订单';

  @override
  String get navMe => '我的';

  @override
  String get homeFrequent => '常买的商品';

  @override
  String get homeRecentOrders => '最近的订单';

  @override
  String get seeAll => '全部';

  @override
  String lastOrdered(int qty, String unit) {
    return '上次 $qty $unit';
  }

  @override
  String get colItem => '商品';

  @override
  String get colQty => '数量';

  @override
  String get colAmount => '金额';

  @override
  String get cheapestTag => '最便宜';

  @override
  String get addShort => '加入';

  @override
  String get companyProcurement => '公司采购';

  @override
  String get companyOpenProcurement => '打开公司采购（审批、申请）';

  @override
  String companyPendingCount(int count) {
    return '$count 张申请单等你审批';
  }

  @override
  String get companyApprovals => '等我审批';

  @override
  String get companyApprovalsEmpty => '现在没有要你批的申请单';

  @override
  String get companyMyRequisitions => '我的申请单';

  @override
  String companyMyRequisitionsOf(String name) {
    return '我的申请单（$name）';
  }

  @override
  String get companyMyRequisitionsEmpty => '还没有申请单';

  @override
  String get companyNewRequisition => '开新申请';

  @override
  String get companyNewRequisitionHint => '选商品 → 加入申请单 → 送出审批';

  @override
  String get companyPickSite => '送到哪个分店？';

  @override
  String get companyRequisition => '申请单';

  @override
  String companyFlagsHigh(int count) {
    return '$count 个要留意';
  }

  @override
  String get companyReqDraft => '草稿';

  @override
  String get companyReqPending => '等审批';

  @override
  String get companyReqReturned => '退回修改';

  @override
  String get companyReqRejected => '不批';

  @override
  String get companyReqApproved => '已批准';

  @override
  String get companyReqPartiallyOrdered => '部分已下单';

  @override
  String get companyReqOrdered => '已下单';

  @override
  String get companyReqClosed => '已完成';

  @override
  String get companyReqCancelled => '已取消';

  @override
  String get companySevHigh => '要留意';

  @override
  String get companySevMedium => '看一下';

  @override
  String get companySevLow => '提示';

  @override
  String get companyAssistant => '审批助手';

  @override
  String get companyAssistantHint => '系统照固定规则查到的。批不批由你决定。';

  @override
  String get companyNoFlags => '没有发现要留意的地方';

  @override
  String get companyFlagSplit => '可能拆单';

  @override
  String companyFlagSplitBody(int count, String combined, String limit) {
    return '72 小时内还有 $count 张相关的申请单，加起来 $combined，超过审批限额 $limit。';
  }

  @override
  String get companyFlagOverBudget => '超预算';

  @override
  String companyFlagOverBudgetBody(String amount, String over) {
    return '这个月预算 $amount，批了这张会超 $over。';
  }

  @override
  String get companyFlagAboveBenchmark => '价钱比市价高';

  @override
  String companyFlagAboveBenchmarkBody(String price, String median, String pct) {
    return '每个 $price 仙，市价 $median 仙，高 $pct%。';
  }

  @override
  String get companyFlagAboveLastPaid => '比上次买的贵';

  @override
  String companyFlagAboveLastPaidBody(String price, String last, String pct) {
    return '每个 $price 仙，上次 $last 仙，高 $pct%。';
  }

  @override
  String get companyFlagCheaper => '别家更便宜';

  @override
  String companyFlagCheaperBody(String supplier, String best, String pct) {
    return '$supplier 每个 $best 仙，便宜 $pct%。';
  }

  @override
  String get companyFlagUnusualQty => '数量比平常多';

  @override
  String companyFlagUnusualQtyBody(int qty, int median) {
    return '这次 $qty 个，平常 $median 个。';
  }

  @override
  String get companyFlagNewSupplier => '新的批发商';

  @override
  String companyFlagNewSupplierBody(String supplier) {
    return '公司没跟 $supplier 买过。';
  }

  @override
  String get companyFlagFreeText => '有没价钱的行';

  @override
  String companyFlagFreeTextBody(int count) {
    return '$count 行没有价钱，要先询价。';
  }

  @override
  String companyAiSuggests(String what) {
    return 'AI 建议：$what';
  }

  @override
  String get companyAiApprove => '可以批';

  @override
  String get companyAiReview => '再看一下';

  @override
  String get companyAiReject => '不要批';

  @override
  String get companyAiYouDecide => '只是建议，最后由你决定';

  @override
  String get companyAiWriting => 'AI 在写说明……';

  @override
  String get companyAiUnavailable => '现在没有 AI 说明（上面的警告照样可以看）';

  @override
  String get companyProbUnavailable => '商品下架了';

  @override
  String get companyProbNotDelivering => '不送这个分店';

  @override
  String get companyProbLocked => '看不到价钱';

  @override
  String get companyProbOutOfStock => '缺货';

  @override
  String get companyProbMinQty => '不到起订量';

  @override
  String get companyProbMinOrder => '不到最低消费';

  @override
  String get companyProbOther => '有问题';

  @override
  String get companyAdd => '加入申请单';

  @override
  String get companyAdded => '加入申请单了';

  @override
  String get companyBrowseEmpty => '找不到商品';

  @override
  String get companyPriceHidden => '看不到价钱';

  @override
  String companyMinQty(int qty, String unit) {
    return '最少 $qty $unit';
  }

  @override
  String companyOpenDraft(int count) {
    return '看申请单（加了 $count 样）';
  }

  @override
  String get companyApprove => '批准';

  @override
  String get companyReturn => '退回';

  @override
  String get companyReject => '不批';

  @override
  String companyApproveTitle(String amount) {
    return '批准这张 $amount 的申请单？';
  }

  @override
  String get companyApproveHighWarning => '这张单有「要留意」的警告，请先看过上面的审批助手。';

  @override
  String get companyApproved => '批准了';

  @override
  String get companyReturnTitle => '退回给申请人修改？';

  @override
  String get companyRejectTitle => '不批这张申请单？';

  @override
  String get companyReturnHelp => '申请人改好可以再送出。';

  @override
  String get companyRejectHelp => '这张单就结束了。';

  @override
  String get companyReason => '原因';

  @override
  String get companyReasonRequired => '请写原因';

  @override
  String get companyReturned => '退回了';

  @override
  String get companyRejected => '不批';

  @override
  String companyReturnedBecause(String reason) {
    return '退回修改：$reason';
  }

  @override
  String companyRejectedBecause(String reason) {
    return '不批：$reason';
  }

  @override
  String get companySubmit => '送出审批';

  @override
  String get companySubmitted => '送出了，等审批';

  @override
  String get companySubmittedAuto => '金额小：自动批准了';

  @override
  String get companyTotal => '总额（含运费）';

  @override
  String get companyCancelShort => '不要了';

  @override
  String get companyCancelTitle => '取消这张申请单？';

  @override
  String get companyCancelConfirm => '取消申请单';

  @override
  String get companyCancelled => '取消了';

  @override
  String companyRequestedBy(String name) {
    return '申请人：$name';
  }

  @override
  String companyNeededBy(String date) {
    return '$date 要';
  }

  @override
  String companyStepOf(int step, int total) {
    return '第 $step / $total 层审批';
  }

  @override
  String companyLines(int count) {
    return '要买的东西（$count）';
  }

  @override
  String get companyNoPrice => '没价钱，要先询价';

  @override
  String companyGroupShort(String supplier, String amount) {
    return '$supplier：还差 $amount 才到最低消费';
  }

  @override
  String get companyAddMore => '再加商品';

  @override
  String get companyApprovalSteps => '审批';

  @override
  String companyStepLine(int n, String who) {
    return '第 $n 层：$who';
  }

  @override
  String get companyStepAuto => '规则自动批准';

  @override
  String get companyPurchaseOrders => '采购单';

  @override
  String companySellerPo(String no, String company) {
    return '采购单 $no · $company';
  }

  @override
  String get companySellerPoCod => '公司采购单：货到付款';

  @override
  String companySellerPoCredit(int days) {
    return '公司采购单：赊账 $days 天';
  }

  @override
  String get companyErrStepDecided => '这一层已经有人批了';

  @override
  String get companyErrOwn => '不能批自己的申请单';

  @override
  String get companyErrState => '这张单的状态变了，请拉一下更新';

  @override
  String get companyErrNoApprover => '找不到能批的人，请公司的管理员看审批规则';

  @override
  String get companyErrProblems => '有几样有问题（看红色的），改好才能送出';

  @override
  String get companyErrPlan => '公司的方案现在不能用，请找公司的管理员';

  @override
  String get companyErrUsePo => '这是公司的采购单，不能在这里取消或收货';

  @override
  String get companySend => '送出';

  @override
  String get companyTermsCod => '货到付款';

  @override
  String companyTermsCredit(int days) {
    return '记账 $days 天';
  }

  @override
  String companyReceiving(int n) {
    return '收货（$n）';
  }

  @override
  String get companyReceivingHint => '货到了，按进去点数量';

  @override
  String get companyReceivingNone => '现在没有等收货的采购单';

  @override
  String get companyReceivingTitle => '收货';

  @override
  String get companyReceivingEmpty => '没有等收货的采购单。批发商确认了订单才会出现在这里。';

  @override
  String get companyPoPartly => '收了一部分';

  @override
  String get companyPoToReceive => '等收货';

  @override
  String get companyPoSupplierDelivered => '批发商说已送达';

  @override
  String get companyPoOnTheWay => '送货中';

  @override
  String get companyReceiveNotAllowed => '这张采购单现在不能收货（批发商还没确认，或已经收完了）。';

  @override
  String get companyScanDo => '拍送货单（AI 先填好）';

  @override
  String get companyAiReading => 'AI 在读…';

  @override
  String companyAiFilled(int n) {
    return 'AI 填好了 $n 行。请对一下数量再按「确认收货」。';
  }

  @override
  String companyAiFilledUnmatched(int n, int m) {
    return 'AI 填好了 $n 行；送货单上有 $m 行对不到这张采购单，请自己看。';
  }

  @override
  String get companyAiNotConfigured => 'AI 还没设定，请自己点数量';

  @override
  String get companyAiFailed => 'AI 读不到，请自己点数量';

  @override
  String get companyReceiveLines => '这次到了几个';

  @override
  String get companyReceiveAll => '全部到齐';

  @override
  String get companyReceiveDone => '已经收完的';

  @override
  String companyLineInfo(int qty, String unit, int remaining) {
    return '订 $qty $unit · 还差 $remaining';
  }

  @override
  String get companyArrived => '到了';

  @override
  String get companyRecvRejected => '其中拒收';

  @override
  String get companyRejectDamaged => '坏了';

  @override
  String get companyRejectWrongItem => '送错货';

  @override
  String get companyRejectExpired => '过期';

  @override
  String get companyRejectQuality => '品质不对';

  @override
  String get companyRejectOther => '其他';

  @override
  String get companyRejectNeedReason => '拒收的请选原因';

  @override
  String companyLineAccepted(int n) {
    return '收 $n';
  }

  @override
  String companyLineAcceptedRejected(int n, int m) {
    return '收 $n，拒收 $m';
  }

  @override
  String companyDoNo(String no) {
    return '送货单号码：$no';
  }

  @override
  String get companyConfirmReceipt => '确认收货';

  @override
  String get companyReceivedPartly => '收货单开好了，剩下的到了再收';

  @override
  String get companyReceivedAll => '全部收完了';

  @override
  String get companyErrOverReceipt => '收的数量超过订的了';

  @override
  String get companyErrPoState => '这张采购单的状态变了，请拉下来刷新';

  @override
  String get companyErrNothingToInvoice => '没有可以开发票的数量';

  @override
  String get companyErrDuplicateInvoiceNo => '这个发票号码用过了';

  @override
  String get companyErrInvoiceState => '这张发票的状态变了，请刷新';

  @override
  String get companyErrInvoiceNo => '请先填发票号码';

  @override
  String get companySellerProcurement => '公司采购';

  @override
  String get companySellerProcurementHint => '公司客户的发票、月结单、记账';

  @override
  String companySellerToInvoice(int n) {
    return '要开发票（$n）';
  }

  @override
  String get companySellerToInvoiceEmpty => '没有要开发票的。公司收货以后会出现在这里。';

  @override
  String companySellerCreditCount(int n) {
    return '$n 个记账申请';
  }

  @override
  String companySellerPaymentCount(int n) {
    return '$n 笔付款等确认';
  }

  @override
  String companySellerStatementCount(int n) {
    return '$n 张月结单';
  }

  @override
  String get companySellerUninvoicedHint => '公司已经收货、还没开发票的货';

  @override
  String get companySellerInvoiceFromGrn => '用收货数量开发票';

  @override
  String get companySellerInvoicePhoto => '拍我的发票上传';

  @override
  String get companySellerCreditRequests => '记账申请';

  @override
  String companyCreditAsk(int days, String limit) {
    return '想要记账 $days 天，额度 $limit';
  }

  @override
  String get companyCreditNoLimit => '不限';

  @override
  String companyCreditNow(String terms, String amount) {
    return '现在：$terms；已经欠 $amount';
  }

  @override
  String companyCreditNowCod(String amount) {
    return '现在：货到付款；已经欠 $amount';
  }

  @override
  String get companyCreditAgree => '同意';

  @override
  String get companyCreditDecline => '不同意';

  @override
  String companyCreditAgreeTitle(String name) {
    return '同意让 $name 记账？';
  }

  @override
  String companyCreditAgreeBody(int days, String limit) {
    return '记账 $days 天，额度 $limit。之后的采购单生效。平台不经手货款，收款是你和公司之间的事。';
  }

  @override
  String companyCreditDeclineTitle(String name) {
    return '不同意 $name 的申请？';
  }

  @override
  String get companyCreditDeclineBody => '照原来的条件。';

  @override
  String get companyCreditAgreed => '同意了，公司会收到通知';

  @override
  String get companyCreditDeclined => '已经回复不同意';

  @override
  String get companySellerPayments => '公司说付了，请确认';

  @override
  String companyPayInfo(String date, String reference) {
    return '$date · 参考号 $reference';
  }

  @override
  String get companyPayConfirm => '确认收到';

  @override
  String get companyPayNotReceived => '没收到';

  @override
  String companyPayConfirmTitle(String amount) {
    return '确认收到 $amount？';
  }

  @override
  String companyPayConfirmBody(String name) {
    return '$name 付的款。请先看银行户口。确认后会从最早到期的发票扣。';
  }

  @override
  String get companyPayConfirmedDone => '确认了';

  @override
  String get companyPayDisputeTitle => '没收到这笔钱？';

  @override
  String get companyPayDisputeHint => '写一下，例如：户口还没看到';

  @override
  String get companyPayDisputedDone => '已经告诉公司';

  @override
  String get companyPayRecorded => '等确认';

  @override
  String get companyPayConfirmed => '已确认收到';

  @override
  String get companyPayDisputed => '没收到';

  @override
  String get companySellerStatements => '月结单';

  @override
  String companyStatementInvoices(int n) {
    return '$n 张发票';
  }

  @override
  String get companyStatementTotal => '总额';

  @override
  String get companyStatementPaid => '已付';

  @override
  String get companyStatementDue => '还欠';

  @override
  String get companySellerInvoices => '发票';

  @override
  String get companySellerInvoicesEmpty => '还没有开过发票';

  @override
  String get companySellerPaymentRecords => '付款记录';

  @override
  String get companySellerPaymentsEmpty => '还没有付款记录';

  @override
  String get companySellerNoMoney => '平台不经手货款：付款是公司直接转给你的，这里只是记录。';

  @override
  String get companyInvTitle => '发票';

  @override
  String get companyInvNoNumber => '（还没有号码）';

  @override
  String get companyInvDraft => '草稿';

  @override
  String get companyInvSubmitted => '已送出';

  @override
  String get companyInvMatched => '对得上，等公司批准';

  @override
  String get companyInvException => '对不上，等公司看';

  @override
  String get companyInvApproved => '公司批准了';

  @override
  String get companyInvDisputed => '公司有疑问';

  @override
  String get companyInvPaid => '已付清';

  @override
  String get companyInvVoid => '作废';

  @override
  String get companyMatchOk => '对得上';

  @override
  String get companyMatchPrice => '单价比采购单高';

  @override
  String get companyMatchQty => '数量多过公司收的';

  @override
  String get companyMatchNotReceived => '公司还没收货';

  @override
  String get companyMatchNotOrdered => '采购单没有这一样';

  @override
  String get companyInvDraftHint => '看一下对不对，改成你自己的发票号码，再按「送出发票」。';

  @override
  String get companyInvExceptionHint => '跟采购单或公司收货的数量不一样。公司的财务会看；要改的话请作废后重开。';

  @override
  String companyInvDisputeHint(String reason) {
    return '公司的疑问：$reason。请作废后重开。';
  }

  @override
  String get companyInvChangeNo => '改号码';

  @override
  String get companyInvNoTitle => '发票号码';

  @override
  String get companyInvNoHint => '你自己的发票号码';

  @override
  String get companyInvLines => '发票内容';

  @override
  String companyInvLineQty(int qty, String price) {
    return '$qty × $price';
  }

  @override
  String get companyInvGoods => '货价';

  @override
  String get companyInvShipping => '运费';

  @override
  String get companyInvTax => '税';

  @override
  String get companyInvTotal => '总额';

  @override
  String get companyInvDate => '发票日期';

  @override
  String get companyInvDue => '到期日';

  @override
  String companyInvDueOn(String date) {
    return '$date 到期';
  }

  @override
  String get companyInvPaidAmount => '已付';

  @override
  String get companyInvSubmit => '送出发票';

  @override
  String get companyInvSubmittedDone => '发票送出了';

  @override
  String get companyInvVoidTitle => '作废这张发票？';

  @override
  String get companyInvVoidHint => '原因，例如：数量开错了';

  @override
  String get companyInvVoided => '发票作废了';

  @override
  String get companyInvTerms => '付款条件';

  @override
  String get rfqKindQuotation => '公开报价';

  @override
  String get rfqKindSealed => '密封报价';

  @override
  String get rfqKindAuction => '限时竞价';

  @override
  String get rfqStDraft => '草稿';

  @override
  String get rfqStScheduled => '还没开始';

  @override
  String get rfqStOpen => '进行中';

  @override
  String get rfqStClosed => '已截止';

  @override
  String get rfqStAwarded => '有结果了';

  @override
  String get rfqStCancelled => '已取消';

  @override
  String get rfqInvInvited => '已邀请';

  @override
  String get rfqInvViewed => '看过了';

  @override
  String get rfqInvDeclined => '不报价';

  @override
  String get rfqInvQuoted => '已报价';

  @override
  String rfqLeftDays(int d, int h) {
    return '$d 天 $h 小时';
  }

  @override
  String rfqLeftHours(int h, int m) {
    return '$h 小时 $m 分';
  }

  @override
  String get rfqLeftDone => '已截止';

  @override
  String rfqQty(int qty, String unit) {
    return '$qty $unit';
  }

  @override
  String rfqQtyPack(int qty, String unit, int pack) {
    return '$qty $unit（每$unit $pack 个）';
  }

  @override
  String rfqSellerTile(int n) {
    return '询价（$n）';
  }

  @override
  String rfqSellerTileCounters(int n) {
    return '有 $n 份还价等您回';
  }

  @override
  String get rfqSellerTileHint => '公司请您报价，按进去填价钱';

  @override
  String get rfqSellerTileNone => '没有要处理的，按进去看报过的';

  @override
  String get rfqSellerTitle => '询价';

  @override
  String get rfqTabOpen => '要处理';

  @override
  String get rfqTabSubmitted => '已报价';

  @override
  String get rfqTabClosed => '结束';

  @override
  String get rfqSellerEmptyOpen => '没有要报价的询价';

  @override
  String get rfqSellerEmptySubmitted => '没有等结果的报价';

  @override
  String get rfqSellerEmptyClosed => '还没有结束的询价';

  @override
  String rfqStartsAt(String time) {
    return '$time 开始';
  }

  @override
  String rfqClosesAt(String time) {
    return '$time 截止';
  }

  @override
  String rfqClosedAt(String time) {
    return '$time 截止了';
  }

  @override
  String rfqLineCount(int n) {
    return '$n 样货';
  }

  @override
  String get rfqCounterWaiting => '还价等您回';

  @override
  String rfqMyRankShort(int n) {
    return '第 $n 名';
  }

  @override
  String get rfqHasDraft => '草稿没送出';

  @override
  String get rfqWon => '中标';

  @override
  String get rfqLost => '没中';

  @override
  String rfqDeliverTo(String area) {
    return '送到 $area';
  }

  @override
  String get rfqYouDeclined => '您说了这张不报价。';

  @override
  String get rfqClosesIn => '离截止还有';

  @override
  String get rfqSealedSellerHint => '密封报价：截止之前公司看不到任何一家的价钱，截止前可以改。';

  @override
  String rfqNeededBy(String date) {
    return '$date 要用';
  }

  @override
  String rfqCreditWanted(int n) {
    return '公司想记账 $n 天';
  }

  @override
  String get rfqYourPrices => '填您的价钱';

  @override
  String get rfqItems => '要的货';

  @override
  String get rfqAiCheck => 'AI 先帮您填好了，请每一行核对一下再送出。';

  @override
  String get rfqShippingFee => '运费';

  @override
  String get rfqLeadDays => '几天送到';

  @override
  String get rfqGoods => '货价';

  @override
  String get rfqYourTotal => '您的总价';

  @override
  String get rfqHistory => '报过的价';

  @override
  String rfqRevision(int n) {
    return '第 $n 次';
  }

  @override
  String get rfqViaCounter => '接受还价';

  @override
  String rfqWanted(String qty) {
    return '要 $qty';
  }

  @override
  String rfqPricePer(String unit) {
    return '每$unit的价钱';
  }

  @override
  String rfqLineTotal(String total) {
    return '这一行 $total';
  }

  @override
  String get rfqNoSupply => '没有这样货';

  @override
  String rfqPriceEach(String price, String unit) {
    return '$price / $unit';
  }

  @override
  String get rfqUpload => '上传报价单';

  @override
  String get rfqSubmit => '送出报价';

  @override
  String get rfqSubmitAgain => '送出新的报价';

  @override
  String get rfqBidSent => '报价送出了';

  @override
  String get rfqUploadTitle => '上传报价单';

  @override
  String get rfqUploadHint => '照片、PDF、Excel 都可以。AI 会先把价钱填进表格，您看过才送出。';

  @override
  String get rfqUploadCamera => '拍照';

  @override
  String get rfqUploadGallery => '从相册选';

  @override
  String get rfqUploadFile => '选文件（PDF / Excel）';

  @override
  String get rfqAiDone => 'AI 填好了，请核对';

  @override
  String get rfqAiNotConfigured => 'AI 读报价单还没开通，请自己填价钱';

  @override
  String get rfqAiFailed => '这次读不出来，请自己填价钱或再试一次';

  @override
  String get rfqAiBadFile => '这个档案读不了（只收照片、PDF、Excel，10 MB 以内）';

  @override
  String get rfqWithdrawTitle => '撤回报价？';

  @override
  String get rfqWithdrawBody => '撤回之后公司就看不到您的报价了。截止之前可以再报。';

  @override
  String get rfqWithdraw => '撤回报价';

  @override
  String get rfqWithdrawn => '报价撤回了';

  @override
  String get rfqDeclineTitle => '这张不报价？';

  @override
  String get rfqDeclineBody => '公司会知道您这次不报。';

  @override
  String get rfqDecline => '不报价';

  @override
  String get rfqDeclined => '记下了：这张不报价';

  @override
  String get rfqCounterTitle => '公司还价了';

  @override
  String get rfqCounterNewTotal => '接受的话总价是';

  @override
  String get rfqCounterExpires => '还可以回的时间';

  @override
  String get rfqCounterAccept => '接受';

  @override
  String get rfqCounterReject => '不接受';

  @override
  String get rfqCounterAcceptTitle => '接受还价？';

  @override
  String rfqCounterAcceptBody(String total) {
    return '您的报价会改成总价 $total。';
  }

  @override
  String get rfqCounterAccepted => '接受了，报价已经更新';

  @override
  String get rfqCounterRejectTitle => '不接受还价';

  @override
  String get rfqCounterRejectHint => '原因，例如：已经是底价了';

  @override
  String get rfqCounterRejected => '已回复不接受，原来的报价照旧';

  @override
  String get rfqCounterSentTag => '还价等回复';

  @override
  String get rfqAuctionStartsIn => '离竞价开始还有';

  @override
  String get rfqAuctionEndsIn => '离竞价结束还有';

  @override
  String get rfqAuctionEnded => '竞价结束了，等公司选';

  @override
  String get rfqMyRank => '我的名次';

  @override
  String get rfqNoBidYet => '还没出价';

  @override
  String get rfqBestNow => '现在最低总价';

  @override
  String get rfqMyBid => '我的出价';

  @override
  String rfqNextMax(String amount) {
    return '下一次最多可以出 $amount';
  }

  @override
  String rfqRuleDrop(String pct) {
    return '每次至少降 $pct%。';
  }

  @override
  String get rfqRuleBeatBest => '还要比现在最低的低。';

  @override
  String rfqRuleExtend(int n) {
    return '最后 $n 分钟有人出价会延长 $n 分钟。';
  }

  @override
  String get rfqBidFirst => '出价';

  @override
  String get rfqBidLower => '出更低的价';

  @override
  String rfqBidConfirmTitle(String total) {
    return '出价 $total？';
  }

  @override
  String get rfqBidConfirmBody => '出了价就不能撤回，只能再出更低的。';

  @override
  String get rfqBidPlaced => '出价了';

  @override
  String rfqBidPlacedRank(int n) {
    return '出价了，现在第 $n 名';
  }

  @override
  String get rfqBidExtended => '结束时间延长了。';

  @override
  String rfqErrTooHigh(String amount) {
    return '价钱要再低一点：最多 $amount';
  }

  @override
  String get rfqErrNotLowest => '要比现在最低的总价还低才可以';

  @override
  String get rfqErrIncomplete => '还有行没填价钱（没有的货请按「没有这样货」）';

  @override
  String get rfqErrAuctionLines => '竞价每一行都要填价钱';

  @override
  String get rfqErrNotLive => '竞价不在进行中';

  @override
  String get rfqErrClosed => '这张询价已经截止了';

  @override
  String get rfqErrCounter => '这份还价已经不能回了';

  @override
  String rfqResultWon(String po) {
    return '您中标了！采购单 $po 已经在您的订单里。';
  }

  @override
  String rfqResultWonLines(String lines, String po) {
    return '您中了第 $lines 行。采购单 $po 已经在您的订单里。';
  }

  @override
  String get rfqResultLost => '这次公司选了别家。谢谢您的报价。';

  @override
  String get rfqResultCancelled => '公司取消了这张询价。';

  @override
  String get rfqOpenOrder => '看订单';

  @override
  String rfqCompanyTile(int n) {
    return '询价（$n）';
  }

  @override
  String rfqCompanyTileToAward(int n) {
    return '$n 张截止了，等选中标';
  }

  @override
  String get rfqCompanyTileHint => '看报价的进度和结果';

  @override
  String get rfqCompanyTitle => '询价';

  @override
  String get rfqCompanyWebHint => '这里看进度和结果。开询价、比较报价、选中标请用电脑的公司采购网页。';

  @override
  String get rfqCompanyEmpty => '还没有询价';

  @override
  String rfqQuotesOf(int n, int m) {
    return '$n / $m 家报了价';
  }

  @override
  String get rfqAwardPending => '中标等审批';

  @override
  String rfqAwardApproved(String names, String total) {
    return '已选中标：$names，共 $total。';
  }

  @override
  String rfqAwardRejected(String pr) {
    return '中标申请单 $pr 没有批准，要重新选。';
  }

  @override
  String rfqAwardWaiting(String pr, String total) {
    return '中标申请单 $pr（$total）在等审批。';
  }

  @override
  String get rfqOpenRequisition => '去审批';

  @override
  String get rfqInvited => '邀请了几家';

  @override
  String get rfqQuoted => '报了价';

  @override
  String get rfqDeclinedCount => '说不报';

  @override
  String get rfqClosedOn => '截止时间';

  @override
  String get rfqNeededByLabel => '哪天要用';

  @override
  String get rfqSealedCompanyHint => '密封报价：截止之前看不到价钱。';

  @override
  String get rfqPricesAdminOnly => '价钱只有公司管理员和财务看得到。';

  @override
  String rfqAwardedTo(String name) {
    return '给 $name';
  }

  @override
  String get rfqSuppliers => '批发商';
}
