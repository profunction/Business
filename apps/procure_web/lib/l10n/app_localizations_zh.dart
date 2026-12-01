// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class L10nZh extends L10n {
  L10nZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => '新山批发 · 公司采购';

  @override
  String get language => '语言';

  @override
  String get signOut => '登出';

  @override
  String get retry => '再试一次';

  @override
  String get cancel => '取消';

  @override
  String get save => '保存';

  @override
  String get saved => '已保存';

  @override
  String get confirm => '确定';

  @override
  String get edit => '修改';

  @override
  String get back => '返回';

  @override
  String copied(String text) {
    return '已复制：$text';
  }

  @override
  String get demoBanner => '示范模式：资料是样本，按了不会真的改服务器';

  @override
  String get errNetwork => '连不上服务器，请检查网络';

  @override
  String get errAuth => '验证码不对，或者登录过期了';

  @override
  String get errNotAllowed => '没有权限（你的角色不能做这个）';

  @override
  String get errRoleMismatch => '批发商的账号不能当公司成员';

  @override
  String get errCompanyNotFound => '找不到这家公司';

  @override
  String get errCompanySuspended => '公司已停权，请联络我们的客服';

  @override
  String get errPlanInactive => '公司方案停了，请先付款';

  @override
  String get errPlanFeature => '你们的方案没有这个功能';

  @override
  String errPlanLimitSites(String max) {
    return '方案最多 $max 个分店，请换方案';
  }

  @override
  String errPlanLimitUsers(String max) {
    return '方案最多 $max 个用户（成员 + 邀请），请换方案';
  }

  @override
  String get errLastAdmin => '公司至少要有一个管理员';

  @override
  String get errSiteOpenDocuments => '这个分店还有没完成的单，不能封存';

  @override
  String get errNotFound => '找不到（可能已经被别人改了）';

  @override
  String get errAlreadyMember => '这个号码已经是成员了';

  @override
  String get errSsmRegistered => '这个 SSM 号码已经注册过了';

  @override
  String get errInvalidZone => '请选送货区';

  @override
  String get errInvalidValue => '资料不对，请检查一下';

  @override
  String get errNothingDue => '没有要付的';

  @override
  String get errPaymentNotConfigured => '网上付款还没开通，请用银行转账（账单上有资料）';

  @override
  String get errGateway => '付款网关暂时用不了，请等一下再试';

  @override
  String get errTooManyPayments => '开太多付款页了，请等一下';

  @override
  String get errUseRequisition => '公司分店要开申请单才能下单';

  @override
  String errUnknown(String code) {
    return '出错了（$code）';
  }

  @override
  String get loginTitle => '公司采购登录';

  @override
  String get loginSubtitle => '用手机号和验证码登录。公司的成员、还没有公司的人都可以（登录后注册公司）。';

  @override
  String get phoneLabel => '手机号';

  @override
  String get phoneInvalid => '请输入马来西亚手机号，例如 012-345 6789';

  @override
  String get sendCode => '发验证码';

  @override
  String get otpTitle => '输入验证码';

  @override
  String otpSentTo(String phone) {
    return '验证码已发到 $phone';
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
  String get loadingContext => '正在读取资料…';

  @override
  String get deniedTitle => '这个账号是批发商';

  @override
  String get deniedBody => '公司采购网页给公司的员工用。批发商请用手机 App 接单。';

  @override
  String get regTitle => '注册公司';

  @override
  String get regSubtitle => '你还不是任何公司的成员。注册公司（你会是管理员），或者请公司的管理员用你的手机号邀请你。';

  @override
  String get regAnotherSubtitle => '再注册一家公司（你会是管理员）。';

  @override
  String get regName => '公司名字';

  @override
  String get regType => '公司类型';

  @override
  String get regRegion => '地区';

  @override
  String get regSsm => 'SSM 号码（可以不填）';

  @override
  String get regSsmHelp => '一家公司只能注册一次，试用也只送一次';

  @override
  String get regBillingEmail => '账单电邮';

  @override
  String get regFirstSite => '第一个分店 / 工地';

  @override
  String get regFirstSiteHelp => '货送到哪里（可以之后再加）';

  @override
  String get regNameRequired => '请填公司名字';

  @override
  String get regZoneRequired => '请选分店的送货区';

  @override
  String get regSubmit => '注册公司';

  @override
  String get regTrialNote => '第一次注册送 30 天试用（Pro 的全部功能）。同一个手机号或 SSM 拿过试用的，要先付第一期。';

  @override
  String get registerAnother => '注册另一家公司';

  @override
  String get switchCompany => '换公司';

  @override
  String get navHome => '首页';

  @override
  String get navBrowse => '商品比价';

  @override
  String get navSites => '分店';

  @override
  String get navMembers => '成员';

  @override
  String get navBilling => '方案和付款';

  @override
  String get navInbox => '收件箱';

  @override
  String get navCompany => '公司资料';

  @override
  String homeRoles(String roles) {
    return '我的角色：$roles';
  }

  @override
  String get homeSuspended => '公司已停权：不能改东西，分店也看不到价钱。请联络我们的客服。';

  @override
  String homeTrial(String date) {
    return '试用中，到 $date';
  }

  @override
  String homeActive(String plan, String date) {
    return '$plan，用到 $date';
  }

  @override
  String homePastDue(String date) {
    return '账单逾期，宽限到 $date';
  }

  @override
  String get homeLapsed => '方案停了：分店看不到价钱，请先付款';

  @override
  String get homeManagePlan => '看方案和账单';

  @override
  String get homePlanManaged => '方案由贵公司的管理员 / 财务管理';

  @override
  String get homePendingApprovals => '待我审批';

  @override
  String get homeComingSoon => '申请单和审批即将推出';

  @override
  String homeOpenInvites(int count) {
    return '$count 个邀请还没接受';
  }

  @override
  String get homeUnread => '没看的通知';

  @override
  String get homeQuickActions => '常用';

  @override
  String get homeMySites => '我能管的分店';

  @override
  String get browseHint => '选一个分店：送货区和运费照那个分店。同一样东西几家放在一起，按「每个多少钱」排。';

  @override
  String get browseSite => '分店';

  @override
  String get browseSearch => '搜商品或批发商';

  @override
  String get browseNoSite => '还没有分店：先加一个分店才能比价';

  @override
  String get browseEmpty => '没有送到这个分店的商品';

  @override
  String get browsePricesHidden => '公司方案停了：价钱看不到。请先付款。';

  @override
  String browseCompareCount(String name, int count) {
    return '$name（$count 家）';
  }

  @override
  String browsePack(String unit, int count) {
    return '$count 个 / $unit';
  }

  @override
  String get browsePriceHidden => '看不到价钱';

  @override
  String browsePerPiece(String sen) {
    return '每个 $sen 仙';
  }

  @override
  String browseMinQty(int qty) {
    return '起订 $qty';
  }

  @override
  String browseShipping(String fee, int days) {
    return '运费 $fee，$days 天送到';
  }

  @override
  String get browseOutOfStock => '缺货';

  @override
  String get browseCheapest => '最便宜';

  @override
  String get sitesHint => '每个分店 / 工地有自己的送货区、地址和运费。';

  @override
  String sitesLimit(int count, int max) {
    return '（$count / $max 个）';
  }

  @override
  String get sitesAdd => '加分店';

  @override
  String get sitesEdit => '改分店';

  @override
  String get sitesAdded => '分店加好了';

  @override
  String get sitesArchive => '封存';

  @override
  String get sitesArchived => '分店封存了';

  @override
  String get sitesArchivedTag => '已封存';

  @override
  String sitesArchiveTitle(String name) {
    return '封存「$name」？';
  }

  @override
  String get sitesArchiveBody => '封存后不能再用这个分店下单（以前的记录留着），也不算在方案的分店数里。';

  @override
  String get sitesEmpty => '你还没有可以管的分店';

  @override
  String get sitesEmptyAdmin => '还没有分店，按「加分店」';

  @override
  String get siteName => '分店名字';

  @override
  String get siteZone => '送货区';

  @override
  String get siteAddress => '地址';

  @override
  String get siteContact => '联络人';

  @override
  String get sitePhone => '分店电话';

  @override
  String get siteCode => '分店代号（例如 KL01）';

  @override
  String get siteCostCenter => '成本中心';

  @override
  String get siteRequired => '请填分店名字、选送货区';

  @override
  String get membersHint => '角色决定能做什么；不是全部分店的人只能管选的分店。';

  @override
  String membersLimit(int max) {
    return '（方案最多 $max 个用户）';
  }

  @override
  String get membersTitle => '成员';

  @override
  String get membersInvite => '邀请成员';

  @override
  String membersEdit(String name) {
    return '改 $name';
  }

  @override
  String get membersInvited => '邀请好了：这个号码登录后自动加入（已经有账号的已经加好了）';

  @override
  String get membersRoles => '角色（可以选几个）';

  @override
  String get membersAllSites => '全部分店';

  @override
  String get membersAllSitesForced => '管理员、财务永远看全部分店';

  @override
  String get membersActive => '启用';

  @override
  String get membersInactive => '停用';

  @override
  String get membersRemove => '拿掉';

  @override
  String membersRemoveTitle(String name) {
    return '把 $name 拿掉？';
  }

  @override
  String get membersRemoveBody => '他之后不能再看这家公司。以前做的记录照样留着。';

  @override
  String get membersRemoved => '拿掉了';

  @override
  String get membersInvites => '还没接受的邀请';

  @override
  String get membersNoInvites => '没有';

  @override
  String get membersInviteExpired => '过期了';

  @override
  String membersInviteUntil(String time) {
    return '$time 前有效';
  }

  @override
  String get membersCancelInvite => '取消邀请';

  @override
  String get membersInviteCancelled => '邀请取消了';

  @override
  String get membersInviteHelp => '邀请 14 天内有效。对方用这个手机号登录公司采购网页（或手机 App）就会自动加入。';

  @override
  String get membersSendInvite => '发邀请';

  @override
  String get membersRoleRequired => '至少选一个角色';

  @override
  String get membersSiteRequired => '选他能管的分店，或者开「全部分店」';

  @override
  String get roleAdmin => '管理员';

  @override
  String get roleApprover => '审批';

  @override
  String get roleFinance => '财务';

  @override
  String get roleRequester => '申请人';

  @override
  String get roleAdminHelp => '公司资料、分店、成员、方案；全部看得到';

  @override
  String get roleApproverHelp => '审批自己分店的申请单';

  @override
  String get roleFinanceHelp => '账单、付款、对账；全部看得到';

  @override
  String get roleRequesterHelp => '开申请单、收货（只限自己的分店）';

  @override
  String get typeCorporate => '公司';

  @override
  String get typeFactory => '工厂';

  @override
  String get typeHotel => '酒店';

  @override
  String get typeRestaurantChain => '连锁餐厅';

  @override
  String get typeGlc => 'GLC';

  @override
  String get typeOther => '其他';

  @override
  String get subTrialing => '试用中';

  @override
  String get subActive => '有效';

  @override
  String get subPastDue => '逾期';

  @override
  String get subLapsed => '已停';

  @override
  String get subNone => '没有方案';

  @override
  String get cycleMonthly => '月付';

  @override
  String get cycleAnnual => '年付';

  @override
  String get perMonth => '/ 月';

  @override
  String get perYear => '/ 年';

  @override
  String get planTrial => '试用';

  @override
  String get planStarter => '入门版';

  @override
  String get planPro => '专业版';

  @override
  String get planEnterprise => '企业版';

  @override
  String get featRequisitions => '申请单和审批';

  @override
  String get featMultiTier => '多层审批';

  @override
  String get featBudgets => '预算';

  @override
  String get featRfq => '询价';

  @override
  String get featReverseAuction => '反向竞价';

  @override
  String get featAiInsights => 'AI 审批助手';

  @override
  String get featAiSpend => 'AI 开支分析';

  @override
  String get featStatements => '月结单和对账';

  @override
  String get billingHint => '价钱跟着账号锁定：一直续费就一直是这个价。换方案下一期生效。';

  @override
  String get billingCurrent => '现在的方案';

  @override
  String get billingCustomPrice => '自订价';

  @override
  String get billingUntil => '用到';

  @override
  String get billingLocked => '锁定价';

  @override
  String get billingLimits => '上限';

  @override
  String billingLimitsValue(String sites, String users) {
    return '$sites 个分店 · $users 个用户';
  }

  @override
  String get billingNext => '下一期换成';

  @override
  String get billingNoAccess => '现在不能用：分店看不到价钱。付清账单就恢复。';

  @override
  String get billingPlans => '方案';

  @override
  String get billingQuote => '报价（联系我们）';

  @override
  String get billingContactUs => '企业方案请联系我们，客服帮你设定';

  @override
  String get billingChoose => '选这个';

  @override
  String billingChooseTitle(String plan) {
    return '换成$plan？';
  }

  @override
  String billingChooseBody(String price, String per) {
    return '下一期开始，$price $per（价钱照今天锁定）。';
  }

  @override
  String get billingPlanChanged => '方案换好了';

  @override
  String get billingCurrentTag => '现在的';

  @override
  String get billingNextTag => '下一期';

  @override
  String get billingInvoices => '账单';

  @override
  String get billingNoInvoices => '还没有账单';

  @override
  String billingDue(String date) {
    return '$date 到期';
  }

  @override
  String billingPaidAt(String time) {
    return '$time 付了';
  }

  @override
  String get billingPay => '付款';

  @override
  String billingPayTitle(String no) {
    return '付账单 $no';
  }

  @override
  String billingPayAmount(String amount) {
    return '金额 $amount（服务器算的）';
  }

  @override
  String get billingPayOpened => '付款页在新分页打开了（FPX、DuitNow、卡）。付好了回到这里按下面的按钮。';

  @override
  String get billingPayOpenThis => '请打开这个付款页（FPX、DuitNow、卡）：';

  @override
  String get billingPaidRefresh => '我付好了，刷新';

  @override
  String get billingBankNote => '也可以银行转账（写账单号码），我们的客服收到后会标记已付。';

  @override
  String get billingPayments => '付款记录';

  @override
  String get billingNoPayments => '还没有付款';

  @override
  String get invIssued => '待付';

  @override
  String get invOverdue => '逾期';

  @override
  String get invPaid => '已付';

  @override
  String get invVoid => '作废';

  @override
  String get payPending => '等付款';

  @override
  String get payPaid => '已付';

  @override
  String get payFailed => '没付成';

  @override
  String get payRefunded => '已退款';

  @override
  String get inboxHint => '给你的通知（手机推送有没有收到都在这里）';

  @override
  String get inboxEmpty => '没有通知';

  @override
  String get inboxMarkAll => '全部标已读';

  @override
  String get inboxAllRead => '全部标已读了';

  @override
  String get inboxUnread => '没看';

  @override
  String get inboxGeneric => '通知';

  @override
  String inboxInvoiceIssued(String no) {
    return '方案账单 $no';
  }

  @override
  String inboxInvoiceIssuedBody(String amount, String date) {
    return '金额 $amount，$date 到期';
  }

  @override
  String inboxInvoiceOverdue(String no) {
    return '方案账单 $no 逾期了';
  }

  @override
  String inboxInvoiceOverdueBody(String amount, String date) {
    return '金额 $amount，宽限到 $date';
  }

  @override
  String get inboxTrialEnding => '试用快结束了';

  @override
  String inboxTrialEndingBody(String date) {
    return '$date 结束，请选方案';
  }

  @override
  String inboxTrialEndingChosen(String date) {
    return '$date 结束，之后照选的方案继续';
  }

  @override
  String inboxPaid(String amount) {
    return '收到付款 $amount';
  }

  @override
  String inboxPaidBody(String no) {
    return '账单 $no 已付，谢谢！';
  }

  @override
  String get companyHint => '开发票、e-Invoice 用的资料。';

  @override
  String get companyReadOnly => '只有管理员可以改。';

  @override
  String get companyLegalName => '公司全名（SSM 上的）';

  @override
  String get companyTin => '报税号（TIN）';

  @override
  String get companySst => 'SST 号码';

  @override
  String get companyBillingContact => '账单联络人';

  @override
  String get companyBillingAddress => '账单地址';

  @override
  String get companyPhone => '公司电话';

  @override
  String get unitCarton => '箱';

  @override
  String get unitPack => '包';

  @override
  String get unitBag => '袋';

  @override
  String get unitRoll => '卷';

  @override
  String get unitBundle => '捆';

  @override
  String get unitBox => '盒';

  @override
  String get unitPiece => '个';

  @override
  String get unitDozen => '打';

  @override
  String get unitKg => '公斤';

  @override
  String get colCode => '代号';

  @override
  String get colStatus => '状态';

  @override
  String get colRoles => '角色';

  @override
  String get colSites => '能管的分店';

  @override
  String get colInvoice => '账单号码';

  @override
  String get colAmount => '金额';

  @override
  String get colDue => '到期 / 付款';

  @override
  String get colTime => '时间';

  @override
  String get colMethod => '付款方式';

  @override
  String get colExpires => '有效期';

  @override
  String get colSupplier => '批发商 · 商品';

  @override
  String get colPack => '包装';

  @override
  String get colPrice => '价钱';

  @override
  String get colPerPiece => '每个';

  @override
  String get colMinQty => '起订';

  @override
  String get colShipping => '运费 / 送到';

  @override
  String get statusInUse => '使用中';

  @override
  String get homeOverview => '概况';

  @override
  String get navRequisitions => '申请单';

  @override
  String get navApprovals => '待我审批';

  @override
  String get navPurchaseOrders => '采购单';

  @override
  String get navRules => '审批规则';

  @override
  String get navBudgets => '预算';

  @override
  String get open => '打开';

  @override
  String get remove => '删除';

  @override
  String get filterAll => '全部';

  @override
  String get filterMine => '我开的';

  @override
  String get filterEnded => '不批 / 取消';

  @override
  String get colSite => '分店';

  @override
  String get colRequester => '申请人';

  @override
  String get colItem => '商品';

  @override
  String get colQty => '数量';

  @override
  String get colRequisition => '申请单';

  @override
  String get colSubmitted => '送出时间';

  @override
  String get colPoNo => '采购单号';

  @override
  String get colIssued => '发出时间';

  @override
  String get homeNotApprover => '你不是审批人';

  @override
  String get homeMyRequisitions => '我没走完的申请单';

  @override
  String get homeOpenPos => '还没送到的采购单';

  @override
  String get browseAdd => '加入申请单';

  @override
  String browseAdded(String name) {
    return '已加入申请单：$name';
  }

  @override
  String get browseOpenDraft => '看申请单';

  @override
  String get reqDraft => '草稿';

  @override
  String get reqPending => '等审批';

  @override
  String get reqReturned => '退回修改';

  @override
  String get reqRejected => '不批';

  @override
  String get reqApproved => '已批准';

  @override
  String get reqPartiallyOrdered => '部分已下单';

  @override
  String get reqOrdered => '已下单';

  @override
  String get reqClosed => '已完成';

  @override
  String get reqCancelled => '已取消';

  @override
  String reqPendingStep(int step, int total) {
    return '等审批（第 $step / $total 层）';
  }

  @override
  String get poIssued => '已发出，等批发商确认';

  @override
  String get poAcknowledged => '批发商已确认';

  @override
  String get poPartiallyReceived => '部分收货';

  @override
  String get poReceived => '已收货';

  @override
  String get poClosed => '已完成';

  @override
  String get poCancelled => '已取消';

  @override
  String poSupplier(String status) {
    return '批发商：$status';
  }

  @override
  String get orderPending => '待确认';

  @override
  String get orderConfirmed => '已确认';

  @override
  String get orderOutOfStock => '缺货';

  @override
  String get orderDelivering => '送货中';

  @override
  String get orderDelivered => '已送达';

  @override
  String get orderCancelled => '已取消';

  @override
  String get lineOpen => '还没下单';

  @override
  String get lineSourcing => '等询价';

  @override
  String get lineOrdered => '已下单';

  @override
  String get lineCancelled => '已取消';

  @override
  String get lineNoSupplier => '还没选批发商';

  @override
  String get lineNoPrice => '没价钱';

  @override
  String get lineFreeText => '没上架的货';

  @override
  String lineNo(int n) {
    return '第 $n 行';
  }

  @override
  String get sevHigh => '要留意';

  @override
  String get sevMedium => '看一下';

  @override
  String get sevLow => '提示';

  @override
  String get decPending => '还没批';

  @override
  String get decApproved => '批准';

  @override
  String get decRejected => '不批';

  @override
  String get decReturned => '退回';

  @override
  String get decSkipped => '不用批了';

  @override
  String get probUnavailable => '商品下架了';

  @override
  String get probNotDelivering => '不送这个分店';

  @override
  String get probLocked => '看不到价钱';

  @override
  String get probOutOfStock => '缺货';

  @override
  String get probBelowMinQty => '不到起订量';

  @override
  String probBelowMinQtyN(int qty) {
    return '起订 $qty';
  }

  @override
  String get probBelowMinOrder => '不到最低消费';

  @override
  String get probUnknown => '有问题';

  @override
  String get requisitionsHint => '员工开申请单，照审批规则批了之后变成给批发商的采购单。';

  @override
  String get requisitionsEmpty => '没有申请单';

  @override
  String get requisitionsEmptyNew => '没有申请单。按「新申请单」，或在「比价」页把商品加入申请单。';

  @override
  String get reqNew => '新申请单';

  @override
  String get reqNewHelp => '选送到哪个分店。开好之后去「比价」页选商品，或加没上架的货。';

  @override
  String get reqDeliverTo => '送到';

  @override
  String get reqTitleLabel => '标题（可以不填）';

  @override
  String reqLineCount(int count) {
    return '$count 行';
  }

  @override
  String get reqNotSubmitted => '还没送出';

  @override
  String flagsHigh(int count) {
    return '$count 个要留意';
  }

  @override
  String flagsSome(int count) {
    return '$count 个提示';
  }

  @override
  String get goApprove => '去审批';

  @override
  String get approvalsHint => '轮到你批的申请单，先送出的在前面。打开看系统查到的地方，再决定。';

  @override
  String get approvalsEmpty => '现在没有要你批的申请单';

  @override
  String reqSubtitle(String site, String requester) {
    return '$site · 申请人 $requester';
  }

  @override
  String reqWaitingFor(int step, int total, String who) {
    return '第 $step / $total 层 · 轮到：$who';
  }

  @override
  String get reqHasProblems => '有几行有问题（看下面红色的），改好才能送出';

  @override
  String get reqEmpty => '还没有东西：去选商品，或加没上架的货';

  @override
  String get reqApprovedIssue => '已经批了，可以发采购单';

  @override
  String get reqPartiallyHint => '有些行还没下单（等询价，或那家批发商没发成）';

  @override
  String reqInclShipping(String amount) {
    return '含运费 $amount';
  }

  @override
  String get reqSubmit => '送出审批';

  @override
  String reqSubmittedPending(int steps) {
    return '送出了，要批 $steps 层';
  }

  @override
  String get reqSubmittedAuto => '金额小、没有要留意的地方：自动批准了';

  @override
  String get approve => '批准';

  @override
  String get returnForChanges => '退回修改';

  @override
  String get reject => '不批';

  @override
  String get issuePo => '发采购单';

  @override
  String get cancelReq => '取消这张单';

  @override
  String approveTitle(String no) {
    return '批准 $no？';
  }

  @override
  String get approveComment => '说明（可以不填）';

  @override
  String get approveHighWarning => '这张单有「要留意」的警告，请先看过审批助手。';

  @override
  String get approved => '批准了';

  @override
  String returnTitle(String no) {
    return '退回 $no？';
  }

  @override
  String rejectTitle(String no) {
    return '不批 $no？';
  }

  @override
  String get reasonLabel => '原因';

  @override
  String get reasonRequired => '请写原因';

  @override
  String get returnHelp => '申请人会收到通知，改好可以再送出。';

  @override
  String get rejectHelp => '这张单就结束了，申请人会收到通知。';

  @override
  String get returned => '退回了';

  @override
  String get rejected => '不批';

  @override
  String returnedBecause(String reason) {
    return '退回修改：$reason';
  }

  @override
  String rejectedBecause(String reason) {
    return '不批：$reason';
  }

  @override
  String cancelReqTitle(String no) {
    return '取消 $no？';
  }

  @override
  String get cancelReqBody => '取消之后不能恢复。';

  @override
  String get reqCancelledDone => '取消了';

  @override
  String issueDone(int count) {
    return '发出 $count 张采购单。';
  }

  @override
  String issueSkipped(String supplier, String reason) {
    return '$supplier 没发成（$reason）。';
  }

  @override
  String get issueReapproval => '价钱涨了，超过批准的总额：回到审批。';

  @override
  String get reqNeededBy => '哪天要';

  @override
  String get reqNeededByNone => '没有指定';

  @override
  String get reqSubmittedAt => '送出';

  @override
  String get reqRule => '审批规则';

  @override
  String get reqNote => '备注';

  @override
  String get reqLines => '要买的东西';

  @override
  String get reqNoLines => '还没有东西';

  @override
  String get reqAddProduct => '选商品';

  @override
  String get reqAddFreeText => '加没上架的货';

  @override
  String get reqEditHeader => '改标题、哪天要、备注';

  @override
  String reqUnpriced(int count) {
    return '$count 行没有价钱：不算进总额，批了之后要先询价。';
  }

  @override
  String reqGroupShort(String supplier, String amount) {
    return '$supplier：还差 $amount 才到最低消费';
  }

  @override
  String get qtyLess => '少一个（剩一个时 = 拿掉）';

  @override
  String get qtyMore => '多一个';

  @override
  String get freeTextHelp => '平台上找不到的货写在这里。估价可以不填：批了之后去询价。';

  @override
  String get freeTextDesc => '要什么（牌子、规格）';

  @override
  String get freeTextUnit => '单位';

  @override
  String get freeTextPrice => '估价，每个单位（可以不填）';

  @override
  String get freeTextNeedDesc => '请写要什么';

  @override
  String get freeTextNeedQty => '数量要是 1 到 100000';

  @override
  String get freeTextBadPrice => '价钱看不懂（例：12.50）';

  @override
  String get approvalSteps => '审批';

  @override
  String stepLine(int n, String who) {
    return '第 $n 层：$who';
  }

  @override
  String stepNo(int n) {
    return '第 $n 层';
  }

  @override
  String get stepCurrent => '轮到这一层';

  @override
  String get stepWaiting => '还没轮到';

  @override
  String get stepAuto => '规则自动批准';

  @override
  String get timeline => '记录';

  @override
  String get actorSystem => '系统';

  @override
  String get evCreate => '开草稿';

  @override
  String get evSubmit => '送出审批';

  @override
  String get evSubmitAuto => '送出，规则自动批准';

  @override
  String get evApprove => '批准这一层';

  @override
  String get evApproveFinal => '批准';

  @override
  String get evReturn => '退回修改';

  @override
  String get evReject => '不批';

  @override
  String get evCancel => '取消';

  @override
  String get evIssue => '发出采购单';

  @override
  String get evReapproval => '价钱涨了，重新审批';

  @override
  String get assistantTitle => '审批助手';

  @override
  String get assistantHint => '下面是系统照固定规则查到的。批不批由你决定。';

  @override
  String get assistantNoFlags => '没有发现要留意的地方';

  @override
  String get assistantAutoBlocked => '金额在自动批准的范围内，但有「要留意」的警告，所以要人批。';

  @override
  String budgetAfterLeft(String amount, String left) {
    return '这个月预算 $amount，批了这张还剩 $left';
  }

  @override
  String budgetAfterOver(String amount, String over) {
    return '这个月预算 $amount，批了这张会超 $over';
  }

  @override
  String get flagSplit => '可能拆单';

  @override
  String flagSplitBody(int count, String list, String combined, String limit) {
    return '72 小时内还有 $count 张相关的申请单：$list。加起来 $combined，超过审批限额 $limit。';
  }

  @override
  String get flagOverBudget => '超预算';

  @override
  String flagOverBudgetBody(String amount, String used, String over) {
    return '预算 $amount，已用和已承诺 $used，批了这张会超 $over。';
  }

  @override
  String get flagAboveBenchmark => '价钱比市价高';

  @override
  String flagAboveBenchmarkBody(String price, String median, String pct) {
    return '每个 $price 仙，市价（中位数）$median 仙，高 $pct%。';
  }

  @override
  String get flagAboveLastPaid => '比上次买的贵';

  @override
  String flagAboveLastPaidBody(String price, String date, String last, String pct) {
    return '每个 $price 仙，上次（$date）$last 仙，高 $pct%。';
  }

  @override
  String get flagCheaper => '别家更便宜';

  @override
  String flagCheaperBody(String supplier, String best, String chosen, String pct) {
    return '$supplier 每个 $best 仙，比现在选的 $chosen 仙便宜 $pct%。';
  }

  @override
  String get flagUnusualQty => '数量比平常多';

  @override
  String flagUnusualQtyBody(int qty, int count, int median) {
    return '这次 $qty 个，平常（$count 次的中位数）$median 个。';
  }

  @override
  String get flagNewSupplier => '新的批发商';

  @override
  String flagNewSupplierBody(String supplier) {
    return '公司没跟 $supplier 买过。';
  }

  @override
  String get flagFreeText => '有没价钱的行';

  @override
  String flagFreeTextBody(int count) {
    return '$count 行没有价钱，要先询价。';
  }

  @override
  String get aiTitle => 'AI 说明';

  @override
  String aiSuggests(String what) {
    return 'AI 建议：$what';
  }

  @override
  String get aiApprove => '可以批';

  @override
  String get aiReview => '再看一下';

  @override
  String get aiReject => '不要批';

  @override
  String get aiYouDecide => '只是建议，最后由你决定';

  @override
  String get aiWriting => 'AI 在写说明……';

  @override
  String get aiPending => 'AI 还在写，等一下再看。';

  @override
  String get aiAgain => '重新分析';

  @override
  String get aiNotConfigured => 'AI 说明还没设定（上面的警告照样可以看）';

  @override
  String get aiTooMany => 'AI 说明用太多次了，等一下再试';

  @override
  String get aiFailed => 'AI 说明写不出来，等一下再试（上面的警告照样可以看）';

  @override
  String get aiNotInPlan => '你们的方案没有 AI 说明（上面的警告照样有）';

  @override
  String get purchaseOrdersHint => '申请单批了之后，每家批发商一张采购单。批发商那边就是一张订单，照常确认、送货。';

  @override
  String get purchaseOrdersEmpty => '没有采购单';

  @override
  String poSubtitle(String supplier, String site) {
    return '$supplier → $site';
  }

  @override
  String get poCancel => '取消采购单';

  @override
  String poCancelTitle(String no) {
    return '取消 $no？';
  }

  @override
  String get poCancelHelp => '批发商会收到取消通知。申请单那几行回到「还没下单」，可以改跟别家买再发。';

  @override
  String get poCancelDone => '采购单取消了';

  @override
  String get poOrderNo => '订单号';

  @override
  String get poIssuedBy => '发出的人';

  @override
  String get poTerms => '付款';

  @override
  String get poCod => '货到付款';

  @override
  String poCreditDays(int days) {
    return '赊账 $days 天';
  }

  @override
  String get poExpected => '预计送到';

  @override
  String get poSupplierDelivered => '批发商说送到了';

  @override
  String get poClosedOos => '批发商缺货';

  @override
  String get poReceivingLater => '收货、发票和对账下一期才有。';

  @override
  String get poProgress => '批发商那边的进度';

  @override
  String get rulesHint => '申请单送出时，从上到下找第一条全部条件都符合的规则，照它的层去批。都不符合：一层，由审批人批。';

  @override
  String get rulesEmpty => '还没有规则：每张申请单都由审批人批一层。';

  @override
  String get rulesFooter => '申请人不能批自己的单；同一个人在一张单只能批一层。有「要留意」的警告时不会自动批准。';

  @override
  String get rulesSingleTier => '你们的方案每条规则只能一层。';

  @override
  String get rulesSaved => '规则存好了';

  @override
  String get ruleAdd => '加规则';

  @override
  String get ruleEdit => '改规则';

  @override
  String get ruleOrder => '顺序';

  @override
  String get ruleName => '规则名字';

  @override
  String get ruleWhen => '什么时候用';

  @override
  String get ruleWho => '谁批';

  @override
  String get ruleAny => '全部申请单';

  @override
  String ruleUpTo(String max) {
    return '$max 以下';
  }

  @override
  String ruleFrom(String min) {
    return '$min 以上';
  }

  @override
  String ruleBetween(String min, String max) {
    return '$min 到 $max';
  }

  @override
  String get ruleOverBudget => '超预算才用';

  @override
  String get ruleAuto => '自动批准';

  @override
  String ruleDeleteTitle(String name) {
    return '删除规则「$name」？';
  }

  @override
  String get rulePriority => '顺序';

  @override
  String get rulePriorityHelp => '数字小的先比。';

  @override
  String get ruleMin => '总额从（可以不填）';

  @override
  String get ruleMax => '总额到（可以不填）';

  @override
  String get ruleSites => '只管这些分店（不选 = 全部）';

  @override
  String get ruleCategories => '只管有这些分类的单（不选 = 全部）';

  @override
  String get ruleOverBudgetOnly => '超预算才用这条规则';

  @override
  String get ruleNeedsBudgetPlan => '你们的方案没有预算';

  @override
  String get ruleAutoSwitch => '自动批准（不用人批）';

  @override
  String get ruleAutoHelp => '有「要留意」的警告（例如拆单）时不会自动批准，改由审批人批。';

  @override
  String ruleStepRole(String role) {
    return '角色：$role';
  }

  @override
  String get ruleAddStep => '再加一层';

  @override
  String get ruleActive => '使用这条规则';

  @override
  String get ruleNeedName => '请填规则名字';

  @override
  String get ruleBadAmount => '金额看不懂，或「从」比「到」大';

  @override
  String get ruleNeedStep => '至少要一层';

  @override
  String get budgetsHint => '每个月给分店或分类一个数字。已送达的和已承诺的（批了还没下单、发出还没送到）算用掉；会超的申请单审批助手会标出来。';

  @override
  String get budgetsNotInPlan => '你们的方案没有预算功能。';

  @override
  String get budgetsEmpty => '这个月还没有预算';

  @override
  String get budgetsSaved => '预算存好了';

  @override
  String get budgetsFooter => '金额是货价，不含运费。这一期「已送达」看批发商按的已送达；下一期改成看收货单。';

  @override
  String get budgetAdd => '加预算';

  @override
  String budgetMonth(String month) {
    return '$month 的预算';
  }

  @override
  String get budgetScope => '管什么';

  @override
  String get budgetAmount => '预算';

  @override
  String get budgetReceived => '已送达';

  @override
  String get budgetCommitted => '已承诺';

  @override
  String get budgetRemaining => '剩下';

  @override
  String get budgetAllSites => '全部分店';

  @override
  String get budgetAllCategories => '全部分类';

  @override
  String get budgetCategory => '分类';

  @override
  String budgetOverBy(String amount) {
    return '超了 $amount';
  }

  @override
  String get budgetEditTitle => '改预算（RM）';

  @override
  String get budgetDeleteTitle => '删除这个预算？';

  @override
  String get budgetBadAmount => '金额看不懂（例：5000）';

  @override
  String get budgetDuplicate => '这个分店 + 分类已经有预算了';

  @override
  String inboxPrSubmitted(String no) {
    return '申请单 $no 等你审批';
  }

  @override
  String inboxPrSubmittedBody(String requester, String site, String amount) {
    return '$requester（$site）申请 $amount';
  }

  @override
  String inboxPrApproved(String no) {
    return '申请单 $no 批准了';
  }

  @override
  String inboxPrReturned(String no) {
    return '申请单 $no 退回修改';
  }

  @override
  String inboxPrRejected(String no) {
    return '申请单 $no 没有批准';
  }

  @override
  String inboxPrReason(String by, String reason) {
    return '$by：$reason';
  }

  @override
  String inboxPoIssued(String no) {
    return '申请单 $no 的采购单发出了';
  }

  @override
  String inboxPoBlocked(String no) {
    return '申请单 $no 有采购单没发出去';
  }

  @override
  String get inboxPoBlockedReapproval => '价钱涨了，要重新审批';

  @override
  String inboxPoBlockedSupplier(String supplier, String po) {
    return '$supplier 说缺货，$po 取消了';
  }

  @override
  String get inboxPoBlockedSkipped => '有批发商没发成，请打开申请单看';

  @override
  String get errStateChanged => '这张单的状态变了，请重新整理';

  @override
  String get errReqEmpty => '申请单是空的';

  @override
  String get errReqProblems => '有几行有问题，改好才能送出';

  @override
  String get errPriceChanged => '价钱刚改了，请再看一次总额';

  @override
  String errNoApprover(String step) {
    return '第 $step 层找不到能批的人，请 admin 看审批规则和成员';
  }

  @override
  String get errStepDecided => '这一层已经有人批了';

  @override
  String get errApproveOwn => '不能批自己的申请单';

  @override
  String get errApprovedStep => '你已经批过这张单的另一层';

  @override
  String get errNeedReason => '请写原因';

  @override
  String get errInvalidRules => '规则有地方不对，请检查';

  @override
  String get errLocked => '看不到这家批发商的价钱（公司方案停了？）';

  @override
  String get errUsePo => '这张订单是采购单：请在采购单那里取消';

  @override
  String get navReceiving => '收货';

  @override
  String get navInvoices => '发票和对账';

  @override
  String get navSuppliers => '供应商和记账';

  @override
  String get navStatements => '月结单和付款';

  @override
  String get recvHint => '批发商确认了的采购单。货到了在这里开收货单：可以分几次收，坏的、送错的可以拒收。';

  @override
  String get recvFilterOpen => '等收货';

  @override
  String get recvFilterDone => '已收完';

  @override
  String get recvEmpty => '没有等收货的采购单';

  @override
  String get recvEmptyDone => '还没有收完的采购单';

  @override
  String get recvColReceived => '已收货';

  @override
  String recvProgress(String received, String total) {
    return '$received / $total';
  }

  @override
  String get recvReceive => '收货';

  @override
  String recvTitle(String no) {
    return '收货 $no';
  }

  @override
  String get recvNotAllowed => '这张采购单现在不能收货（批发商还没确认、已经收完，或你管不到这个分店）。';

  @override
  String get recvLinesTitle => '这次到了什么';

  @override
  String get recvAllArrived => '全部到齐';

  @override
  String get recvDoNo => '送货单号码（可不填）';

  @override
  String get recvNote => '备注（可不填）';

  @override
  String get recvConfirm => '确认收货';

  @override
  String get recvFinal => '送出后不能改；写错了请管理员作废再开。';

  @override
  String get recvNeedReason => '拒收的要选原因';

  @override
  String get recvDone => '收货单开好了';

  @override
  String recvLineInfo(int qty, String unit, int received, int remaining) {
    return '订 $qty $unit · 已到 $received · 还差 $remaining';
  }

  @override
  String get recvArrived => '到了';

  @override
  String get recvRejected => '拒收';

  @override
  String get recvReason => '拒收原因';

  @override
  String recvVoidTitle(String no) {
    return '作废收货单 $no？';
  }

  @override
  String get recvVoidHelp => '作废后数量退回去，可以重新收。批准过的发票用到的数量不能作废。';

  @override
  String get recvVoidDone => '收货单作废了';

  @override
  String get recvReceipts => '收货单';

  @override
  String get recvColGrn => '收货单号';

  @override
  String get recvColWhen => '时间';

  @override
  String get recvColBy => '谁收的';

  @override
  String get recvColItems => '收了什么';

  @override
  String get recvVoided => '已作废';

  @override
  String get recvAuto => '系统自动';

  @override
  String recvLineRejected(String name, int accepted, int rejected, String reason) {
    return '$name：接受 $accepted，拒收 $rejected（$reason）';
  }

  @override
  String recvLineAccepted(String name, int n) {
    return '$name：接受 $n';
  }

  @override
  String get recvVoid => '作废';

  @override
  String get rejectDamaged => '坏了 / 压坏';

  @override
  String get rejectWrongItem => '送错货';

  @override
  String get rejectExpired => '过期';

  @override
  String get rejectQuality => '品质不对';

  @override
  String get rejectOther => '其他';

  @override
  String get invHint => '批发商的发票。系统已经跟采购单、收货单逐行对过：对得上的可以直接批，对不上的请先看清楚。';

  @override
  String get invEmpty => '没有发票';

  @override
  String get invColNo => '发票号码';

  @override
  String get invColMatch => '对账';

  @override
  String get invColDue => '到期日';

  @override
  String invExceptionLines(int n) {
    return '$n 行对不上';
  }

  @override
  String invApproveTitle(String no) {
    return '批准发票 $no？';
  }

  @override
  String get invApproveExceptionHelp => '这张发票跟采购单或收货数量不一样。要批准请写下原因（例如：批发商已经补送）。';

  @override
  String invApproveBody(String amount, String date) {
    return '金额 $amount，$date 到期。批准后会列进月结单。';
  }

  @override
  String get invApprove => '批准';

  @override
  String get invApproved => '发票批准了';

  @override
  String invDisputeTitle(String no) {
    return '对发票 $no 有疑问？';
  }

  @override
  String get invDisputeHelp => '写下哪里不对。批发商会收到通知，要作废后重开。';

  @override
  String get invDisputed => '已经通知批发商';

  @override
  String get invDispute => '有疑问';

  @override
  String invTitle(String no) {
    return '发票 $no';
  }

  @override
  String invSubtitle(String supplier, String po) {
    return '$supplier · 采购单 $po';
  }

  @override
  String invBreakdown(String goods, String shipping, String tax) {
    return '货 $goods + 运费 $shipping + 税 $tax';
  }

  @override
  String get invDate => '发票日期';

  @override
  String get invApprovedBy => '批准';

  @override
  String get invExceptionNote => '批准原因';

  @override
  String get invDisputeReason => '疑问';

  @override
  String get invVoidReason => '作废原因';

  @override
  String get invMatchTitle => '三方对账：采购单 / 收货 / 发票';

  @override
  String get invColOrdered => '订的';

  @override
  String get invColReceived => '收的';

  @override
  String get invColInvoiced => '开票';

  @override
  String get invColPoPrice => '采购单价';

  @override
  String get invColPrice => '发票单价';

  @override
  String get invColResult => '结果';

  @override
  String invShippingOver(String invoiced, String allowed) {
    return '运费开了 $invoiced，采购单只剩 $allowed 可以开（运费只算一次）。';
  }

  @override
  String get invMatchFooter => '「开票」括号里的是别张发票已经开过的数量。超过公司设定的容许差额才算对不上。';

  @override
  String get invStDraft => '草稿';

  @override
  String get invStSubmitted => '已送出';

  @override
  String get invStMatched => '对得上';

  @override
  String get invStException => '对不上';

  @override
  String get invStApproved => '已批准';

  @override
  String get invStDisputed => '有疑问';

  @override
  String get invStPaid => '已付清';

  @override
  String get invStVoid => '已作废';

  @override
  String get matchMatched => '对得上';

  @override
  String get matchPrice => '单价偏高';

  @override
  String get matchQty => '数量多过收的';

  @override
  String get matchNotReceived => '还没收货';

  @override
  String get matchNotOrdered => '采购单没有这一行';

  @override
  String get creditHint => '每一家买过的批发商：货到付款，还是记账几天。记账要批发商同意才生效；平台不经手货款。';

  @override
  String get creditEmpty => '还没有跟批发商买过东西';

  @override
  String get creditColTerms => '付款条件';

  @override
  String get creditColLimit => '额度';

  @override
  String get creditColUsed => '已经欠';

  @override
  String get creditColPending => '申请';

  @override
  String creditPoCount(int n) {
    return '$n 张采购单';
  }

  @override
  String get creditNoLimit => '不限';

  @override
  String creditPending(int days, String limit) {
    return '等回复：$days 天，额度 $limit';
  }

  @override
  String get creditDeclined => '批发商不同意';

  @override
  String get creditRevokedState => '已取消记账';

  @override
  String get creditChange => '改条件';

  @override
  String get creditRequest => '申请记账';

  @override
  String get creditRevoke => '取消记账';

  @override
  String get creditFooter => '「已经欠」= 已批准还没付清的发票 + 发出了还没开发票的采购单。超过额度时，新的采购单发不出去。';

  @override
  String get creditRequested => '申请送给批发商了';

  @override
  String creditRevokeTitle(String name) {
    return '取消跟 $name 的记账？';
  }

  @override
  String get creditRevokeBody => '之后发的采购单改成货到付款；已经发的照原来的天数。';

  @override
  String get creditRevoked => '记账取消了';

  @override
  String creditRequestTitle(String name) {
    return '向 $name 申请记账';
  }

  @override
  String get creditRequestHelp => '批发商同意以前照现在的条件。批发商可以改天数和额度。';

  @override
  String creditDaysOption(int days) {
    return '$days 天';
  }

  @override
  String get creditLimitLabel => '额度（可不填）';

  @override
  String get creditLimitHelp => '不填 = 不限';

  @override
  String get creditSend => '送出申请';

  @override
  String get stmtHint => '每个月每家批发商一张：已经批准、还没付清的发票。钱是公司自己转给批发商的，这里只是记录；批发商确认收到才算付了。';

  @override
  String get stmtEmpty => '还没有月结单（每月 1 号开上个月的）';

  @override
  String get stmtColNo => '月结单号';

  @override
  String get stmtColMonth => '月份';

  @override
  String get stmtColTotal => '总额';

  @override
  String get stmtColDue => '还欠';

  @override
  String get stmtSettled => '已付清';

  @override
  String get stmtOpen => '还没付清';

  @override
  String stmtSubtitle(String supplier, String month) {
    return '$supplier · $month';
  }

  @override
  String stmtTotals(String total, String paid) {
    return '总额 $total，已付 $paid';
  }

  @override
  String get stmtInvoices => '这张月结单的发票';

  @override
  String get payTitle => '付款记录';

  @override
  String get payEmpty => '还没有付款记录';

  @override
  String get payColDate => '付款日期';

  @override
  String get payColReference => '参考号';

  @override
  String payUnallocated(String amount) {
    return '多付了 $amount';
  }

  @override
  String get payFooter => '平台不经手货款。批发商按「确认收到」之后，才会从最早到期的发票开始扣。';

  @override
  String get payRecorded => '记下了，等批发商确认';

  @override
  String get payRecord => '记录付款';

  @override
  String payRecordTitle(String name) {
    return '记录付给 $name 的款';
  }

  @override
  String get payRecordHelp => '请先用银行转给批发商，再在这里记下来。批发商确认收到才算。';

  @override
  String get payReferenceHelp => '例如银行转账的参考号';

  @override
  String get payStRecorded => '等批发商确认';

  @override
  String get payStConfirmed => '批发商确认收到';

  @override
  String get payStDisputed => '批发商说没收到';

  @override
  String get poColReceived => '收 / 拒';

  @override
  String get poColInvoiced => '开票';

  @override
  String get poCloseShort => '剩下的不要了';

  @override
  String poCloseShortTitle(String no) {
    return '$no：剩下的不要了？';
  }

  @override
  String get poCloseShortHelp => '还没到的货不再等，采购单当作收完。批发商会收到通知。';

  @override
  String get poCloseShortDone => '采购单当作收完了';

  @override
  String get poClose => '关掉采购单';

  @override
  String poCloseTitle(String no) {
    return '关掉 $no？';
  }

  @override
  String get poCloseHelp => '已经收完的采购单不再等发票（例如批发商不开发票）。请写原因。';

  @override
  String get poCloseDone => '采购单关了';

  @override
  String get poInvoices => '发票';

  @override
  String get poShortClosed => '剩下的不要了';

  @override
  String poReceivedValue(String amount) {
    return '已收货 $amount';
  }

  @override
  String get poLinesFooter => '「收 / 拒」是收货单接受和拒收的数量；「开票」是批发商已经开发票的数量。';

  @override
  String get homeToReceive => '等收货';

  @override
  String get homeInvoicesToReview => '发票等批准';

  @override
  String get homeStatementsDue => '月结单还没付清';

  @override
  String inboxInvoiceSubmitted(String no) {
    return '发票 $no 等批准';
  }

  @override
  String inboxInvoiceBody(String supplier, String amount, String po) {
    return '$supplier，$amount，采购单 $po';
  }

  @override
  String inboxInvoiceException(String no) {
    return '发票 $no 对不上';
  }

  @override
  String inboxInvoiceDue(String no) {
    return '发票 $no 快到期了';
  }

  @override
  String inboxInvoiceDueBody(String supplier, String amount, String date) {
    return '$supplier，还欠 $amount，$date 到期';
  }

  @override
  String inboxStatement(String no) {
    return '月结单 $no';
  }

  @override
  String inboxStatementBody(String supplier, String amount) {
    return '$supplier，还欠 $amount';
  }

  @override
  String inboxCreditDecided(String supplier) {
    return '$supplier 回复了记账申请';
  }

  @override
  String inboxCreditApproved(int days) {
    return '同意：$days 天';
  }

  @override
  String get inboxCreditDeclined => '不同意，照原来的条件';

  @override
  String get inboxCreditRevoked => '取消了记账';

  @override
  String inboxPaymentConfirmed(String supplier, String amount) {
    return '$supplier 确认收到 $amount';
  }

  @override
  String inboxPaymentDisputed(String supplier, String amount) {
    return '$supplier 说没收到 $amount';
  }

  @override
  String inboxAutoReceived(String po) {
    return '$po 已自动当成收到';
  }

  @override
  String inboxAutoReceivedBody(String site) {
    return '$site 超过期限没有开收货单';
  }

  @override
  String get errOverReceipt => '收的数量超过订的了，请重新看一下';

  @override
  String get errNothingToInvoice => '没有可以开发票的数量';

  @override
  String get errDuplicateInvoiceNo => '这个发票号码用过了';

  @override
  String get errInvoiceState => '这张发票的状态变了，请重新整理';

  @override
  String get errInvalidDays => '天数只能选 7、14、30、45、60';

  @override
  String get errInvalidAmount => '金额不对';

  @override
  String get navRfqs => '询价';

  @override
  String get rfqsHint => '没上架的货、大量的货：邀请批发商报价或竞价，并排比较，选好了变成采购单。';

  @override
  String get rfqNew => '开新询价';

  @override
  String get rfqsEmpty => '还没有询价';

  @override
  String get colRfq => '询价';

  @override
  String get colQuotes => '报价';

  @override
  String get colDeadline => '截止';

  @override
  String rfqQuoteCount(int n, int m) {
    return '$n / $m 家';
  }

  @override
  String rfqStartsAt(String time) {
    return '$time 开始';
  }

  @override
  String get rfqAwardPending => '中标等审批';

  @override
  String get rfqStDraft => '草稿';

  @override
  String get rfqStScheduled => '还没开始';

  @override
  String get rfqStOpen => '进行中';

  @override
  String get rfqStClosed => '已截止';

  @override
  String get rfqStAwarded => '已选中标';

  @override
  String get rfqStCancelled => '已取消';

  @override
  String get rfqKindQuotation => '公开报价';

  @override
  String get rfqKindSealed => '密封报价';

  @override
  String get rfqKindAuction => '限时竞价';

  @override
  String get rfqKindQuotationHelp => '批发商一报价你就看得到，随时可以还价、选中标。';

  @override
  String get rfqKindSealedHelp => '截止之前谁都看不到价钱（只知道几家报了），截止时一起打开。比较公平。';

  @override
  String get rfqKindAuctionHelp => '在限定的时间里，批发商互相压价：每次出价要比上一次低，看得到自己的名次。结束后选最低的。';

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
  String get rfqEditTitle => '改询价草稿';

  @override
  String get rfqEditHint => '先存成草稿，再邀请批发商、发出。发出之后不能改内容。';

  @override
  String get rfqSecBasics => '基本资料';

  @override
  String get rfqFieldTitle => '标题';

  @override
  String get rfqFieldSite => '送到哪个分店';

  @override
  String get rfqFieldNeededBy => '哪天要用';

  @override
  String get rfqFieldKind => '方式';

  @override
  String get rfqAuctionNeedsPlan => '限时竞价要 Pro 以上的方案。';

  @override
  String get rfqSecAuction => '竞价时间和规则';

  @override
  String get rfqSecDeadline => '截止时间';

  @override
  String get rfqFieldDeadline => '报价截止';

  @override
  String get rfqFieldStarts => '竞价开始';

  @override
  String get rfqFieldEnds => '竞价结束';

  @override
  String get rfqFieldDecrement => '每次至少降（%）';

  @override
  String get rfqFieldExtend => '最后几分钟出价就延长';

  @override
  String get rfqRuleOwn => '比自己上一次低就可以';

  @override
  String get rfqRuleBest => '一定要比现在最低的低';

  @override
  String get rfqShowRank => '让批发商看到自己的名次';

  @override
  String get rfqShowBest => '让批发商看到现在的最低总价';

  @override
  String get rfqShowBestHelp => '只有金额，不会显示是哪一家。';

  @override
  String get rfqTimeHelp => '时间用马来西亚时间，格式 2026-12-05 17:00。';

  @override
  String get rfqSecLines => '要的货';

  @override
  String get rfqLinesHelp => '一行一样货。写清楚规格，批发商才报得准。';

  @override
  String get rfqLineDescription => '货品';

  @override
  String get rfqLineSpec => '规格（可不填）';

  @override
  String get rfqLineQty => '数量';

  @override
  String get rfqLineUnit => '单位';

  @override
  String get rfqLinePack => '每单位几个';

  @override
  String get rfqLineTarget => '心里的价钱 (RM)';

  @override
  String get rfqLineRemove => '拿掉这一行';

  @override
  String get rfqLineAdd => '加一行';

  @override
  String get rfqTargetHelp => '心里的价钱只有自己公司看得到，批发商永远看不到。';

  @override
  String get rfqSecTerms => '条件';

  @override
  String get rfqFieldCredit => '想要记账几天';

  @override
  String get rfqFieldNotes => '给批发商的备注';

  @override
  String get rfqSaveDraft => '存草稿';

  @override
  String get rfqSaveHelp => '存好之后去邀请批发商，再发出。';

  @override
  String get rfqSaved => '草稿存好了';

  @override
  String rfqErrLine(int n) {
    return '第 $n 行：要有货品名字和数量';
  }

  @override
  String get rfqErrTitle => '请写标题';

  @override
  String get rfqErrSite => '请选分店';

  @override
  String get rfqErrDate => '日期格式不对（例如 2026-12-09）';

  @override
  String get rfqErrDateTime => '时间格式不对（例如 2026-12-05 17:00）';

  @override
  String get rfqPublishTitle => '发出这张询价？';

  @override
  String rfqPublishBody(int n) {
    return '会通知 $n 家批发商。发出之后不能改内容。';
  }

  @override
  String get rfqPublish => '发出';

  @override
  String get rfqPublished => '发出了，已通知批发商';

  @override
  String get rfqCloseTitle => '现在就截止？';

  @override
  String get rfqCloseBody => '截止之后批发商不能再报价。';

  @override
  String get rfqCloseNow => '现在截止';

  @override
  String get rfqClosedDone => '截止了';

  @override
  String get rfqReopenTitle => '重开一轮';

  @override
  String get rfqReopenHelp => '给新的截止时间（马来西亚时间）。最多 3 轮。';

  @override
  String get rfqReopened => '重开了，已通知批发商';

  @override
  String get rfqReopen => '重开一轮';

  @override
  String rfqCancelTitle(String no) {
    return '取消 $no？';
  }

  @override
  String get rfqCancelHelp => '报过价的批发商会收到通知。';

  @override
  String get rfqCancelled => '询价取消了';

  @override
  String get rfqCancel => '取消询价';

  @override
  String get rfqInvitesSaved => '邀请名单存好了';

  @override
  String get rfqCounterSent => '还价送出了';

  @override
  String get rfqAwardTitle => '选中标？';

  @override
  String rfqAwardBody(int lines, int suppliers, String total) {
    return '$lines 行给 $suppliers 家，共 $total。会开一张中标申请单走公司的审批，批准后直接发采购单。';
  }

  @override
  String get rfqAward => '选中标';

  @override
  String rfqAwardAuto(String pr) {
    return '$pr 已自动批准，采购单发出了';
  }

  @override
  String rfqAwardSent(String pr) {
    return '$pr 送去审批了';
  }

  @override
  String get rfqEdit => '改草稿';

  @override
  String get rfqInvite => '邀请批发商';

  @override
  String rfqDays(int n) {
    return '$n 天';
  }

  @override
  String get rfqRound => '第几轮';

  @override
  String get rfqFromPr => '来自申请单';

  @override
  String get rfqCreatedBy => '建立的人';

  @override
  String get rfqClosesIn => '离截止还有';

  @override
  String get rfqDraftHelp => '这还是草稿：邀请批发商之后按「发出」。';

  @override
  String rfqCancelReason(String reason) {
    return '取消原因：$reason';
  }

  @override
  String rfqSealedBanner(int n) {
    return '密封报价：截止之前看不到价钱。已经有 $n 家报价。';
  }

  @override
  String rfqBasicBanner(int n, int m) {
    return '$m 家里有 $n 家报了价。价钱只有公司管理员和财务看得到。';
  }

  @override
  String get rfqAwardedTo => '给了谁';

  @override
  String rfqQty(int qty, String unit) {
    return '$qty $unit';
  }

  @override
  String rfqQtyPack(int qty, String unit, int pack) {
    return '$qty $unit（每$unit $pack 个）';
  }

  @override
  String get rfqSecInvites => '邀请的批发商';

  @override
  String get rfqInvitesEmpty => '还没邀请人';

  @override
  String get rfqColQuote => '报价总额';

  @override
  String get rfqColTerms => '交货 / 付款';

  @override
  String get rfqQuotedHidden => '报了（截止才看得到）';

  @override
  String rfqTermsLead(int n) {
    return '$n 天送到';
  }

  @override
  String rfqTermsCredit(int n) {
    return '记账 $n 天';
  }

  @override
  String get rfqCod => '货到付款';

  @override
  String get rfqSecTimeline => '记录';

  @override
  String get rfqEvCreated => '开了询价';

  @override
  String get rfqEvPublished => '发出';

  @override
  String get rfqEvInvited => '加邀请';

  @override
  String get rfqEvBid => '报价';

  @override
  String get rfqEvWithdrawn => '撤回报价';

  @override
  String get rfqEvDeclined => '不报价';

  @override
  String get rfqEvCounterSent => '还价';

  @override
  String get rfqEvCounterAccepted => '接受还价';

  @override
  String get rfqEvCounterRejected => '不接受还价';

  @override
  String get rfqEvCounterExpired => '还价过期';

  @override
  String get rfqEvAuctionStarted => '竞价开始';

  @override
  String get rfqEvAuctionBid => '出价';

  @override
  String get rfqEvExtended => '自动延长';

  @override
  String get rfqEvClosed => '截止';

  @override
  String get rfqEvReopened => '重开一轮';

  @override
  String get rfqEvCancelled => '取消';

  @override
  String get rfqEvAwardProposed => '选中标（等审批）';

  @override
  String get rfqEvAwarded => '中标，采购单发出';

  @override
  String get rfqEvAwardRejected => '中标没有批准';

  @override
  String rfqAwardApproved(String names, String total) {
    return '已选中标：$names，共 $total。';
  }

  @override
  String rfqAwardRejected(String pr) {
    return '中标申请单 $pr 没有批准，可以重新选。';
  }

  @override
  String rfqAwardWaiting(String pr, String names, String total) {
    return '中标申请单 $pr 在等审批：$names，共 $total。';
  }

  @override
  String get rfqMonitorTitle => '竞价实时看板';

  @override
  String get rfqLive => '进行中';

  @override
  String get rfqStartsIn => '离开始还有';

  @override
  String get rfqEndsIn => '离结束还有';

  @override
  String get rfqEnded => '结束了';

  @override
  String get rfqBestTotal => '现在最低总价';

  @override
  String get rfqBidders => '出价的批发商';

  @override
  String get rfqBidCount => '出价次数';

  @override
  String get rfqExtensions => '延长次数';

  @override
  String rfqAuctionRules(String pct, int minutes, String rule) {
    return '每次至少降 $pct%；最后 $minutes 分钟有人出价就延长 $minutes 分钟；$rule。';
  }

  @override
  String get rfqRanking => '现在的名次';

  @override
  String get rfqNoBidsYet => '还没有人出价';

  @override
  String get rfqBidLog => '最近的出价';

  @override
  String get rfqCannotSupply => '不能供';

  @override
  String get rfqLowest => '最低';

  @override
  String rfqLineTotal(String total) {
    return '这一行 $total';
  }

  @override
  String rfqPerPiece(String sen) {
    return '每个 $sen 仙';
  }

  @override
  String rfqAlt(String desc) {
    return '替代品：$desc';
  }

  @override
  String get rfqBidAwarded => '中标';

  @override
  String get rfqBidNotAwarded => '没中';

  @override
  String get rfqSourceBuyer => '买方录入';

  @override
  String get rfqSourceCounter => '还价后';

  @override
  String get rfqCounterWaiting => '还价等回复';

  @override
  String get rfqGoods => '货价';

  @override
  String get rfqShipping => '运费';

  @override
  String get rfqTotal => '总额';

  @override
  String get rfqLeadTime => '几天送到';

  @override
  String get rfqCreditTerms => '付款';

  @override
  String get rfqSecCompare => '报价比较';

  @override
  String get rfqCompareHelp => '每一行按一下选要跟哪一家买（可以不同行给不同家），或用下面的按钮一键选。';

  @override
  String get rfqCompareReadOnly => '每一行最低的价钱标了出来。';

  @override
  String rfqBestSingle(String total) {
    return '一家全包最便宜 $total';
  }

  @override
  String rfqBestSplit(String total) {
    return '每行选最便宜 $total';
  }

  @override
  String get rfqPickHint => '还没选';

  @override
  String rfqPicked(int n, int m, String total) {
    return '选了 $n / $m 行，共 $total（含运费）';
  }

  @override
  String get rfqAwardHelp => '中标也要走公司的审批；从已批准的申请单来、又没超过批准金额的会自动批准。';

  @override
  String rfqTargetIs(String price) {
    return '心里的价钱 $price';
  }

  @override
  String get rfqCounter => '还价';

  @override
  String rfqCounterLeft(int n) {
    return '还价（还可以 $n 次）';
  }

  @override
  String get rfqCounterNone => '不能再还价';

  @override
  String get rfqInviteTitle => '邀请批发商';

  @override
  String get rfqInviteHelp => '送这一区、有卖这些货的排在前面。只能邀请已经审核通过的批发商。';

  @override
  String get rfqInviteHelpLive => '已经发出了：只能再加人，不能拿掉。新加的会马上收到通知。';

  @override
  String get rfqSuggestDelivers => '送这一区';

  @override
  String get rfqSuggestNoDelivery => '平常不送这一区';

  @override
  String rfqSuggestMatched(int n) {
    return '有卖 $n 样';
  }

  @override
  String get rfqSuggestBought => '买过';

  @override
  String rfqInviteSave(int n) {
    return '邀请这 $n 家';
  }

  @override
  String rfqCounterTitle(String name) {
    return '向 $name 还价';
  }

  @override
  String get rfqCounterHelp => '只填要改的行。对方可以接受（变成新的报价）或不接受，48 小时没回就过期。';

  @override
  String rfqCounterNow(String price) {
    return '现在报 $price';
  }

  @override
  String get rfqCounterPrice => '你的价钱';

  @override
  String get rfqCounterMessage => '留言（可不填）';

  @override
  String get rfqCounterNeedPrice => '至少填一行的价钱';

  @override
  String get rfqCounterSend => '送出还价';

  @override
  String get rfqFromRequisition => '开询价';

  @override
  String get rfqFromRequisitionDone => '询价草稿开好了';

  @override
  String get reqFromRfq => '询价中标';

  @override
  String get errRfqNotOpen => '这张询价已经截止了';

  @override
  String get errRfqState => '这张询价的状态变了，请重新整理';

  @override
  String get errRfqSealed => '密封报价：截止之前看不到';

  @override
  String get errAuctionNeedsTwo => '竞价至少要邀请两家批发商';

  @override
  String get errAuctionWindow => '竞价要在将来开始，长度 15 分钟到 7 天';

  @override
  String get errQuoteDeadline => '截止时间要在将来';

  @override
  String get errRfqInvites => '还没邀请批发商';

  @override
  String get errRfqLines => '至少要有一行货';

  @override
  String get errCounterLimit => '这一家已经还过最多次数了';

  @override
  String get errCounterNotAllowed => '现在不能还价';

  @override
  String get errInvalidAward => '选的报价不能中标了（可能改过、撤回了），请重新整理';

  @override
  String get errNoSourcingLines => '这张申请单没有要找货的行';

  @override
  String inboxRfqBid(String no) {
    return '$no 收到报价';
  }

  @override
  String inboxRfqBidBody(String name, String total) {
    return '$name 报价 $total';
  }

  @override
  String inboxRfqBidSealed(String name) {
    return '$name 报价了（截止后一起打开）';
  }

  @override
  String inboxRfqCounterAccepted(String name, String total) {
    return '$name 接受了还价，新总额 $total';
  }

  @override
  String inboxRfqCounterRejected(String name) {
    return '$name 不接受还价';
  }

  @override
  String inboxRfqClosed(String no) {
    return '$no 截止了';
  }

  @override
  String inboxRfqClosedBody(int n) {
    return '收到 $n 份报价，可以比较、选中标了';
  }

  @override
  String inboxRfqAwardRejected(String pr) {
    return '中标申请单 $pr 没有批准，可以重新选';
  }
}
