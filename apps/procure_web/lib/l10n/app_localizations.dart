import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ms.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of L10n
/// returned by `L10n.of(context)`.
///
/// Applications need to include `L10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: L10n.localizationsDelegates,
///   supportedLocales: L10n.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the L10n.supportedLocales
/// property.
abstract class L10n {
  L10n(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static L10n of(BuildContext context) {
    return Localizations.of<L10n>(context, L10n)!;
  }

  static const LocalizationsDelegate<L10n> delegate = _L10nDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en'), Locale('ms'), Locale('zh')];

  /// No description provided for @appTitle.
  ///
  /// In zh, this message translates to:
  /// **'新山批发 · 公司采购'**
  String get appTitle;

  /// No description provided for @language.
  ///
  /// In zh, this message translates to:
  /// **'语言'**
  String get language;

  /// No description provided for @signOut.
  ///
  /// In zh, this message translates to:
  /// **'登出'**
  String get signOut;

  /// No description provided for @retry.
  ///
  /// In zh, this message translates to:
  /// **'再试一次'**
  String get retry;

  /// No description provided for @cancel.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In zh, this message translates to:
  /// **'保存'**
  String get save;

  /// No description provided for @saved.
  ///
  /// In zh, this message translates to:
  /// **'已保存'**
  String get saved;

  /// No description provided for @confirm.
  ///
  /// In zh, this message translates to:
  /// **'确定'**
  String get confirm;

  /// No description provided for @edit.
  ///
  /// In zh, this message translates to:
  /// **'修改'**
  String get edit;

  /// No description provided for @back.
  ///
  /// In zh, this message translates to:
  /// **'返回'**
  String get back;

  /// No description provided for @copied.
  ///
  /// In zh, this message translates to:
  /// **'已复制：{text}'**
  String copied(String text);

  /// No description provided for @demoBanner.
  ///
  /// In zh, this message translates to:
  /// **'示范模式：资料是样本，按了不会真的改服务器'**
  String get demoBanner;

  /// No description provided for @errNetwork.
  ///
  /// In zh, this message translates to:
  /// **'连不上服务器，请检查网络'**
  String get errNetwork;

  /// No description provided for @errAuth.
  ///
  /// In zh, this message translates to:
  /// **'验证码不对，或者登录过期了'**
  String get errAuth;

  /// No description provided for @errNotAllowed.
  ///
  /// In zh, this message translates to:
  /// **'没有权限（你的角色不能做这个）'**
  String get errNotAllowed;

  /// No description provided for @errRoleMismatch.
  ///
  /// In zh, this message translates to:
  /// **'批发商的账号不能当公司成员'**
  String get errRoleMismatch;

  /// No description provided for @errCompanyNotFound.
  ///
  /// In zh, this message translates to:
  /// **'找不到这家公司'**
  String get errCompanyNotFound;

  /// No description provided for @errCompanySuspended.
  ///
  /// In zh, this message translates to:
  /// **'公司已停权，请联络我们的客服'**
  String get errCompanySuspended;

  /// No description provided for @errPlanInactive.
  ///
  /// In zh, this message translates to:
  /// **'公司方案停了，请先付款'**
  String get errPlanInactive;

  /// No description provided for @errPlanFeature.
  ///
  /// In zh, this message translates to:
  /// **'你们的方案没有这个功能'**
  String get errPlanFeature;

  /// No description provided for @errPlanLimitSites.
  ///
  /// In zh, this message translates to:
  /// **'方案最多 {max} 个分店，请换方案'**
  String errPlanLimitSites(String max);

  /// No description provided for @errPlanLimitUsers.
  ///
  /// In zh, this message translates to:
  /// **'方案最多 {max} 个用户（成员 + 邀请），请换方案'**
  String errPlanLimitUsers(String max);

  /// No description provided for @errLastAdmin.
  ///
  /// In zh, this message translates to:
  /// **'公司至少要有一个管理员'**
  String get errLastAdmin;

  /// No description provided for @errSiteOpenDocuments.
  ///
  /// In zh, this message translates to:
  /// **'这个分店还有没完成的单，不能封存'**
  String get errSiteOpenDocuments;

  /// No description provided for @errNotFound.
  ///
  /// In zh, this message translates to:
  /// **'找不到（可能已经被别人改了）'**
  String get errNotFound;

  /// No description provided for @errAlreadyMember.
  ///
  /// In zh, this message translates to:
  /// **'这个号码已经是成员了'**
  String get errAlreadyMember;

  /// No description provided for @errSsmRegistered.
  ///
  /// In zh, this message translates to:
  /// **'这个 SSM 号码已经注册过了'**
  String get errSsmRegistered;

  /// No description provided for @errInvalidZone.
  ///
  /// In zh, this message translates to:
  /// **'请选送货区'**
  String get errInvalidZone;

  /// No description provided for @errInvalidValue.
  ///
  /// In zh, this message translates to:
  /// **'资料不对，请检查一下'**
  String get errInvalidValue;

  /// No description provided for @errNothingDue.
  ///
  /// In zh, this message translates to:
  /// **'没有要付的'**
  String get errNothingDue;

  /// No description provided for @errPaymentNotConfigured.
  ///
  /// In zh, this message translates to:
  /// **'网上付款还没开通，请用银行转账（账单上有资料）'**
  String get errPaymentNotConfigured;

  /// No description provided for @errGateway.
  ///
  /// In zh, this message translates to:
  /// **'付款网关暂时用不了，请等一下再试'**
  String get errGateway;

  /// No description provided for @errTooManyPayments.
  ///
  /// In zh, this message translates to:
  /// **'开太多付款页了，请等一下'**
  String get errTooManyPayments;

  /// No description provided for @errUseRequisition.
  ///
  /// In zh, this message translates to:
  /// **'公司分店要开申请单才能下单'**
  String get errUseRequisition;

  /// No description provided for @errUnknown.
  ///
  /// In zh, this message translates to:
  /// **'出错了（{code}）'**
  String errUnknown(String code);

  /// No description provided for @loginTitle.
  ///
  /// In zh, this message translates to:
  /// **'公司采购登录'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'用手机号和验证码登录。公司的成员、还没有公司的人都可以（登录后注册公司）。'**
  String get loginSubtitle;

  /// No description provided for @phoneLabel.
  ///
  /// In zh, this message translates to:
  /// **'手机号'**
  String get phoneLabel;

  /// No description provided for @phoneInvalid.
  ///
  /// In zh, this message translates to:
  /// **'请输入马来西亚手机号，例如 012-345 6789'**
  String get phoneInvalid;

  /// No description provided for @sendCode.
  ///
  /// In zh, this message translates to:
  /// **'发验证码'**
  String get sendCode;

  /// No description provided for @otpTitle.
  ///
  /// In zh, this message translates to:
  /// **'输入验证码'**
  String get otpTitle;

  /// No description provided for @otpSentTo.
  ///
  /// In zh, this message translates to:
  /// **'验证码已发到 {phone}'**
  String otpSentTo(String phone);

  /// No description provided for @otpLogin.
  ///
  /// In zh, this message translates to:
  /// **'登录'**
  String get otpLogin;

  /// No description provided for @otpResend.
  ///
  /// In zh, this message translates to:
  /// **'重新发送'**
  String get otpResend;

  /// No description provided for @otpResendIn.
  ///
  /// In zh, this message translates to:
  /// **'{seconds} 秒后可以重新发送'**
  String otpResendIn(int seconds);

  /// No description provided for @changePhone.
  ///
  /// In zh, this message translates to:
  /// **'换号码'**
  String get changePhone;

  /// No description provided for @loadingContext.
  ///
  /// In zh, this message translates to:
  /// **'正在读取资料…'**
  String get loadingContext;

  /// No description provided for @deniedTitle.
  ///
  /// In zh, this message translates to:
  /// **'这个账号是批发商'**
  String get deniedTitle;

  /// No description provided for @deniedBody.
  ///
  /// In zh, this message translates to:
  /// **'公司采购网页给公司的员工用。批发商请用手机 App 接单。'**
  String get deniedBody;

  /// No description provided for @regTitle.
  ///
  /// In zh, this message translates to:
  /// **'注册公司'**
  String get regTitle;

  /// No description provided for @regSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'你还不是任何公司的成员。注册公司（你会是管理员），或者请公司的管理员用你的手机号邀请你。'**
  String get regSubtitle;

  /// No description provided for @regAnotherSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'再注册一家公司（你会是管理员）。'**
  String get regAnotherSubtitle;

  /// No description provided for @regName.
  ///
  /// In zh, this message translates to:
  /// **'公司名字'**
  String get regName;

  /// No description provided for @regType.
  ///
  /// In zh, this message translates to:
  /// **'公司类型'**
  String get regType;

  /// No description provided for @regRegion.
  ///
  /// In zh, this message translates to:
  /// **'地区'**
  String get regRegion;

  /// No description provided for @regSsm.
  ///
  /// In zh, this message translates to:
  /// **'SSM 号码（可以不填）'**
  String get regSsm;

  /// No description provided for @regSsmHelp.
  ///
  /// In zh, this message translates to:
  /// **'一家公司只能注册一次，试用也只送一次'**
  String get regSsmHelp;

  /// No description provided for @regBillingEmail.
  ///
  /// In zh, this message translates to:
  /// **'账单电邮'**
  String get regBillingEmail;

  /// No description provided for @regFirstSite.
  ///
  /// In zh, this message translates to:
  /// **'第一个分店 / 工地'**
  String get regFirstSite;

  /// No description provided for @regFirstSiteHelp.
  ///
  /// In zh, this message translates to:
  /// **'货送到哪里（可以之后再加）'**
  String get regFirstSiteHelp;

  /// No description provided for @regNameRequired.
  ///
  /// In zh, this message translates to:
  /// **'请填公司名字'**
  String get regNameRequired;

  /// No description provided for @regZoneRequired.
  ///
  /// In zh, this message translates to:
  /// **'请选分店的送货区'**
  String get regZoneRequired;

  /// No description provided for @regSubmit.
  ///
  /// In zh, this message translates to:
  /// **'注册公司'**
  String get regSubmit;

  /// No description provided for @regTrialNote.
  ///
  /// In zh, this message translates to:
  /// **'第一次注册送 30 天试用（Pro 的全部功能）。同一个手机号或 SSM 拿过试用的，要先付第一期。'**
  String get regTrialNote;

  /// No description provided for @registerAnother.
  ///
  /// In zh, this message translates to:
  /// **'注册另一家公司'**
  String get registerAnother;

  /// No description provided for @switchCompany.
  ///
  /// In zh, this message translates to:
  /// **'换公司'**
  String get switchCompany;

  /// No description provided for @navHome.
  ///
  /// In zh, this message translates to:
  /// **'首页'**
  String get navHome;

  /// No description provided for @navBrowse.
  ///
  /// In zh, this message translates to:
  /// **'商品比价'**
  String get navBrowse;

  /// No description provided for @navSites.
  ///
  /// In zh, this message translates to:
  /// **'分店'**
  String get navSites;

  /// No description provided for @navMembers.
  ///
  /// In zh, this message translates to:
  /// **'成员'**
  String get navMembers;

  /// No description provided for @navBilling.
  ///
  /// In zh, this message translates to:
  /// **'方案和付款'**
  String get navBilling;

  /// No description provided for @navInbox.
  ///
  /// In zh, this message translates to:
  /// **'收件箱'**
  String get navInbox;

  /// No description provided for @navCompany.
  ///
  /// In zh, this message translates to:
  /// **'公司资料'**
  String get navCompany;

  /// No description provided for @homeRoles.
  ///
  /// In zh, this message translates to:
  /// **'我的角色：{roles}'**
  String homeRoles(String roles);

  /// No description provided for @homeSuspended.
  ///
  /// In zh, this message translates to:
  /// **'公司已停权：不能改东西，分店也看不到价钱。请联络我们的客服。'**
  String get homeSuspended;

  /// No description provided for @homeTrial.
  ///
  /// In zh, this message translates to:
  /// **'试用中，到 {date}'**
  String homeTrial(String date);

  /// No description provided for @homeActive.
  ///
  /// In zh, this message translates to:
  /// **'{plan}，用到 {date}'**
  String homeActive(String plan, String date);

  /// No description provided for @homePastDue.
  ///
  /// In zh, this message translates to:
  /// **'账单逾期，宽限到 {date}'**
  String homePastDue(String date);

  /// No description provided for @homeLapsed.
  ///
  /// In zh, this message translates to:
  /// **'方案停了：分店看不到价钱，请先付款'**
  String get homeLapsed;

  /// No description provided for @homeManagePlan.
  ///
  /// In zh, this message translates to:
  /// **'看方案和账单'**
  String get homeManagePlan;

  /// No description provided for @homePlanManaged.
  ///
  /// In zh, this message translates to:
  /// **'方案由贵公司的管理员 / 财务管理'**
  String get homePlanManaged;

  /// No description provided for @homePendingApprovals.
  ///
  /// In zh, this message translates to:
  /// **'待我审批'**
  String get homePendingApprovals;

  /// No description provided for @homeComingSoon.
  ///
  /// In zh, this message translates to:
  /// **'申请单和审批即将推出'**
  String get homeComingSoon;

  /// No description provided for @homeOpenInvites.
  ///
  /// In zh, this message translates to:
  /// **'{count} 个邀请还没接受'**
  String homeOpenInvites(int count);

  /// No description provided for @homeUnread.
  ///
  /// In zh, this message translates to:
  /// **'没看的通知'**
  String get homeUnread;

  /// No description provided for @homeQuickActions.
  ///
  /// In zh, this message translates to:
  /// **'常用'**
  String get homeQuickActions;

  /// No description provided for @homeMySites.
  ///
  /// In zh, this message translates to:
  /// **'我能管的分店'**
  String get homeMySites;

  /// No description provided for @browseHint.
  ///
  /// In zh, this message translates to:
  /// **'选一个分店：送货区和运费照那个分店。同一样东西几家放在一起，按「每个多少钱」排。'**
  String get browseHint;

  /// No description provided for @browseSite.
  ///
  /// In zh, this message translates to:
  /// **'分店'**
  String get browseSite;

  /// No description provided for @browseSearch.
  ///
  /// In zh, this message translates to:
  /// **'搜商品或批发商'**
  String get browseSearch;

  /// No description provided for @browseNoSite.
  ///
  /// In zh, this message translates to:
  /// **'还没有分店：先加一个分店才能比价'**
  String get browseNoSite;

  /// No description provided for @browseEmpty.
  ///
  /// In zh, this message translates to:
  /// **'没有送到这个分店的商品'**
  String get browseEmpty;

  /// No description provided for @browsePricesHidden.
  ///
  /// In zh, this message translates to:
  /// **'公司方案停了：价钱看不到。请先付款。'**
  String get browsePricesHidden;

  /// No description provided for @browseCompareCount.
  ///
  /// In zh, this message translates to:
  /// **'{name}（{count} 家）'**
  String browseCompareCount(String name, int count);

  /// No description provided for @browsePack.
  ///
  /// In zh, this message translates to:
  /// **'{count} 个 / {unit}'**
  String browsePack(String unit, int count);

  /// No description provided for @browsePriceHidden.
  ///
  /// In zh, this message translates to:
  /// **'看不到价钱'**
  String get browsePriceHidden;

  /// No description provided for @browsePerPiece.
  ///
  /// In zh, this message translates to:
  /// **'每个 {sen} 仙'**
  String browsePerPiece(String sen);

  /// No description provided for @browseMinQty.
  ///
  /// In zh, this message translates to:
  /// **'起订 {qty}'**
  String browseMinQty(int qty);

  /// No description provided for @browseShipping.
  ///
  /// In zh, this message translates to:
  /// **'运费 {fee}，{days} 天送到'**
  String browseShipping(String fee, int days);

  /// No description provided for @browseOutOfStock.
  ///
  /// In zh, this message translates to:
  /// **'缺货'**
  String get browseOutOfStock;

  /// No description provided for @browseCheapest.
  ///
  /// In zh, this message translates to:
  /// **'最便宜'**
  String get browseCheapest;

  /// No description provided for @sitesHint.
  ///
  /// In zh, this message translates to:
  /// **'每个分店 / 工地有自己的送货区、地址和运费。'**
  String get sitesHint;

  /// No description provided for @sitesLimit.
  ///
  /// In zh, this message translates to:
  /// **'（{count} / {max} 个）'**
  String sitesLimit(int count, int max);

  /// No description provided for @sitesAdd.
  ///
  /// In zh, this message translates to:
  /// **'加分店'**
  String get sitesAdd;

  /// No description provided for @sitesEdit.
  ///
  /// In zh, this message translates to:
  /// **'改分店'**
  String get sitesEdit;

  /// No description provided for @sitesAdded.
  ///
  /// In zh, this message translates to:
  /// **'分店加好了'**
  String get sitesAdded;

  /// No description provided for @sitesArchive.
  ///
  /// In zh, this message translates to:
  /// **'封存'**
  String get sitesArchive;

  /// No description provided for @sitesArchived.
  ///
  /// In zh, this message translates to:
  /// **'分店封存了'**
  String get sitesArchived;

  /// No description provided for @sitesArchivedTag.
  ///
  /// In zh, this message translates to:
  /// **'已封存'**
  String get sitesArchivedTag;

  /// No description provided for @sitesArchiveTitle.
  ///
  /// In zh, this message translates to:
  /// **'封存「{name}」？'**
  String sitesArchiveTitle(String name);

  /// No description provided for @sitesArchiveBody.
  ///
  /// In zh, this message translates to:
  /// **'封存后不能再用这个分店下单（以前的记录留着），也不算在方案的分店数里。'**
  String get sitesArchiveBody;

  /// No description provided for @sitesEmpty.
  ///
  /// In zh, this message translates to:
  /// **'你还没有可以管的分店'**
  String get sitesEmpty;

  /// No description provided for @sitesEmptyAdmin.
  ///
  /// In zh, this message translates to:
  /// **'还没有分店，按「加分店」'**
  String get sitesEmptyAdmin;

  /// No description provided for @siteName.
  ///
  /// In zh, this message translates to:
  /// **'分店名字'**
  String get siteName;

  /// No description provided for @siteZone.
  ///
  /// In zh, this message translates to:
  /// **'送货区'**
  String get siteZone;

  /// No description provided for @siteAddress.
  ///
  /// In zh, this message translates to:
  /// **'地址'**
  String get siteAddress;

  /// No description provided for @siteContact.
  ///
  /// In zh, this message translates to:
  /// **'联络人'**
  String get siteContact;

  /// No description provided for @sitePhone.
  ///
  /// In zh, this message translates to:
  /// **'分店电话'**
  String get sitePhone;

  /// No description provided for @siteCode.
  ///
  /// In zh, this message translates to:
  /// **'分店代号（例如 KL01）'**
  String get siteCode;

  /// No description provided for @siteCostCenter.
  ///
  /// In zh, this message translates to:
  /// **'成本中心'**
  String get siteCostCenter;

  /// No description provided for @siteRequired.
  ///
  /// In zh, this message translates to:
  /// **'请填分店名字、选送货区'**
  String get siteRequired;

  /// No description provided for @membersHint.
  ///
  /// In zh, this message translates to:
  /// **'角色决定能做什么；不是全部分店的人只能管选的分店。'**
  String get membersHint;

  /// No description provided for @membersLimit.
  ///
  /// In zh, this message translates to:
  /// **'（方案最多 {max} 个用户）'**
  String membersLimit(int max);

  /// No description provided for @membersTitle.
  ///
  /// In zh, this message translates to:
  /// **'成员'**
  String get membersTitle;

  /// No description provided for @membersInvite.
  ///
  /// In zh, this message translates to:
  /// **'邀请成员'**
  String get membersInvite;

  /// No description provided for @membersEdit.
  ///
  /// In zh, this message translates to:
  /// **'改 {name}'**
  String membersEdit(String name);

  /// No description provided for @membersInvited.
  ///
  /// In zh, this message translates to:
  /// **'邀请好了：这个号码登录后自动加入（已经有账号的已经加好了）'**
  String get membersInvited;

  /// No description provided for @membersRoles.
  ///
  /// In zh, this message translates to:
  /// **'角色（可以选几个）'**
  String get membersRoles;

  /// No description provided for @membersAllSites.
  ///
  /// In zh, this message translates to:
  /// **'全部分店'**
  String get membersAllSites;

  /// No description provided for @membersAllSitesForced.
  ///
  /// In zh, this message translates to:
  /// **'管理员、财务永远看全部分店'**
  String get membersAllSitesForced;

  /// No description provided for @membersActive.
  ///
  /// In zh, this message translates to:
  /// **'启用'**
  String get membersActive;

  /// No description provided for @membersInactive.
  ///
  /// In zh, this message translates to:
  /// **'停用'**
  String get membersInactive;

  /// No description provided for @membersRemove.
  ///
  /// In zh, this message translates to:
  /// **'拿掉'**
  String get membersRemove;

  /// No description provided for @membersRemoveTitle.
  ///
  /// In zh, this message translates to:
  /// **'把 {name} 拿掉？'**
  String membersRemoveTitle(String name);

  /// No description provided for @membersRemoveBody.
  ///
  /// In zh, this message translates to:
  /// **'他之后不能再看这家公司。以前做的记录照样留着。'**
  String get membersRemoveBody;

  /// No description provided for @membersRemoved.
  ///
  /// In zh, this message translates to:
  /// **'拿掉了'**
  String get membersRemoved;

  /// No description provided for @membersInvites.
  ///
  /// In zh, this message translates to:
  /// **'还没接受的邀请'**
  String get membersInvites;

  /// No description provided for @membersNoInvites.
  ///
  /// In zh, this message translates to:
  /// **'没有'**
  String get membersNoInvites;

  /// No description provided for @membersInviteExpired.
  ///
  /// In zh, this message translates to:
  /// **'过期了'**
  String get membersInviteExpired;

  /// No description provided for @membersInviteUntil.
  ///
  /// In zh, this message translates to:
  /// **'{time} 前有效'**
  String membersInviteUntil(String time);

  /// No description provided for @membersCancelInvite.
  ///
  /// In zh, this message translates to:
  /// **'取消邀请'**
  String get membersCancelInvite;

  /// No description provided for @membersInviteCancelled.
  ///
  /// In zh, this message translates to:
  /// **'邀请取消了'**
  String get membersInviteCancelled;

  /// No description provided for @membersInviteHelp.
  ///
  /// In zh, this message translates to:
  /// **'邀请 14 天内有效。对方用这个手机号登录公司采购网页（或手机 App）就会自动加入。'**
  String get membersInviteHelp;

  /// No description provided for @membersSendInvite.
  ///
  /// In zh, this message translates to:
  /// **'发邀请'**
  String get membersSendInvite;

  /// No description provided for @membersRoleRequired.
  ///
  /// In zh, this message translates to:
  /// **'至少选一个角色'**
  String get membersRoleRequired;

  /// No description provided for @membersSiteRequired.
  ///
  /// In zh, this message translates to:
  /// **'选他能管的分店，或者开「全部分店」'**
  String get membersSiteRequired;

  /// No description provided for @roleAdmin.
  ///
  /// In zh, this message translates to:
  /// **'管理员'**
  String get roleAdmin;

  /// No description provided for @roleApprover.
  ///
  /// In zh, this message translates to:
  /// **'审批'**
  String get roleApprover;

  /// No description provided for @roleFinance.
  ///
  /// In zh, this message translates to:
  /// **'财务'**
  String get roleFinance;

  /// No description provided for @roleRequester.
  ///
  /// In zh, this message translates to:
  /// **'申请人'**
  String get roleRequester;

  /// No description provided for @roleAdminHelp.
  ///
  /// In zh, this message translates to:
  /// **'公司资料、分店、成员、方案；全部看得到'**
  String get roleAdminHelp;

  /// No description provided for @roleApproverHelp.
  ///
  /// In zh, this message translates to:
  /// **'审批自己分店的申请单'**
  String get roleApproverHelp;

  /// No description provided for @roleFinanceHelp.
  ///
  /// In zh, this message translates to:
  /// **'账单、付款、对账；全部看得到'**
  String get roleFinanceHelp;

  /// No description provided for @roleRequesterHelp.
  ///
  /// In zh, this message translates to:
  /// **'开申请单、收货（只限自己的分店）'**
  String get roleRequesterHelp;

  /// No description provided for @typeCorporate.
  ///
  /// In zh, this message translates to:
  /// **'公司'**
  String get typeCorporate;

  /// No description provided for @typeFactory.
  ///
  /// In zh, this message translates to:
  /// **'工厂'**
  String get typeFactory;

  /// No description provided for @typeHotel.
  ///
  /// In zh, this message translates to:
  /// **'酒店'**
  String get typeHotel;

  /// No description provided for @typeRestaurantChain.
  ///
  /// In zh, this message translates to:
  /// **'连锁餐厅'**
  String get typeRestaurantChain;

  /// No description provided for @typeGlc.
  ///
  /// In zh, this message translates to:
  /// **'GLC'**
  String get typeGlc;

  /// No description provided for @typeOther.
  ///
  /// In zh, this message translates to:
  /// **'其他'**
  String get typeOther;

  /// No description provided for @subTrialing.
  ///
  /// In zh, this message translates to:
  /// **'试用中'**
  String get subTrialing;

  /// No description provided for @subActive.
  ///
  /// In zh, this message translates to:
  /// **'有效'**
  String get subActive;

  /// No description provided for @subPastDue.
  ///
  /// In zh, this message translates to:
  /// **'逾期'**
  String get subPastDue;

  /// No description provided for @subLapsed.
  ///
  /// In zh, this message translates to:
  /// **'已停'**
  String get subLapsed;

  /// No description provided for @subNone.
  ///
  /// In zh, this message translates to:
  /// **'没有方案'**
  String get subNone;

  /// No description provided for @cycleMonthly.
  ///
  /// In zh, this message translates to:
  /// **'月付'**
  String get cycleMonthly;

  /// No description provided for @cycleAnnual.
  ///
  /// In zh, this message translates to:
  /// **'年付'**
  String get cycleAnnual;

  /// No description provided for @perMonth.
  ///
  /// In zh, this message translates to:
  /// **'/ 月'**
  String get perMonth;

  /// No description provided for @perYear.
  ///
  /// In zh, this message translates to:
  /// **'/ 年'**
  String get perYear;

  /// No description provided for @planTrial.
  ///
  /// In zh, this message translates to:
  /// **'试用'**
  String get planTrial;

  /// No description provided for @planStarter.
  ///
  /// In zh, this message translates to:
  /// **'入门版'**
  String get planStarter;

  /// No description provided for @planPro.
  ///
  /// In zh, this message translates to:
  /// **'专业版'**
  String get planPro;

  /// No description provided for @planEnterprise.
  ///
  /// In zh, this message translates to:
  /// **'企业版'**
  String get planEnterprise;

  /// No description provided for @featRequisitions.
  ///
  /// In zh, this message translates to:
  /// **'申请单和审批'**
  String get featRequisitions;

  /// No description provided for @featMultiTier.
  ///
  /// In zh, this message translates to:
  /// **'多层审批'**
  String get featMultiTier;

  /// No description provided for @featBudgets.
  ///
  /// In zh, this message translates to:
  /// **'预算'**
  String get featBudgets;

  /// No description provided for @featRfq.
  ///
  /// In zh, this message translates to:
  /// **'询价'**
  String get featRfq;

  /// No description provided for @featReverseAuction.
  ///
  /// In zh, this message translates to:
  /// **'反向竞价'**
  String get featReverseAuction;

  /// No description provided for @featAiInsights.
  ///
  /// In zh, this message translates to:
  /// **'AI 审批助手'**
  String get featAiInsights;

  /// No description provided for @featAiSpend.
  ///
  /// In zh, this message translates to:
  /// **'AI 开支分析'**
  String get featAiSpend;

  /// No description provided for @featStatements.
  ///
  /// In zh, this message translates to:
  /// **'月结单和对账'**
  String get featStatements;

  /// No description provided for @billingHint.
  ///
  /// In zh, this message translates to:
  /// **'价钱跟着账号锁定：一直续费就一直是这个价。换方案下一期生效。'**
  String get billingHint;

  /// No description provided for @billingCurrent.
  ///
  /// In zh, this message translates to:
  /// **'现在的方案'**
  String get billingCurrent;

  /// No description provided for @billingCustomPrice.
  ///
  /// In zh, this message translates to:
  /// **'自订价'**
  String get billingCustomPrice;

  /// No description provided for @billingUntil.
  ///
  /// In zh, this message translates to:
  /// **'用到'**
  String get billingUntil;

  /// No description provided for @billingLocked.
  ///
  /// In zh, this message translates to:
  /// **'锁定价'**
  String get billingLocked;

  /// No description provided for @billingLimits.
  ///
  /// In zh, this message translates to:
  /// **'上限'**
  String get billingLimits;

  /// No description provided for @billingLimitsValue.
  ///
  /// In zh, this message translates to:
  /// **'{sites} 个分店 · {users} 个用户'**
  String billingLimitsValue(String sites, String users);

  /// No description provided for @billingNext.
  ///
  /// In zh, this message translates to:
  /// **'下一期换成'**
  String get billingNext;

  /// No description provided for @billingNoAccess.
  ///
  /// In zh, this message translates to:
  /// **'现在不能用：分店看不到价钱。付清账单就恢复。'**
  String get billingNoAccess;

  /// No description provided for @billingPlans.
  ///
  /// In zh, this message translates to:
  /// **'方案'**
  String get billingPlans;

  /// No description provided for @billingQuote.
  ///
  /// In zh, this message translates to:
  /// **'报价（联系我们）'**
  String get billingQuote;

  /// No description provided for @billingContactUs.
  ///
  /// In zh, this message translates to:
  /// **'企业方案请联系我们，客服帮你设定'**
  String get billingContactUs;

  /// No description provided for @billingChoose.
  ///
  /// In zh, this message translates to:
  /// **'选这个'**
  String get billingChoose;

  /// No description provided for @billingChooseTitle.
  ///
  /// In zh, this message translates to:
  /// **'换成{plan}？'**
  String billingChooseTitle(String plan);

  /// No description provided for @billingChooseBody.
  ///
  /// In zh, this message translates to:
  /// **'下一期开始，{price} {per}（价钱照今天锁定）。'**
  String billingChooseBody(String price, String per);

  /// No description provided for @billingPlanChanged.
  ///
  /// In zh, this message translates to:
  /// **'方案换好了'**
  String get billingPlanChanged;

  /// No description provided for @billingCurrentTag.
  ///
  /// In zh, this message translates to:
  /// **'现在的'**
  String get billingCurrentTag;

  /// No description provided for @billingNextTag.
  ///
  /// In zh, this message translates to:
  /// **'下一期'**
  String get billingNextTag;

  /// No description provided for @billingInvoices.
  ///
  /// In zh, this message translates to:
  /// **'账单'**
  String get billingInvoices;

  /// No description provided for @billingNoInvoices.
  ///
  /// In zh, this message translates to:
  /// **'还没有账单'**
  String get billingNoInvoices;

  /// No description provided for @billingDue.
  ///
  /// In zh, this message translates to:
  /// **'{date} 到期'**
  String billingDue(String date);

  /// No description provided for @billingPaidAt.
  ///
  /// In zh, this message translates to:
  /// **'{time} 付了'**
  String billingPaidAt(String time);

  /// No description provided for @billingPay.
  ///
  /// In zh, this message translates to:
  /// **'付款'**
  String get billingPay;

  /// No description provided for @billingPayTitle.
  ///
  /// In zh, this message translates to:
  /// **'付账单 {no}'**
  String billingPayTitle(String no);

  /// No description provided for @billingPayAmount.
  ///
  /// In zh, this message translates to:
  /// **'金额 {amount}（服务器算的）'**
  String billingPayAmount(String amount);

  /// No description provided for @billingPayOpened.
  ///
  /// In zh, this message translates to:
  /// **'付款页在新分页打开了（FPX、DuitNow、卡）。付好了回到这里按下面的按钮。'**
  String get billingPayOpened;

  /// No description provided for @billingPayOpenThis.
  ///
  /// In zh, this message translates to:
  /// **'请打开这个付款页（FPX、DuitNow、卡）：'**
  String get billingPayOpenThis;

  /// No description provided for @billingPaidRefresh.
  ///
  /// In zh, this message translates to:
  /// **'我付好了，刷新'**
  String get billingPaidRefresh;

  /// No description provided for @billingBankNote.
  ///
  /// In zh, this message translates to:
  /// **'也可以银行转账（写账单号码），我们的客服收到后会标记已付。'**
  String get billingBankNote;

  /// No description provided for @billingPayments.
  ///
  /// In zh, this message translates to:
  /// **'付款记录'**
  String get billingPayments;

  /// No description provided for @billingNoPayments.
  ///
  /// In zh, this message translates to:
  /// **'还没有付款'**
  String get billingNoPayments;

  /// No description provided for @invIssued.
  ///
  /// In zh, this message translates to:
  /// **'待付'**
  String get invIssued;

  /// No description provided for @invOverdue.
  ///
  /// In zh, this message translates to:
  /// **'逾期'**
  String get invOverdue;

  /// No description provided for @invPaid.
  ///
  /// In zh, this message translates to:
  /// **'已付'**
  String get invPaid;

  /// No description provided for @invVoid.
  ///
  /// In zh, this message translates to:
  /// **'作废'**
  String get invVoid;

  /// No description provided for @payPending.
  ///
  /// In zh, this message translates to:
  /// **'等付款'**
  String get payPending;

  /// No description provided for @payPaid.
  ///
  /// In zh, this message translates to:
  /// **'已付'**
  String get payPaid;

  /// No description provided for @payFailed.
  ///
  /// In zh, this message translates to:
  /// **'没付成'**
  String get payFailed;

  /// No description provided for @payRefunded.
  ///
  /// In zh, this message translates to:
  /// **'已退款'**
  String get payRefunded;

  /// No description provided for @inboxHint.
  ///
  /// In zh, this message translates to:
  /// **'给你的通知（手机推送有没有收到都在这里）'**
  String get inboxHint;

  /// No description provided for @inboxEmpty.
  ///
  /// In zh, this message translates to:
  /// **'没有通知'**
  String get inboxEmpty;

  /// No description provided for @inboxMarkAll.
  ///
  /// In zh, this message translates to:
  /// **'全部标已读'**
  String get inboxMarkAll;

  /// No description provided for @inboxAllRead.
  ///
  /// In zh, this message translates to:
  /// **'全部标已读了'**
  String get inboxAllRead;

  /// No description provided for @inboxUnread.
  ///
  /// In zh, this message translates to:
  /// **'没看'**
  String get inboxUnread;

  /// No description provided for @inboxGeneric.
  ///
  /// In zh, this message translates to:
  /// **'通知'**
  String get inboxGeneric;

  /// No description provided for @inboxInvoiceIssued.
  ///
  /// In zh, this message translates to:
  /// **'方案账单 {no}'**
  String inboxInvoiceIssued(String no);

  /// No description provided for @inboxInvoiceIssuedBody.
  ///
  /// In zh, this message translates to:
  /// **'金额 {amount}，{date} 到期'**
  String inboxInvoiceIssuedBody(String amount, String date);

  /// No description provided for @inboxInvoiceOverdue.
  ///
  /// In zh, this message translates to:
  /// **'方案账单 {no} 逾期了'**
  String inboxInvoiceOverdue(String no);

  /// No description provided for @inboxInvoiceOverdueBody.
  ///
  /// In zh, this message translates to:
  /// **'金额 {amount}，宽限到 {date}'**
  String inboxInvoiceOverdueBody(String amount, String date);

  /// No description provided for @inboxTrialEnding.
  ///
  /// In zh, this message translates to:
  /// **'试用快结束了'**
  String get inboxTrialEnding;

  /// No description provided for @inboxTrialEndingBody.
  ///
  /// In zh, this message translates to:
  /// **'{date} 结束，请选方案'**
  String inboxTrialEndingBody(String date);

  /// No description provided for @inboxTrialEndingChosen.
  ///
  /// In zh, this message translates to:
  /// **'{date} 结束，之后照选的方案继续'**
  String inboxTrialEndingChosen(String date);

  /// No description provided for @inboxPaid.
  ///
  /// In zh, this message translates to:
  /// **'收到付款 {amount}'**
  String inboxPaid(String amount);

  /// No description provided for @inboxPaidBody.
  ///
  /// In zh, this message translates to:
  /// **'账单 {no} 已付，谢谢！'**
  String inboxPaidBody(String no);

  /// No description provided for @companyHint.
  ///
  /// In zh, this message translates to:
  /// **'开发票、e-Invoice 用的资料。'**
  String get companyHint;

  /// No description provided for @companyReadOnly.
  ///
  /// In zh, this message translates to:
  /// **'只有管理员可以改。'**
  String get companyReadOnly;

  /// No description provided for @companyLegalName.
  ///
  /// In zh, this message translates to:
  /// **'公司全名（SSM 上的）'**
  String get companyLegalName;

  /// No description provided for @companyTin.
  ///
  /// In zh, this message translates to:
  /// **'报税号（TIN）'**
  String get companyTin;

  /// No description provided for @companySst.
  ///
  /// In zh, this message translates to:
  /// **'SST 号码'**
  String get companySst;

  /// No description provided for @companyBillingContact.
  ///
  /// In zh, this message translates to:
  /// **'账单联络人'**
  String get companyBillingContact;

  /// No description provided for @companyBillingAddress.
  ///
  /// In zh, this message translates to:
  /// **'账单地址'**
  String get companyBillingAddress;

  /// No description provided for @companyPhone.
  ///
  /// In zh, this message translates to:
  /// **'公司电话'**
  String get companyPhone;

  /// No description provided for @unitCarton.
  ///
  /// In zh, this message translates to:
  /// **'箱'**
  String get unitCarton;

  /// No description provided for @unitPack.
  ///
  /// In zh, this message translates to:
  /// **'包'**
  String get unitPack;

  /// No description provided for @unitBag.
  ///
  /// In zh, this message translates to:
  /// **'袋'**
  String get unitBag;

  /// No description provided for @unitRoll.
  ///
  /// In zh, this message translates to:
  /// **'卷'**
  String get unitRoll;

  /// No description provided for @unitBundle.
  ///
  /// In zh, this message translates to:
  /// **'捆'**
  String get unitBundle;

  /// No description provided for @unitBox.
  ///
  /// In zh, this message translates to:
  /// **'盒'**
  String get unitBox;

  /// No description provided for @unitPiece.
  ///
  /// In zh, this message translates to:
  /// **'个'**
  String get unitPiece;

  /// No description provided for @unitDozen.
  ///
  /// In zh, this message translates to:
  /// **'打'**
  String get unitDozen;

  /// No description provided for @unitKg.
  ///
  /// In zh, this message translates to:
  /// **'公斤'**
  String get unitKg;

  /// No description provided for @colCode.
  ///
  /// In zh, this message translates to:
  /// **'代号'**
  String get colCode;

  /// No description provided for @colStatus.
  ///
  /// In zh, this message translates to:
  /// **'状态'**
  String get colStatus;

  /// No description provided for @colRoles.
  ///
  /// In zh, this message translates to:
  /// **'角色'**
  String get colRoles;

  /// No description provided for @colSites.
  ///
  /// In zh, this message translates to:
  /// **'能管的分店'**
  String get colSites;

  /// No description provided for @colInvoice.
  ///
  /// In zh, this message translates to:
  /// **'账单号码'**
  String get colInvoice;

  /// No description provided for @colAmount.
  ///
  /// In zh, this message translates to:
  /// **'金额'**
  String get colAmount;

  /// No description provided for @colDue.
  ///
  /// In zh, this message translates to:
  /// **'到期 / 付款'**
  String get colDue;

  /// No description provided for @colTime.
  ///
  /// In zh, this message translates to:
  /// **'时间'**
  String get colTime;

  /// No description provided for @colMethod.
  ///
  /// In zh, this message translates to:
  /// **'付款方式'**
  String get colMethod;

  /// No description provided for @colExpires.
  ///
  /// In zh, this message translates to:
  /// **'有效期'**
  String get colExpires;

  /// No description provided for @colSupplier.
  ///
  /// In zh, this message translates to:
  /// **'批发商 · 商品'**
  String get colSupplier;

  /// No description provided for @colPack.
  ///
  /// In zh, this message translates to:
  /// **'包装'**
  String get colPack;

  /// No description provided for @colPrice.
  ///
  /// In zh, this message translates to:
  /// **'价钱'**
  String get colPrice;

  /// No description provided for @colPerPiece.
  ///
  /// In zh, this message translates to:
  /// **'每个'**
  String get colPerPiece;

  /// No description provided for @colMinQty.
  ///
  /// In zh, this message translates to:
  /// **'起订'**
  String get colMinQty;

  /// No description provided for @colShipping.
  ///
  /// In zh, this message translates to:
  /// **'运费 / 送到'**
  String get colShipping;

  /// No description provided for @statusInUse.
  ///
  /// In zh, this message translates to:
  /// **'使用中'**
  String get statusInUse;

  /// No description provided for @homeOverview.
  ///
  /// In zh, this message translates to:
  /// **'概况'**
  String get homeOverview;

  /// No description provided for @navRequisitions.
  ///
  /// In zh, this message translates to:
  /// **'申请单'**
  String get navRequisitions;

  /// No description provided for @navApprovals.
  ///
  /// In zh, this message translates to:
  /// **'待我审批'**
  String get navApprovals;

  /// No description provided for @navPurchaseOrders.
  ///
  /// In zh, this message translates to:
  /// **'采购单'**
  String get navPurchaseOrders;

  /// No description provided for @navRules.
  ///
  /// In zh, this message translates to:
  /// **'审批规则'**
  String get navRules;

  /// No description provided for @navBudgets.
  ///
  /// In zh, this message translates to:
  /// **'预算'**
  String get navBudgets;

  /// No description provided for @open.
  ///
  /// In zh, this message translates to:
  /// **'打开'**
  String get open;

  /// No description provided for @remove.
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get remove;

  /// No description provided for @filterAll.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get filterAll;

  /// No description provided for @filterMine.
  ///
  /// In zh, this message translates to:
  /// **'我开的'**
  String get filterMine;

  /// No description provided for @filterEnded.
  ///
  /// In zh, this message translates to:
  /// **'不批 / 取消'**
  String get filterEnded;

  /// No description provided for @colSite.
  ///
  /// In zh, this message translates to:
  /// **'分店'**
  String get colSite;

  /// No description provided for @colRequester.
  ///
  /// In zh, this message translates to:
  /// **'申请人'**
  String get colRequester;

  /// No description provided for @colItem.
  ///
  /// In zh, this message translates to:
  /// **'商品'**
  String get colItem;

  /// No description provided for @colQty.
  ///
  /// In zh, this message translates to:
  /// **'数量'**
  String get colQty;

  /// No description provided for @colRequisition.
  ///
  /// In zh, this message translates to:
  /// **'申请单'**
  String get colRequisition;

  /// No description provided for @colSubmitted.
  ///
  /// In zh, this message translates to:
  /// **'送出时间'**
  String get colSubmitted;

  /// No description provided for @colPoNo.
  ///
  /// In zh, this message translates to:
  /// **'采购单号'**
  String get colPoNo;

  /// No description provided for @colIssued.
  ///
  /// In zh, this message translates to:
  /// **'发出时间'**
  String get colIssued;

  /// No description provided for @homeNotApprover.
  ///
  /// In zh, this message translates to:
  /// **'你不是审批人'**
  String get homeNotApprover;

  /// No description provided for @homeMyRequisitions.
  ///
  /// In zh, this message translates to:
  /// **'我没走完的申请单'**
  String get homeMyRequisitions;

  /// No description provided for @homeOpenPos.
  ///
  /// In zh, this message translates to:
  /// **'还没送到的采购单'**
  String get homeOpenPos;

  /// No description provided for @browseAdd.
  ///
  /// In zh, this message translates to:
  /// **'加入申请单'**
  String get browseAdd;

  /// No description provided for @browseAdded.
  ///
  /// In zh, this message translates to:
  /// **'已加入申请单：{name}'**
  String browseAdded(String name);

  /// No description provided for @browseOpenDraft.
  ///
  /// In zh, this message translates to:
  /// **'看申请单'**
  String get browseOpenDraft;

  /// No description provided for @reqDraft.
  ///
  /// In zh, this message translates to:
  /// **'草稿'**
  String get reqDraft;

  /// No description provided for @reqPending.
  ///
  /// In zh, this message translates to:
  /// **'等审批'**
  String get reqPending;

  /// No description provided for @reqReturned.
  ///
  /// In zh, this message translates to:
  /// **'退回修改'**
  String get reqReturned;

  /// No description provided for @reqRejected.
  ///
  /// In zh, this message translates to:
  /// **'不批'**
  String get reqRejected;

  /// No description provided for @reqApproved.
  ///
  /// In zh, this message translates to:
  /// **'已批准'**
  String get reqApproved;

  /// No description provided for @reqPartiallyOrdered.
  ///
  /// In zh, this message translates to:
  /// **'部分已下单'**
  String get reqPartiallyOrdered;

  /// No description provided for @reqOrdered.
  ///
  /// In zh, this message translates to:
  /// **'已下单'**
  String get reqOrdered;

  /// No description provided for @reqClosed.
  ///
  /// In zh, this message translates to:
  /// **'已完成'**
  String get reqClosed;

  /// No description provided for @reqCancelled.
  ///
  /// In zh, this message translates to:
  /// **'已取消'**
  String get reqCancelled;

  /// No description provided for @reqPendingStep.
  ///
  /// In zh, this message translates to:
  /// **'等审批（第 {step} / {total} 层）'**
  String reqPendingStep(int step, int total);

  /// No description provided for @poIssued.
  ///
  /// In zh, this message translates to:
  /// **'已发出，等批发商确认'**
  String get poIssued;

  /// No description provided for @poAcknowledged.
  ///
  /// In zh, this message translates to:
  /// **'批发商已确认'**
  String get poAcknowledged;

  /// No description provided for @poPartiallyReceived.
  ///
  /// In zh, this message translates to:
  /// **'部分收货'**
  String get poPartiallyReceived;

  /// No description provided for @poReceived.
  ///
  /// In zh, this message translates to:
  /// **'已收货'**
  String get poReceived;

  /// No description provided for @poClosed.
  ///
  /// In zh, this message translates to:
  /// **'已完成'**
  String get poClosed;

  /// No description provided for @poCancelled.
  ///
  /// In zh, this message translates to:
  /// **'已取消'**
  String get poCancelled;

  /// No description provided for @poSupplier.
  ///
  /// In zh, this message translates to:
  /// **'批发商：{status}'**
  String poSupplier(String status);

  /// No description provided for @orderPending.
  ///
  /// In zh, this message translates to:
  /// **'待确认'**
  String get orderPending;

  /// No description provided for @orderConfirmed.
  ///
  /// In zh, this message translates to:
  /// **'已确认'**
  String get orderConfirmed;

  /// No description provided for @orderOutOfStock.
  ///
  /// In zh, this message translates to:
  /// **'缺货'**
  String get orderOutOfStock;

  /// No description provided for @orderDelivering.
  ///
  /// In zh, this message translates to:
  /// **'送货中'**
  String get orderDelivering;

  /// No description provided for @orderDelivered.
  ///
  /// In zh, this message translates to:
  /// **'已送达'**
  String get orderDelivered;

  /// No description provided for @orderCancelled.
  ///
  /// In zh, this message translates to:
  /// **'已取消'**
  String get orderCancelled;

  /// No description provided for @lineOpen.
  ///
  /// In zh, this message translates to:
  /// **'还没下单'**
  String get lineOpen;

  /// No description provided for @lineSourcing.
  ///
  /// In zh, this message translates to:
  /// **'等询价'**
  String get lineSourcing;

  /// No description provided for @lineOrdered.
  ///
  /// In zh, this message translates to:
  /// **'已下单'**
  String get lineOrdered;

  /// No description provided for @lineCancelled.
  ///
  /// In zh, this message translates to:
  /// **'已取消'**
  String get lineCancelled;

  /// No description provided for @lineNoSupplier.
  ///
  /// In zh, this message translates to:
  /// **'还没选批发商'**
  String get lineNoSupplier;

  /// No description provided for @lineNoPrice.
  ///
  /// In zh, this message translates to:
  /// **'没价钱'**
  String get lineNoPrice;

  /// No description provided for @lineFreeText.
  ///
  /// In zh, this message translates to:
  /// **'没上架的货'**
  String get lineFreeText;

  /// No description provided for @lineNo.
  ///
  /// In zh, this message translates to:
  /// **'第 {n} 行'**
  String lineNo(int n);

  /// No description provided for @sevHigh.
  ///
  /// In zh, this message translates to:
  /// **'要留意'**
  String get sevHigh;

  /// No description provided for @sevMedium.
  ///
  /// In zh, this message translates to:
  /// **'看一下'**
  String get sevMedium;

  /// No description provided for @sevLow.
  ///
  /// In zh, this message translates to:
  /// **'提示'**
  String get sevLow;

  /// No description provided for @decPending.
  ///
  /// In zh, this message translates to:
  /// **'还没批'**
  String get decPending;

  /// No description provided for @decApproved.
  ///
  /// In zh, this message translates to:
  /// **'批准'**
  String get decApproved;

  /// No description provided for @decRejected.
  ///
  /// In zh, this message translates to:
  /// **'不批'**
  String get decRejected;

  /// No description provided for @decReturned.
  ///
  /// In zh, this message translates to:
  /// **'退回'**
  String get decReturned;

  /// No description provided for @decSkipped.
  ///
  /// In zh, this message translates to:
  /// **'不用批了'**
  String get decSkipped;

  /// No description provided for @probUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'商品下架了'**
  String get probUnavailable;

  /// No description provided for @probNotDelivering.
  ///
  /// In zh, this message translates to:
  /// **'不送这个分店'**
  String get probNotDelivering;

  /// No description provided for @probLocked.
  ///
  /// In zh, this message translates to:
  /// **'看不到价钱'**
  String get probLocked;

  /// No description provided for @probOutOfStock.
  ///
  /// In zh, this message translates to:
  /// **'缺货'**
  String get probOutOfStock;

  /// No description provided for @probBelowMinQty.
  ///
  /// In zh, this message translates to:
  /// **'不到起订量'**
  String get probBelowMinQty;

  /// No description provided for @probBelowMinQtyN.
  ///
  /// In zh, this message translates to:
  /// **'起订 {qty}'**
  String probBelowMinQtyN(int qty);

  /// No description provided for @probBelowMinOrder.
  ///
  /// In zh, this message translates to:
  /// **'不到最低消费'**
  String get probBelowMinOrder;

  /// No description provided for @probUnknown.
  ///
  /// In zh, this message translates to:
  /// **'有问题'**
  String get probUnknown;

  /// No description provided for @requisitionsHint.
  ///
  /// In zh, this message translates to:
  /// **'员工开申请单，照审批规则批了之后变成给批发商的采购单。'**
  String get requisitionsHint;

  /// No description provided for @requisitionsEmpty.
  ///
  /// In zh, this message translates to:
  /// **'没有申请单'**
  String get requisitionsEmpty;

  /// No description provided for @requisitionsEmptyNew.
  ///
  /// In zh, this message translates to:
  /// **'没有申请单。按「新申请单」，或在「比价」页把商品加入申请单。'**
  String get requisitionsEmptyNew;

  /// No description provided for @reqNew.
  ///
  /// In zh, this message translates to:
  /// **'新申请单'**
  String get reqNew;

  /// No description provided for @reqNewHelp.
  ///
  /// In zh, this message translates to:
  /// **'选送到哪个分店。开好之后去「比价」页选商品，或加没上架的货。'**
  String get reqNewHelp;

  /// No description provided for @reqDeliverTo.
  ///
  /// In zh, this message translates to:
  /// **'送到'**
  String get reqDeliverTo;

  /// No description provided for @reqTitleLabel.
  ///
  /// In zh, this message translates to:
  /// **'标题（可以不填）'**
  String get reqTitleLabel;

  /// No description provided for @reqLineCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 行'**
  String reqLineCount(int count);

  /// No description provided for @reqNotSubmitted.
  ///
  /// In zh, this message translates to:
  /// **'还没送出'**
  String get reqNotSubmitted;

  /// No description provided for @flagsHigh.
  ///
  /// In zh, this message translates to:
  /// **'{count} 个要留意'**
  String flagsHigh(int count);

  /// No description provided for @flagsSome.
  ///
  /// In zh, this message translates to:
  /// **'{count} 个提示'**
  String flagsSome(int count);

  /// No description provided for @goApprove.
  ///
  /// In zh, this message translates to:
  /// **'去审批'**
  String get goApprove;

  /// No description provided for @approvalsHint.
  ///
  /// In zh, this message translates to:
  /// **'轮到你批的申请单，先送出的在前面。打开看系统查到的地方，再决定。'**
  String get approvalsHint;

  /// No description provided for @approvalsEmpty.
  ///
  /// In zh, this message translates to:
  /// **'现在没有要你批的申请单'**
  String get approvalsEmpty;

  /// No description provided for @reqSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'{site} · 申请人 {requester}'**
  String reqSubtitle(String site, String requester);

  /// No description provided for @reqWaitingFor.
  ///
  /// In zh, this message translates to:
  /// **'第 {step} / {total} 层 · 轮到：{who}'**
  String reqWaitingFor(int step, int total, String who);

  /// No description provided for @reqHasProblems.
  ///
  /// In zh, this message translates to:
  /// **'有几行有问题（看下面红色的），改好才能送出'**
  String get reqHasProblems;

  /// No description provided for @reqEmpty.
  ///
  /// In zh, this message translates to:
  /// **'还没有东西：去选商品，或加没上架的货'**
  String get reqEmpty;

  /// No description provided for @reqApprovedIssue.
  ///
  /// In zh, this message translates to:
  /// **'已经批了，可以发采购单'**
  String get reqApprovedIssue;

  /// No description provided for @reqPartiallyHint.
  ///
  /// In zh, this message translates to:
  /// **'有些行还没下单（等询价，或那家批发商没发成）'**
  String get reqPartiallyHint;

  /// No description provided for @reqInclShipping.
  ///
  /// In zh, this message translates to:
  /// **'含运费 {amount}'**
  String reqInclShipping(String amount);

  /// No description provided for @reqSubmit.
  ///
  /// In zh, this message translates to:
  /// **'送出审批'**
  String get reqSubmit;

  /// No description provided for @reqSubmittedPending.
  ///
  /// In zh, this message translates to:
  /// **'送出了，要批 {steps} 层'**
  String reqSubmittedPending(int steps);

  /// No description provided for @reqSubmittedAuto.
  ///
  /// In zh, this message translates to:
  /// **'金额小、没有要留意的地方：自动批准了'**
  String get reqSubmittedAuto;

  /// No description provided for @approve.
  ///
  /// In zh, this message translates to:
  /// **'批准'**
  String get approve;

  /// No description provided for @returnForChanges.
  ///
  /// In zh, this message translates to:
  /// **'退回修改'**
  String get returnForChanges;

  /// No description provided for @reject.
  ///
  /// In zh, this message translates to:
  /// **'不批'**
  String get reject;

  /// No description provided for @issuePo.
  ///
  /// In zh, this message translates to:
  /// **'发采购单'**
  String get issuePo;

  /// No description provided for @cancelReq.
  ///
  /// In zh, this message translates to:
  /// **'取消这张单'**
  String get cancelReq;

  /// No description provided for @approveTitle.
  ///
  /// In zh, this message translates to:
  /// **'批准 {no}？'**
  String approveTitle(String no);

  /// No description provided for @approveComment.
  ///
  /// In zh, this message translates to:
  /// **'说明（可以不填）'**
  String get approveComment;

  /// No description provided for @approveHighWarning.
  ///
  /// In zh, this message translates to:
  /// **'这张单有「要留意」的警告，请先看过审批助手。'**
  String get approveHighWarning;

  /// No description provided for @approved.
  ///
  /// In zh, this message translates to:
  /// **'批准了'**
  String get approved;

  /// No description provided for @returnTitle.
  ///
  /// In zh, this message translates to:
  /// **'退回 {no}？'**
  String returnTitle(String no);

  /// No description provided for @rejectTitle.
  ///
  /// In zh, this message translates to:
  /// **'不批 {no}？'**
  String rejectTitle(String no);

  /// No description provided for @reasonLabel.
  ///
  /// In zh, this message translates to:
  /// **'原因'**
  String get reasonLabel;

  /// No description provided for @reasonRequired.
  ///
  /// In zh, this message translates to:
  /// **'请写原因'**
  String get reasonRequired;

  /// No description provided for @returnHelp.
  ///
  /// In zh, this message translates to:
  /// **'申请人会收到通知，改好可以再送出。'**
  String get returnHelp;

  /// No description provided for @rejectHelp.
  ///
  /// In zh, this message translates to:
  /// **'这张单就结束了，申请人会收到通知。'**
  String get rejectHelp;

  /// No description provided for @returned.
  ///
  /// In zh, this message translates to:
  /// **'退回了'**
  String get returned;

  /// No description provided for @rejected.
  ///
  /// In zh, this message translates to:
  /// **'不批'**
  String get rejected;

  /// No description provided for @returnedBecause.
  ///
  /// In zh, this message translates to:
  /// **'退回修改：{reason}'**
  String returnedBecause(String reason);

  /// No description provided for @rejectedBecause.
  ///
  /// In zh, this message translates to:
  /// **'不批：{reason}'**
  String rejectedBecause(String reason);

  /// No description provided for @cancelReqTitle.
  ///
  /// In zh, this message translates to:
  /// **'取消 {no}？'**
  String cancelReqTitle(String no);

  /// No description provided for @cancelReqBody.
  ///
  /// In zh, this message translates to:
  /// **'取消之后不能恢复。'**
  String get cancelReqBody;

  /// No description provided for @reqCancelledDone.
  ///
  /// In zh, this message translates to:
  /// **'取消了'**
  String get reqCancelledDone;

  /// No description provided for @issueDone.
  ///
  /// In zh, this message translates to:
  /// **'发出 {count} 张采购单。'**
  String issueDone(int count);

  /// No description provided for @issueSkipped.
  ///
  /// In zh, this message translates to:
  /// **'{supplier} 没发成（{reason}）。'**
  String issueSkipped(String supplier, String reason);

  /// No description provided for @issueReapproval.
  ///
  /// In zh, this message translates to:
  /// **'价钱涨了，超过批准的总额：回到审批。'**
  String get issueReapproval;

  /// No description provided for @reqNeededBy.
  ///
  /// In zh, this message translates to:
  /// **'哪天要'**
  String get reqNeededBy;

  /// No description provided for @reqNeededByNone.
  ///
  /// In zh, this message translates to:
  /// **'没有指定'**
  String get reqNeededByNone;

  /// No description provided for @reqSubmittedAt.
  ///
  /// In zh, this message translates to:
  /// **'送出'**
  String get reqSubmittedAt;

  /// No description provided for @reqRule.
  ///
  /// In zh, this message translates to:
  /// **'审批规则'**
  String get reqRule;

  /// No description provided for @reqNote.
  ///
  /// In zh, this message translates to:
  /// **'备注'**
  String get reqNote;

  /// No description provided for @reqLines.
  ///
  /// In zh, this message translates to:
  /// **'要买的东西'**
  String get reqLines;

  /// No description provided for @reqNoLines.
  ///
  /// In zh, this message translates to:
  /// **'还没有东西'**
  String get reqNoLines;

  /// No description provided for @reqAddProduct.
  ///
  /// In zh, this message translates to:
  /// **'选商品'**
  String get reqAddProduct;

  /// No description provided for @reqAddFreeText.
  ///
  /// In zh, this message translates to:
  /// **'加没上架的货'**
  String get reqAddFreeText;

  /// No description provided for @reqEditHeader.
  ///
  /// In zh, this message translates to:
  /// **'改标题、哪天要、备注'**
  String get reqEditHeader;

  /// No description provided for @reqUnpriced.
  ///
  /// In zh, this message translates to:
  /// **'{count} 行没有价钱：不算进总额，批了之后要先询价。'**
  String reqUnpriced(int count);

  /// No description provided for @reqGroupShort.
  ///
  /// In zh, this message translates to:
  /// **'{supplier}：还差 {amount} 才到最低消费'**
  String reqGroupShort(String supplier, String amount);

  /// No description provided for @qtyLess.
  ///
  /// In zh, this message translates to:
  /// **'少一个（剩一个时 = 拿掉）'**
  String get qtyLess;

  /// No description provided for @qtyMore.
  ///
  /// In zh, this message translates to:
  /// **'多一个'**
  String get qtyMore;

  /// No description provided for @freeTextHelp.
  ///
  /// In zh, this message translates to:
  /// **'平台上找不到的货写在这里。估价可以不填：批了之后去询价。'**
  String get freeTextHelp;

  /// No description provided for @freeTextDesc.
  ///
  /// In zh, this message translates to:
  /// **'要什么（牌子、规格）'**
  String get freeTextDesc;

  /// No description provided for @freeTextUnit.
  ///
  /// In zh, this message translates to:
  /// **'单位'**
  String get freeTextUnit;

  /// No description provided for @freeTextPrice.
  ///
  /// In zh, this message translates to:
  /// **'估价，每个单位（可以不填）'**
  String get freeTextPrice;

  /// No description provided for @freeTextNeedDesc.
  ///
  /// In zh, this message translates to:
  /// **'请写要什么'**
  String get freeTextNeedDesc;

  /// No description provided for @freeTextNeedQty.
  ///
  /// In zh, this message translates to:
  /// **'数量要是 1 到 100000'**
  String get freeTextNeedQty;

  /// No description provided for @freeTextBadPrice.
  ///
  /// In zh, this message translates to:
  /// **'价钱看不懂（例：12.50）'**
  String get freeTextBadPrice;

  /// No description provided for @approvalSteps.
  ///
  /// In zh, this message translates to:
  /// **'审批'**
  String get approvalSteps;

  /// No description provided for @stepLine.
  ///
  /// In zh, this message translates to:
  /// **'第 {n} 层：{who}'**
  String stepLine(int n, String who);

  /// No description provided for @stepNo.
  ///
  /// In zh, this message translates to:
  /// **'第 {n} 层'**
  String stepNo(int n);

  /// No description provided for @stepCurrent.
  ///
  /// In zh, this message translates to:
  /// **'轮到这一层'**
  String get stepCurrent;

  /// No description provided for @stepWaiting.
  ///
  /// In zh, this message translates to:
  /// **'还没轮到'**
  String get stepWaiting;

  /// No description provided for @stepAuto.
  ///
  /// In zh, this message translates to:
  /// **'规则自动批准'**
  String get stepAuto;

  /// No description provided for @timeline.
  ///
  /// In zh, this message translates to:
  /// **'记录'**
  String get timeline;

  /// No description provided for @actorSystem.
  ///
  /// In zh, this message translates to:
  /// **'系统'**
  String get actorSystem;

  /// No description provided for @evCreate.
  ///
  /// In zh, this message translates to:
  /// **'开草稿'**
  String get evCreate;

  /// No description provided for @evSubmit.
  ///
  /// In zh, this message translates to:
  /// **'送出审批'**
  String get evSubmit;

  /// No description provided for @evSubmitAuto.
  ///
  /// In zh, this message translates to:
  /// **'送出，规则自动批准'**
  String get evSubmitAuto;

  /// No description provided for @evApprove.
  ///
  /// In zh, this message translates to:
  /// **'批准这一层'**
  String get evApprove;

  /// No description provided for @evApproveFinal.
  ///
  /// In zh, this message translates to:
  /// **'批准'**
  String get evApproveFinal;

  /// No description provided for @evReturn.
  ///
  /// In zh, this message translates to:
  /// **'退回修改'**
  String get evReturn;

  /// No description provided for @evReject.
  ///
  /// In zh, this message translates to:
  /// **'不批'**
  String get evReject;

  /// No description provided for @evCancel.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get evCancel;

  /// No description provided for @evIssue.
  ///
  /// In zh, this message translates to:
  /// **'发出采购单'**
  String get evIssue;

  /// No description provided for @evReapproval.
  ///
  /// In zh, this message translates to:
  /// **'价钱涨了，重新审批'**
  String get evReapproval;

  /// No description provided for @assistantTitle.
  ///
  /// In zh, this message translates to:
  /// **'审批助手'**
  String get assistantTitle;

  /// No description provided for @assistantHint.
  ///
  /// In zh, this message translates to:
  /// **'下面是系统照固定规则查到的。批不批由你决定。'**
  String get assistantHint;

  /// No description provided for @assistantNoFlags.
  ///
  /// In zh, this message translates to:
  /// **'没有发现要留意的地方'**
  String get assistantNoFlags;

  /// No description provided for @assistantAutoBlocked.
  ///
  /// In zh, this message translates to:
  /// **'金额在自动批准的范围内，但有「要留意」的警告，所以要人批。'**
  String get assistantAutoBlocked;

  /// No description provided for @budgetAfterLeft.
  ///
  /// In zh, this message translates to:
  /// **'这个月预算 {amount}，批了这张还剩 {left}'**
  String budgetAfterLeft(String amount, String left);

  /// No description provided for @budgetAfterOver.
  ///
  /// In zh, this message translates to:
  /// **'这个月预算 {amount}，批了这张会超 {over}'**
  String budgetAfterOver(String amount, String over);

  /// No description provided for @flagSplit.
  ///
  /// In zh, this message translates to:
  /// **'可能拆单'**
  String get flagSplit;

  /// No description provided for @flagSplitBody.
  ///
  /// In zh, this message translates to:
  /// **'72 小时内还有 {count} 张相关的申请单：{list}。加起来 {combined}，超过审批限额 {limit}。'**
  String flagSplitBody(int count, String list, String combined, String limit);

  /// No description provided for @flagOverBudget.
  ///
  /// In zh, this message translates to:
  /// **'超预算'**
  String get flagOverBudget;

  /// No description provided for @flagOverBudgetBody.
  ///
  /// In zh, this message translates to:
  /// **'预算 {amount}，已用和已承诺 {used}，批了这张会超 {over}。'**
  String flagOverBudgetBody(String amount, String used, String over);

  /// No description provided for @flagAboveBenchmark.
  ///
  /// In zh, this message translates to:
  /// **'价钱比市价高'**
  String get flagAboveBenchmark;

  /// No description provided for @flagAboveBenchmarkBody.
  ///
  /// In zh, this message translates to:
  /// **'每个 {price} 仙，市价（中位数）{median} 仙，高 {pct}%。'**
  String flagAboveBenchmarkBody(String price, String median, String pct);

  /// No description provided for @flagAboveLastPaid.
  ///
  /// In zh, this message translates to:
  /// **'比上次买的贵'**
  String get flagAboveLastPaid;

  /// No description provided for @flagAboveLastPaidBody.
  ///
  /// In zh, this message translates to:
  /// **'每个 {price} 仙，上次（{date}）{last} 仙，高 {pct}%。'**
  String flagAboveLastPaidBody(String price, String date, String last, String pct);

  /// No description provided for @flagCheaper.
  ///
  /// In zh, this message translates to:
  /// **'别家更便宜'**
  String get flagCheaper;

  /// No description provided for @flagCheaperBody.
  ///
  /// In zh, this message translates to:
  /// **'{supplier} 每个 {best} 仙，比现在选的 {chosen} 仙便宜 {pct}%。'**
  String flagCheaperBody(String supplier, String best, String chosen, String pct);

  /// No description provided for @flagUnusualQty.
  ///
  /// In zh, this message translates to:
  /// **'数量比平常多'**
  String get flagUnusualQty;

  /// No description provided for @flagUnusualQtyBody.
  ///
  /// In zh, this message translates to:
  /// **'这次 {qty} 个，平常（{count} 次的中位数）{median} 个。'**
  String flagUnusualQtyBody(int qty, int count, int median);

  /// No description provided for @flagNewSupplier.
  ///
  /// In zh, this message translates to:
  /// **'新的批发商'**
  String get flagNewSupplier;

  /// No description provided for @flagNewSupplierBody.
  ///
  /// In zh, this message translates to:
  /// **'公司没跟 {supplier} 买过。'**
  String flagNewSupplierBody(String supplier);

  /// No description provided for @flagFreeText.
  ///
  /// In zh, this message translates to:
  /// **'有没价钱的行'**
  String get flagFreeText;

  /// No description provided for @flagFreeTextBody.
  ///
  /// In zh, this message translates to:
  /// **'{count} 行没有价钱，要先询价。'**
  String flagFreeTextBody(int count);

  /// No description provided for @aiTitle.
  ///
  /// In zh, this message translates to:
  /// **'AI 说明'**
  String get aiTitle;

  /// No description provided for @aiSuggests.
  ///
  /// In zh, this message translates to:
  /// **'AI 建议：{what}'**
  String aiSuggests(String what);

  /// No description provided for @aiApprove.
  ///
  /// In zh, this message translates to:
  /// **'可以批'**
  String get aiApprove;

  /// No description provided for @aiReview.
  ///
  /// In zh, this message translates to:
  /// **'再看一下'**
  String get aiReview;

  /// No description provided for @aiReject.
  ///
  /// In zh, this message translates to:
  /// **'不要批'**
  String get aiReject;

  /// No description provided for @aiYouDecide.
  ///
  /// In zh, this message translates to:
  /// **'只是建议，最后由你决定'**
  String get aiYouDecide;

  /// No description provided for @aiWriting.
  ///
  /// In zh, this message translates to:
  /// **'AI 在写说明……'**
  String get aiWriting;

  /// No description provided for @aiPending.
  ///
  /// In zh, this message translates to:
  /// **'AI 还在写，等一下再看。'**
  String get aiPending;

  /// No description provided for @aiAgain.
  ///
  /// In zh, this message translates to:
  /// **'重新分析'**
  String get aiAgain;

  /// No description provided for @aiNotConfigured.
  ///
  /// In zh, this message translates to:
  /// **'AI 说明还没设定（上面的警告照样可以看）'**
  String get aiNotConfigured;

  /// No description provided for @aiTooMany.
  ///
  /// In zh, this message translates to:
  /// **'AI 说明用太多次了，等一下再试'**
  String get aiTooMany;

  /// No description provided for @aiFailed.
  ///
  /// In zh, this message translates to:
  /// **'AI 说明写不出来，等一下再试（上面的警告照样可以看）'**
  String get aiFailed;

  /// No description provided for @aiNotInPlan.
  ///
  /// In zh, this message translates to:
  /// **'你们的方案没有 AI 说明（上面的警告照样有）'**
  String get aiNotInPlan;

  /// No description provided for @purchaseOrdersHint.
  ///
  /// In zh, this message translates to:
  /// **'申请单批了之后，每家批发商一张采购单。批发商那边就是一张订单，照常确认、送货。'**
  String get purchaseOrdersHint;

  /// No description provided for @purchaseOrdersEmpty.
  ///
  /// In zh, this message translates to:
  /// **'没有采购单'**
  String get purchaseOrdersEmpty;

  /// No description provided for @poSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'{supplier} → {site}'**
  String poSubtitle(String supplier, String site);

  /// No description provided for @poCancel.
  ///
  /// In zh, this message translates to:
  /// **'取消采购单'**
  String get poCancel;

  /// No description provided for @poCancelTitle.
  ///
  /// In zh, this message translates to:
  /// **'取消 {no}？'**
  String poCancelTitle(String no);

  /// No description provided for @poCancelHelp.
  ///
  /// In zh, this message translates to:
  /// **'批发商会收到取消通知。申请单那几行回到「还没下单」，可以改跟别家买再发。'**
  String get poCancelHelp;

  /// No description provided for @poCancelDone.
  ///
  /// In zh, this message translates to:
  /// **'采购单取消了'**
  String get poCancelDone;

  /// No description provided for @poOrderNo.
  ///
  /// In zh, this message translates to:
  /// **'订单号'**
  String get poOrderNo;

  /// No description provided for @poIssuedBy.
  ///
  /// In zh, this message translates to:
  /// **'发出的人'**
  String get poIssuedBy;

  /// No description provided for @poTerms.
  ///
  /// In zh, this message translates to:
  /// **'付款'**
  String get poTerms;

  /// No description provided for @poCod.
  ///
  /// In zh, this message translates to:
  /// **'货到付款'**
  String get poCod;

  /// No description provided for @poCreditDays.
  ///
  /// In zh, this message translates to:
  /// **'赊账 {days} 天'**
  String poCreditDays(int days);

  /// No description provided for @poExpected.
  ///
  /// In zh, this message translates to:
  /// **'预计送到'**
  String get poExpected;

  /// No description provided for @poSupplierDelivered.
  ///
  /// In zh, this message translates to:
  /// **'批发商说送到了'**
  String get poSupplierDelivered;

  /// No description provided for @poClosedOos.
  ///
  /// In zh, this message translates to:
  /// **'批发商缺货'**
  String get poClosedOos;

  /// No description provided for @poReceivingLater.
  ///
  /// In zh, this message translates to:
  /// **'收货、发票和对账下一期才有。'**
  String get poReceivingLater;

  /// No description provided for @poProgress.
  ///
  /// In zh, this message translates to:
  /// **'批发商那边的进度'**
  String get poProgress;

  /// No description provided for @rulesHint.
  ///
  /// In zh, this message translates to:
  /// **'申请单送出时，从上到下找第一条全部条件都符合的规则，照它的层去批。都不符合：一层，由审批人批。'**
  String get rulesHint;

  /// No description provided for @rulesEmpty.
  ///
  /// In zh, this message translates to:
  /// **'还没有规则：每张申请单都由审批人批一层。'**
  String get rulesEmpty;

  /// No description provided for @rulesFooter.
  ///
  /// In zh, this message translates to:
  /// **'申请人不能批自己的单；同一个人在一张单只能批一层。有「要留意」的警告时不会自动批准。'**
  String get rulesFooter;

  /// No description provided for @rulesSingleTier.
  ///
  /// In zh, this message translates to:
  /// **'你们的方案每条规则只能一层。'**
  String get rulesSingleTier;

  /// No description provided for @rulesSaved.
  ///
  /// In zh, this message translates to:
  /// **'规则存好了'**
  String get rulesSaved;

  /// No description provided for @ruleAdd.
  ///
  /// In zh, this message translates to:
  /// **'加规则'**
  String get ruleAdd;

  /// No description provided for @ruleEdit.
  ///
  /// In zh, this message translates to:
  /// **'改规则'**
  String get ruleEdit;

  /// No description provided for @ruleOrder.
  ///
  /// In zh, this message translates to:
  /// **'顺序'**
  String get ruleOrder;

  /// No description provided for @ruleName.
  ///
  /// In zh, this message translates to:
  /// **'规则名字'**
  String get ruleName;

  /// No description provided for @ruleWhen.
  ///
  /// In zh, this message translates to:
  /// **'什么时候用'**
  String get ruleWhen;

  /// No description provided for @ruleWho.
  ///
  /// In zh, this message translates to:
  /// **'谁批'**
  String get ruleWho;

  /// No description provided for @ruleAny.
  ///
  /// In zh, this message translates to:
  /// **'全部申请单'**
  String get ruleAny;

  /// No description provided for @ruleUpTo.
  ///
  /// In zh, this message translates to:
  /// **'{max} 以下'**
  String ruleUpTo(String max);

  /// No description provided for @ruleFrom.
  ///
  /// In zh, this message translates to:
  /// **'{min} 以上'**
  String ruleFrom(String min);

  /// No description provided for @ruleBetween.
  ///
  /// In zh, this message translates to:
  /// **'{min} 到 {max}'**
  String ruleBetween(String min, String max);

  /// No description provided for @ruleOverBudget.
  ///
  /// In zh, this message translates to:
  /// **'超预算才用'**
  String get ruleOverBudget;

  /// No description provided for @ruleAuto.
  ///
  /// In zh, this message translates to:
  /// **'自动批准'**
  String get ruleAuto;

  /// No description provided for @ruleDeleteTitle.
  ///
  /// In zh, this message translates to:
  /// **'删除规则「{name}」？'**
  String ruleDeleteTitle(String name);

  /// No description provided for @rulePriority.
  ///
  /// In zh, this message translates to:
  /// **'顺序'**
  String get rulePriority;

  /// No description provided for @rulePriorityHelp.
  ///
  /// In zh, this message translates to:
  /// **'数字小的先比。'**
  String get rulePriorityHelp;

  /// No description provided for @ruleMin.
  ///
  /// In zh, this message translates to:
  /// **'总额从（可以不填）'**
  String get ruleMin;

  /// No description provided for @ruleMax.
  ///
  /// In zh, this message translates to:
  /// **'总额到（可以不填）'**
  String get ruleMax;

  /// No description provided for @ruleSites.
  ///
  /// In zh, this message translates to:
  /// **'只管这些分店（不选 = 全部）'**
  String get ruleSites;

  /// No description provided for @ruleCategories.
  ///
  /// In zh, this message translates to:
  /// **'只管有这些分类的单（不选 = 全部）'**
  String get ruleCategories;

  /// No description provided for @ruleOverBudgetOnly.
  ///
  /// In zh, this message translates to:
  /// **'超预算才用这条规则'**
  String get ruleOverBudgetOnly;

  /// No description provided for @ruleNeedsBudgetPlan.
  ///
  /// In zh, this message translates to:
  /// **'你们的方案没有预算'**
  String get ruleNeedsBudgetPlan;

  /// No description provided for @ruleAutoSwitch.
  ///
  /// In zh, this message translates to:
  /// **'自动批准（不用人批）'**
  String get ruleAutoSwitch;

  /// No description provided for @ruleAutoHelp.
  ///
  /// In zh, this message translates to:
  /// **'有「要留意」的警告（例如拆单）时不会自动批准，改由审批人批。'**
  String get ruleAutoHelp;

  /// No description provided for @ruleStepRole.
  ///
  /// In zh, this message translates to:
  /// **'角色：{role}'**
  String ruleStepRole(String role);

  /// No description provided for @ruleAddStep.
  ///
  /// In zh, this message translates to:
  /// **'再加一层'**
  String get ruleAddStep;

  /// No description provided for @ruleActive.
  ///
  /// In zh, this message translates to:
  /// **'使用这条规则'**
  String get ruleActive;

  /// No description provided for @ruleNeedName.
  ///
  /// In zh, this message translates to:
  /// **'请填规则名字'**
  String get ruleNeedName;

  /// No description provided for @ruleBadAmount.
  ///
  /// In zh, this message translates to:
  /// **'金额看不懂，或「从」比「到」大'**
  String get ruleBadAmount;

  /// No description provided for @ruleNeedStep.
  ///
  /// In zh, this message translates to:
  /// **'至少要一层'**
  String get ruleNeedStep;

  /// No description provided for @budgetsHint.
  ///
  /// In zh, this message translates to:
  /// **'每个月给分店或分类一个数字。已送达的和已承诺的（批了还没下单、发出还没送到）算用掉；会超的申请单审批助手会标出来。'**
  String get budgetsHint;

  /// No description provided for @budgetsNotInPlan.
  ///
  /// In zh, this message translates to:
  /// **'你们的方案没有预算功能。'**
  String get budgetsNotInPlan;

  /// No description provided for @budgetsEmpty.
  ///
  /// In zh, this message translates to:
  /// **'这个月还没有预算'**
  String get budgetsEmpty;

  /// No description provided for @budgetsSaved.
  ///
  /// In zh, this message translates to:
  /// **'预算存好了'**
  String get budgetsSaved;

  /// No description provided for @budgetsFooter.
  ///
  /// In zh, this message translates to:
  /// **'金额是货价，不含运费。这一期「已送达」看批发商按的已送达；下一期改成看收货单。'**
  String get budgetsFooter;

  /// No description provided for @budgetAdd.
  ///
  /// In zh, this message translates to:
  /// **'加预算'**
  String get budgetAdd;

  /// No description provided for @budgetMonth.
  ///
  /// In zh, this message translates to:
  /// **'{month} 的预算'**
  String budgetMonth(String month);

  /// No description provided for @budgetScope.
  ///
  /// In zh, this message translates to:
  /// **'管什么'**
  String get budgetScope;

  /// No description provided for @budgetAmount.
  ///
  /// In zh, this message translates to:
  /// **'预算'**
  String get budgetAmount;

  /// No description provided for @budgetReceived.
  ///
  /// In zh, this message translates to:
  /// **'已送达'**
  String get budgetReceived;

  /// No description provided for @budgetCommitted.
  ///
  /// In zh, this message translates to:
  /// **'已承诺'**
  String get budgetCommitted;

  /// No description provided for @budgetRemaining.
  ///
  /// In zh, this message translates to:
  /// **'剩下'**
  String get budgetRemaining;

  /// No description provided for @budgetAllSites.
  ///
  /// In zh, this message translates to:
  /// **'全部分店'**
  String get budgetAllSites;

  /// No description provided for @budgetAllCategories.
  ///
  /// In zh, this message translates to:
  /// **'全部分类'**
  String get budgetAllCategories;

  /// No description provided for @budgetCategory.
  ///
  /// In zh, this message translates to:
  /// **'分类'**
  String get budgetCategory;

  /// No description provided for @budgetOverBy.
  ///
  /// In zh, this message translates to:
  /// **'超了 {amount}'**
  String budgetOverBy(String amount);

  /// No description provided for @budgetEditTitle.
  ///
  /// In zh, this message translates to:
  /// **'改预算（RM）'**
  String get budgetEditTitle;

  /// No description provided for @budgetDeleteTitle.
  ///
  /// In zh, this message translates to:
  /// **'删除这个预算？'**
  String get budgetDeleteTitle;

  /// No description provided for @budgetBadAmount.
  ///
  /// In zh, this message translates to:
  /// **'金额看不懂（例：5000）'**
  String get budgetBadAmount;

  /// No description provided for @budgetDuplicate.
  ///
  /// In zh, this message translates to:
  /// **'这个分店 + 分类已经有预算了'**
  String get budgetDuplicate;

  /// No description provided for @inboxPrSubmitted.
  ///
  /// In zh, this message translates to:
  /// **'申请单 {no} 等你审批'**
  String inboxPrSubmitted(String no);

  /// No description provided for @inboxPrSubmittedBody.
  ///
  /// In zh, this message translates to:
  /// **'{requester}（{site}）申请 {amount}'**
  String inboxPrSubmittedBody(String requester, String site, String amount);

  /// No description provided for @inboxPrApproved.
  ///
  /// In zh, this message translates to:
  /// **'申请单 {no} 批准了'**
  String inboxPrApproved(String no);

  /// No description provided for @inboxPrReturned.
  ///
  /// In zh, this message translates to:
  /// **'申请单 {no} 退回修改'**
  String inboxPrReturned(String no);

  /// No description provided for @inboxPrRejected.
  ///
  /// In zh, this message translates to:
  /// **'申请单 {no} 没有批准'**
  String inboxPrRejected(String no);

  /// No description provided for @inboxPrReason.
  ///
  /// In zh, this message translates to:
  /// **'{by}：{reason}'**
  String inboxPrReason(String by, String reason);

  /// No description provided for @inboxPoIssued.
  ///
  /// In zh, this message translates to:
  /// **'申请单 {no} 的采购单发出了'**
  String inboxPoIssued(String no);

  /// No description provided for @inboxPoBlocked.
  ///
  /// In zh, this message translates to:
  /// **'申请单 {no} 有采购单没发出去'**
  String inboxPoBlocked(String no);

  /// No description provided for @inboxPoBlockedReapproval.
  ///
  /// In zh, this message translates to:
  /// **'价钱涨了，要重新审批'**
  String get inboxPoBlockedReapproval;

  /// No description provided for @inboxPoBlockedSupplier.
  ///
  /// In zh, this message translates to:
  /// **'{supplier} 说缺货，{po} 取消了'**
  String inboxPoBlockedSupplier(String supplier, String po);

  /// No description provided for @inboxPoBlockedSkipped.
  ///
  /// In zh, this message translates to:
  /// **'有批发商没发成，请打开申请单看'**
  String get inboxPoBlockedSkipped;

  /// No description provided for @errStateChanged.
  ///
  /// In zh, this message translates to:
  /// **'这张单的状态变了，请重新整理'**
  String get errStateChanged;

  /// No description provided for @errReqEmpty.
  ///
  /// In zh, this message translates to:
  /// **'申请单是空的'**
  String get errReqEmpty;

  /// No description provided for @errReqProblems.
  ///
  /// In zh, this message translates to:
  /// **'有几行有问题，改好才能送出'**
  String get errReqProblems;

  /// No description provided for @errPriceChanged.
  ///
  /// In zh, this message translates to:
  /// **'价钱刚改了，请再看一次总额'**
  String get errPriceChanged;

  /// No description provided for @errNoApprover.
  ///
  /// In zh, this message translates to:
  /// **'第 {step} 层找不到能批的人，请 admin 看审批规则和成员'**
  String errNoApprover(String step);

  /// No description provided for @errStepDecided.
  ///
  /// In zh, this message translates to:
  /// **'这一层已经有人批了'**
  String get errStepDecided;

  /// No description provided for @errApproveOwn.
  ///
  /// In zh, this message translates to:
  /// **'不能批自己的申请单'**
  String get errApproveOwn;

  /// No description provided for @errApprovedStep.
  ///
  /// In zh, this message translates to:
  /// **'你已经批过这张单的另一层'**
  String get errApprovedStep;

  /// No description provided for @errNeedReason.
  ///
  /// In zh, this message translates to:
  /// **'请写原因'**
  String get errNeedReason;

  /// No description provided for @errInvalidRules.
  ///
  /// In zh, this message translates to:
  /// **'规则有地方不对，请检查'**
  String get errInvalidRules;

  /// No description provided for @errLocked.
  ///
  /// In zh, this message translates to:
  /// **'看不到这家批发商的价钱（公司方案停了？）'**
  String get errLocked;

  /// No description provided for @errUsePo.
  ///
  /// In zh, this message translates to:
  /// **'这张订单是采购单：请在采购单那里取消'**
  String get errUsePo;

  /// No description provided for @navReceiving.
  ///
  /// In zh, this message translates to:
  /// **'收货'**
  String get navReceiving;

  /// No description provided for @navInvoices.
  ///
  /// In zh, this message translates to:
  /// **'发票和对账'**
  String get navInvoices;

  /// No description provided for @navSuppliers.
  ///
  /// In zh, this message translates to:
  /// **'供应商和记账'**
  String get navSuppliers;

  /// No description provided for @navStatements.
  ///
  /// In zh, this message translates to:
  /// **'月结单和付款'**
  String get navStatements;

  /// No description provided for @recvHint.
  ///
  /// In zh, this message translates to:
  /// **'批发商确认了的采购单。货到了在这里开收货单：可以分几次收，坏的、送错的可以拒收。'**
  String get recvHint;

  /// No description provided for @recvFilterOpen.
  ///
  /// In zh, this message translates to:
  /// **'等收货'**
  String get recvFilterOpen;

  /// No description provided for @recvFilterDone.
  ///
  /// In zh, this message translates to:
  /// **'已收完'**
  String get recvFilterDone;

  /// No description provided for @recvEmpty.
  ///
  /// In zh, this message translates to:
  /// **'没有等收货的采购单'**
  String get recvEmpty;

  /// No description provided for @recvEmptyDone.
  ///
  /// In zh, this message translates to:
  /// **'还没有收完的采购单'**
  String get recvEmptyDone;

  /// No description provided for @recvColReceived.
  ///
  /// In zh, this message translates to:
  /// **'已收货'**
  String get recvColReceived;

  /// No description provided for @recvProgress.
  ///
  /// In zh, this message translates to:
  /// **'{received} / {total}'**
  String recvProgress(String received, String total);

  /// No description provided for @recvReceive.
  ///
  /// In zh, this message translates to:
  /// **'收货'**
  String get recvReceive;

  /// No description provided for @recvTitle.
  ///
  /// In zh, this message translates to:
  /// **'收货 {no}'**
  String recvTitle(String no);

  /// No description provided for @recvNotAllowed.
  ///
  /// In zh, this message translates to:
  /// **'这张采购单现在不能收货（批发商还没确认、已经收完，或你管不到这个分店）。'**
  String get recvNotAllowed;

  /// No description provided for @recvLinesTitle.
  ///
  /// In zh, this message translates to:
  /// **'这次到了什么'**
  String get recvLinesTitle;

  /// No description provided for @recvAllArrived.
  ///
  /// In zh, this message translates to:
  /// **'全部到齐'**
  String get recvAllArrived;

  /// No description provided for @recvDoNo.
  ///
  /// In zh, this message translates to:
  /// **'送货单号码（可不填）'**
  String get recvDoNo;

  /// No description provided for @recvNote.
  ///
  /// In zh, this message translates to:
  /// **'备注（可不填）'**
  String get recvNote;

  /// No description provided for @recvConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确认收货'**
  String get recvConfirm;

  /// No description provided for @recvFinal.
  ///
  /// In zh, this message translates to:
  /// **'送出后不能改；写错了请管理员作废再开。'**
  String get recvFinal;

  /// No description provided for @recvNeedReason.
  ///
  /// In zh, this message translates to:
  /// **'拒收的要选原因'**
  String get recvNeedReason;

  /// No description provided for @recvDone.
  ///
  /// In zh, this message translates to:
  /// **'收货单开好了'**
  String get recvDone;

  /// No description provided for @recvLineInfo.
  ///
  /// In zh, this message translates to:
  /// **'订 {qty} {unit} · 已到 {received} · 还差 {remaining}'**
  String recvLineInfo(int qty, String unit, int received, int remaining);

  /// No description provided for @recvArrived.
  ///
  /// In zh, this message translates to:
  /// **'到了'**
  String get recvArrived;

  /// No description provided for @recvRejected.
  ///
  /// In zh, this message translates to:
  /// **'拒收'**
  String get recvRejected;

  /// No description provided for @recvReason.
  ///
  /// In zh, this message translates to:
  /// **'拒收原因'**
  String get recvReason;

  /// No description provided for @recvVoidTitle.
  ///
  /// In zh, this message translates to:
  /// **'作废收货单 {no}？'**
  String recvVoidTitle(String no);

  /// No description provided for @recvVoidHelp.
  ///
  /// In zh, this message translates to:
  /// **'作废后数量退回去，可以重新收。批准过的发票用到的数量不能作废。'**
  String get recvVoidHelp;

  /// No description provided for @recvVoidDone.
  ///
  /// In zh, this message translates to:
  /// **'收货单作废了'**
  String get recvVoidDone;

  /// No description provided for @recvReceipts.
  ///
  /// In zh, this message translates to:
  /// **'收货单'**
  String get recvReceipts;

  /// No description provided for @recvColGrn.
  ///
  /// In zh, this message translates to:
  /// **'收货单号'**
  String get recvColGrn;

  /// No description provided for @recvColWhen.
  ///
  /// In zh, this message translates to:
  /// **'时间'**
  String get recvColWhen;

  /// No description provided for @recvColBy.
  ///
  /// In zh, this message translates to:
  /// **'谁收的'**
  String get recvColBy;

  /// No description provided for @recvColItems.
  ///
  /// In zh, this message translates to:
  /// **'收了什么'**
  String get recvColItems;

  /// No description provided for @recvVoided.
  ///
  /// In zh, this message translates to:
  /// **'已作废'**
  String get recvVoided;

  /// No description provided for @recvAuto.
  ///
  /// In zh, this message translates to:
  /// **'系统自动'**
  String get recvAuto;

  /// No description provided for @recvLineRejected.
  ///
  /// In zh, this message translates to:
  /// **'{name}：接受 {accepted}，拒收 {rejected}（{reason}）'**
  String recvLineRejected(String name, int accepted, int rejected, String reason);

  /// No description provided for @recvLineAccepted.
  ///
  /// In zh, this message translates to:
  /// **'{name}：接受 {n}'**
  String recvLineAccepted(String name, int n);

  /// No description provided for @recvVoid.
  ///
  /// In zh, this message translates to:
  /// **'作废'**
  String get recvVoid;

  /// No description provided for @rejectDamaged.
  ///
  /// In zh, this message translates to:
  /// **'坏了 / 压坏'**
  String get rejectDamaged;

  /// No description provided for @rejectWrongItem.
  ///
  /// In zh, this message translates to:
  /// **'送错货'**
  String get rejectWrongItem;

  /// No description provided for @rejectExpired.
  ///
  /// In zh, this message translates to:
  /// **'过期'**
  String get rejectExpired;

  /// No description provided for @rejectQuality.
  ///
  /// In zh, this message translates to:
  /// **'品质不对'**
  String get rejectQuality;

  /// No description provided for @rejectOther.
  ///
  /// In zh, this message translates to:
  /// **'其他'**
  String get rejectOther;

  /// No description provided for @invHint.
  ///
  /// In zh, this message translates to:
  /// **'批发商的发票。系统已经跟采购单、收货单逐行对过：对得上的可以直接批，对不上的请先看清楚。'**
  String get invHint;

  /// No description provided for @invEmpty.
  ///
  /// In zh, this message translates to:
  /// **'没有发票'**
  String get invEmpty;

  /// No description provided for @invColNo.
  ///
  /// In zh, this message translates to:
  /// **'发票号码'**
  String get invColNo;

  /// No description provided for @invColMatch.
  ///
  /// In zh, this message translates to:
  /// **'对账'**
  String get invColMatch;

  /// No description provided for @invColDue.
  ///
  /// In zh, this message translates to:
  /// **'到期日'**
  String get invColDue;

  /// No description provided for @invExceptionLines.
  ///
  /// In zh, this message translates to:
  /// **'{n} 行对不上'**
  String invExceptionLines(int n);

  /// No description provided for @invApproveTitle.
  ///
  /// In zh, this message translates to:
  /// **'批准发票 {no}？'**
  String invApproveTitle(String no);

  /// No description provided for @invApproveExceptionHelp.
  ///
  /// In zh, this message translates to:
  /// **'这张发票跟采购单或收货数量不一样。要批准请写下原因（例如：批发商已经补送）。'**
  String get invApproveExceptionHelp;

  /// No description provided for @invApproveBody.
  ///
  /// In zh, this message translates to:
  /// **'金额 {amount}，{date} 到期。批准后会列进月结单。'**
  String invApproveBody(String amount, String date);

  /// No description provided for @invApprove.
  ///
  /// In zh, this message translates to:
  /// **'批准'**
  String get invApprove;

  /// No description provided for @invApproved.
  ///
  /// In zh, this message translates to:
  /// **'发票批准了'**
  String get invApproved;

  /// No description provided for @invDisputeTitle.
  ///
  /// In zh, this message translates to:
  /// **'对发票 {no} 有疑问？'**
  String invDisputeTitle(String no);

  /// No description provided for @invDisputeHelp.
  ///
  /// In zh, this message translates to:
  /// **'写下哪里不对。批发商会收到通知，要作废后重开。'**
  String get invDisputeHelp;

  /// No description provided for @invDisputed.
  ///
  /// In zh, this message translates to:
  /// **'已经通知批发商'**
  String get invDisputed;

  /// No description provided for @invDispute.
  ///
  /// In zh, this message translates to:
  /// **'有疑问'**
  String get invDispute;

  /// No description provided for @invTitle.
  ///
  /// In zh, this message translates to:
  /// **'发票 {no}'**
  String invTitle(String no);

  /// No description provided for @invSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'{supplier} · 采购单 {po}'**
  String invSubtitle(String supplier, String po);

  /// No description provided for @invBreakdown.
  ///
  /// In zh, this message translates to:
  /// **'货 {goods} + 运费 {shipping} + 税 {tax}'**
  String invBreakdown(String goods, String shipping, String tax);

  /// No description provided for @invDate.
  ///
  /// In zh, this message translates to:
  /// **'发票日期'**
  String get invDate;

  /// No description provided for @invApprovedBy.
  ///
  /// In zh, this message translates to:
  /// **'批准'**
  String get invApprovedBy;

  /// No description provided for @invExceptionNote.
  ///
  /// In zh, this message translates to:
  /// **'批准原因'**
  String get invExceptionNote;

  /// No description provided for @invDisputeReason.
  ///
  /// In zh, this message translates to:
  /// **'疑问'**
  String get invDisputeReason;

  /// No description provided for @invVoidReason.
  ///
  /// In zh, this message translates to:
  /// **'作废原因'**
  String get invVoidReason;

  /// No description provided for @invMatchTitle.
  ///
  /// In zh, this message translates to:
  /// **'三方对账：采购单 / 收货 / 发票'**
  String get invMatchTitle;

  /// No description provided for @invColOrdered.
  ///
  /// In zh, this message translates to:
  /// **'订的'**
  String get invColOrdered;

  /// No description provided for @invColReceived.
  ///
  /// In zh, this message translates to:
  /// **'收的'**
  String get invColReceived;

  /// No description provided for @invColInvoiced.
  ///
  /// In zh, this message translates to:
  /// **'开票'**
  String get invColInvoiced;

  /// No description provided for @invColPoPrice.
  ///
  /// In zh, this message translates to:
  /// **'采购单价'**
  String get invColPoPrice;

  /// No description provided for @invColPrice.
  ///
  /// In zh, this message translates to:
  /// **'发票单价'**
  String get invColPrice;

  /// No description provided for @invColResult.
  ///
  /// In zh, this message translates to:
  /// **'结果'**
  String get invColResult;

  /// No description provided for @invShippingOver.
  ///
  /// In zh, this message translates to:
  /// **'运费开了 {invoiced}，采购单只剩 {allowed} 可以开（运费只算一次）。'**
  String invShippingOver(String invoiced, String allowed);

  /// No description provided for @invMatchFooter.
  ///
  /// In zh, this message translates to:
  /// **'「开票」括号里的是别张发票已经开过的数量。超过公司设定的容许差额才算对不上。'**
  String get invMatchFooter;

  /// No description provided for @invStDraft.
  ///
  /// In zh, this message translates to:
  /// **'草稿'**
  String get invStDraft;

  /// No description provided for @invStSubmitted.
  ///
  /// In zh, this message translates to:
  /// **'已送出'**
  String get invStSubmitted;

  /// No description provided for @invStMatched.
  ///
  /// In zh, this message translates to:
  /// **'对得上'**
  String get invStMatched;

  /// No description provided for @invStException.
  ///
  /// In zh, this message translates to:
  /// **'对不上'**
  String get invStException;

  /// No description provided for @invStApproved.
  ///
  /// In zh, this message translates to:
  /// **'已批准'**
  String get invStApproved;

  /// No description provided for @invStDisputed.
  ///
  /// In zh, this message translates to:
  /// **'有疑问'**
  String get invStDisputed;

  /// No description provided for @invStPaid.
  ///
  /// In zh, this message translates to:
  /// **'已付清'**
  String get invStPaid;

  /// No description provided for @invStVoid.
  ///
  /// In zh, this message translates to:
  /// **'已作废'**
  String get invStVoid;

  /// No description provided for @matchMatched.
  ///
  /// In zh, this message translates to:
  /// **'对得上'**
  String get matchMatched;

  /// No description provided for @matchPrice.
  ///
  /// In zh, this message translates to:
  /// **'单价偏高'**
  String get matchPrice;

  /// No description provided for @matchQty.
  ///
  /// In zh, this message translates to:
  /// **'数量多过收的'**
  String get matchQty;

  /// No description provided for @matchNotReceived.
  ///
  /// In zh, this message translates to:
  /// **'还没收货'**
  String get matchNotReceived;

  /// No description provided for @matchNotOrdered.
  ///
  /// In zh, this message translates to:
  /// **'采购单没有这一行'**
  String get matchNotOrdered;

  /// No description provided for @creditHint.
  ///
  /// In zh, this message translates to:
  /// **'每一家买过的批发商：货到付款，还是记账几天。记账要批发商同意才生效；平台不经手货款。'**
  String get creditHint;

  /// No description provided for @creditEmpty.
  ///
  /// In zh, this message translates to:
  /// **'还没有跟批发商买过东西'**
  String get creditEmpty;

  /// No description provided for @creditColTerms.
  ///
  /// In zh, this message translates to:
  /// **'付款条件'**
  String get creditColTerms;

  /// No description provided for @creditColLimit.
  ///
  /// In zh, this message translates to:
  /// **'额度'**
  String get creditColLimit;

  /// No description provided for @creditColUsed.
  ///
  /// In zh, this message translates to:
  /// **'已经欠'**
  String get creditColUsed;

  /// No description provided for @creditColPending.
  ///
  /// In zh, this message translates to:
  /// **'申请'**
  String get creditColPending;

  /// No description provided for @creditPoCount.
  ///
  /// In zh, this message translates to:
  /// **'{n} 张采购单'**
  String creditPoCount(int n);

  /// No description provided for @creditNoLimit.
  ///
  /// In zh, this message translates to:
  /// **'不限'**
  String get creditNoLimit;

  /// No description provided for @creditPending.
  ///
  /// In zh, this message translates to:
  /// **'等回复：{days} 天，额度 {limit}'**
  String creditPending(int days, String limit);

  /// No description provided for @creditDeclined.
  ///
  /// In zh, this message translates to:
  /// **'批发商不同意'**
  String get creditDeclined;

  /// No description provided for @creditRevokedState.
  ///
  /// In zh, this message translates to:
  /// **'已取消记账'**
  String get creditRevokedState;

  /// No description provided for @creditChange.
  ///
  /// In zh, this message translates to:
  /// **'改条件'**
  String get creditChange;

  /// No description provided for @creditRequest.
  ///
  /// In zh, this message translates to:
  /// **'申请记账'**
  String get creditRequest;

  /// No description provided for @creditRevoke.
  ///
  /// In zh, this message translates to:
  /// **'取消记账'**
  String get creditRevoke;

  /// No description provided for @creditFooter.
  ///
  /// In zh, this message translates to:
  /// **'「已经欠」= 已批准还没付清的发票 + 发出了还没开发票的采购单。超过额度时，新的采购单发不出去。'**
  String get creditFooter;

  /// No description provided for @creditRequested.
  ///
  /// In zh, this message translates to:
  /// **'申请送给批发商了'**
  String get creditRequested;

  /// No description provided for @creditRevokeTitle.
  ///
  /// In zh, this message translates to:
  /// **'取消跟 {name} 的记账？'**
  String creditRevokeTitle(String name);

  /// No description provided for @creditRevokeBody.
  ///
  /// In zh, this message translates to:
  /// **'之后发的采购单改成货到付款；已经发的照原来的天数。'**
  String get creditRevokeBody;

  /// No description provided for @creditRevoked.
  ///
  /// In zh, this message translates to:
  /// **'记账取消了'**
  String get creditRevoked;

  /// No description provided for @creditRequestTitle.
  ///
  /// In zh, this message translates to:
  /// **'向 {name} 申请记账'**
  String creditRequestTitle(String name);

  /// No description provided for @creditRequestHelp.
  ///
  /// In zh, this message translates to:
  /// **'批发商同意以前照现在的条件。批发商可以改天数和额度。'**
  String get creditRequestHelp;

  /// No description provided for @creditDaysOption.
  ///
  /// In zh, this message translates to:
  /// **'{days} 天'**
  String creditDaysOption(int days);

  /// No description provided for @creditLimitLabel.
  ///
  /// In zh, this message translates to:
  /// **'额度（可不填）'**
  String get creditLimitLabel;

  /// No description provided for @creditLimitHelp.
  ///
  /// In zh, this message translates to:
  /// **'不填 = 不限'**
  String get creditLimitHelp;

  /// No description provided for @creditSend.
  ///
  /// In zh, this message translates to:
  /// **'送出申请'**
  String get creditSend;

  /// No description provided for @stmtHint.
  ///
  /// In zh, this message translates to:
  /// **'每个月每家批发商一张：已经批准、还没付清的发票。钱是公司自己转给批发商的，这里只是记录；批发商确认收到才算付了。'**
  String get stmtHint;

  /// No description provided for @stmtEmpty.
  ///
  /// In zh, this message translates to:
  /// **'还没有月结单（每月 1 号开上个月的）'**
  String get stmtEmpty;

  /// No description provided for @stmtColNo.
  ///
  /// In zh, this message translates to:
  /// **'月结单号'**
  String get stmtColNo;

  /// No description provided for @stmtColMonth.
  ///
  /// In zh, this message translates to:
  /// **'月份'**
  String get stmtColMonth;

  /// No description provided for @stmtColTotal.
  ///
  /// In zh, this message translates to:
  /// **'总额'**
  String get stmtColTotal;

  /// No description provided for @stmtColDue.
  ///
  /// In zh, this message translates to:
  /// **'还欠'**
  String get stmtColDue;

  /// No description provided for @stmtSettled.
  ///
  /// In zh, this message translates to:
  /// **'已付清'**
  String get stmtSettled;

  /// No description provided for @stmtOpen.
  ///
  /// In zh, this message translates to:
  /// **'还没付清'**
  String get stmtOpen;

  /// No description provided for @stmtSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'{supplier} · {month}'**
  String stmtSubtitle(String supplier, String month);

  /// No description provided for @stmtTotals.
  ///
  /// In zh, this message translates to:
  /// **'总额 {total}，已付 {paid}'**
  String stmtTotals(String total, String paid);

  /// No description provided for @stmtInvoices.
  ///
  /// In zh, this message translates to:
  /// **'这张月结单的发票'**
  String get stmtInvoices;

  /// No description provided for @payTitle.
  ///
  /// In zh, this message translates to:
  /// **'付款记录'**
  String get payTitle;

  /// No description provided for @payEmpty.
  ///
  /// In zh, this message translates to:
  /// **'还没有付款记录'**
  String get payEmpty;

  /// No description provided for @payColDate.
  ///
  /// In zh, this message translates to:
  /// **'付款日期'**
  String get payColDate;

  /// No description provided for @payColReference.
  ///
  /// In zh, this message translates to:
  /// **'参考号'**
  String get payColReference;

  /// No description provided for @payUnallocated.
  ///
  /// In zh, this message translates to:
  /// **'多付了 {amount}'**
  String payUnallocated(String amount);

  /// No description provided for @payFooter.
  ///
  /// In zh, this message translates to:
  /// **'平台不经手货款。批发商按「确认收到」之后，才会从最早到期的发票开始扣。'**
  String get payFooter;

  /// No description provided for @payRecorded.
  ///
  /// In zh, this message translates to:
  /// **'记下了，等批发商确认'**
  String get payRecorded;

  /// No description provided for @payRecord.
  ///
  /// In zh, this message translates to:
  /// **'记录付款'**
  String get payRecord;

  /// No description provided for @payRecordTitle.
  ///
  /// In zh, this message translates to:
  /// **'记录付给 {name} 的款'**
  String payRecordTitle(String name);

  /// No description provided for @payRecordHelp.
  ///
  /// In zh, this message translates to:
  /// **'请先用银行转给批发商，再在这里记下来。批发商确认收到才算。'**
  String get payRecordHelp;

  /// No description provided for @payReferenceHelp.
  ///
  /// In zh, this message translates to:
  /// **'例如银行转账的参考号'**
  String get payReferenceHelp;

  /// No description provided for @payStRecorded.
  ///
  /// In zh, this message translates to:
  /// **'等批发商确认'**
  String get payStRecorded;

  /// No description provided for @payStConfirmed.
  ///
  /// In zh, this message translates to:
  /// **'批发商确认收到'**
  String get payStConfirmed;

  /// No description provided for @payStDisputed.
  ///
  /// In zh, this message translates to:
  /// **'批发商说没收到'**
  String get payStDisputed;

  /// No description provided for @poColReceived.
  ///
  /// In zh, this message translates to:
  /// **'收 / 拒'**
  String get poColReceived;

  /// No description provided for @poColInvoiced.
  ///
  /// In zh, this message translates to:
  /// **'开票'**
  String get poColInvoiced;

  /// No description provided for @poCloseShort.
  ///
  /// In zh, this message translates to:
  /// **'剩下的不要了'**
  String get poCloseShort;

  /// No description provided for @poCloseShortTitle.
  ///
  /// In zh, this message translates to:
  /// **'{no}：剩下的不要了？'**
  String poCloseShortTitle(String no);

  /// No description provided for @poCloseShortHelp.
  ///
  /// In zh, this message translates to:
  /// **'还没到的货不再等，采购单当作收完。批发商会收到通知。'**
  String get poCloseShortHelp;

  /// No description provided for @poCloseShortDone.
  ///
  /// In zh, this message translates to:
  /// **'采购单当作收完了'**
  String get poCloseShortDone;

  /// No description provided for @poClose.
  ///
  /// In zh, this message translates to:
  /// **'关掉采购单'**
  String get poClose;

  /// No description provided for @poCloseTitle.
  ///
  /// In zh, this message translates to:
  /// **'关掉 {no}？'**
  String poCloseTitle(String no);

  /// No description provided for @poCloseHelp.
  ///
  /// In zh, this message translates to:
  /// **'已经收完的采购单不再等发票（例如批发商不开发票）。请写原因。'**
  String get poCloseHelp;

  /// No description provided for @poCloseDone.
  ///
  /// In zh, this message translates to:
  /// **'采购单关了'**
  String get poCloseDone;

  /// No description provided for @poInvoices.
  ///
  /// In zh, this message translates to:
  /// **'发票'**
  String get poInvoices;

  /// No description provided for @poShortClosed.
  ///
  /// In zh, this message translates to:
  /// **'剩下的不要了'**
  String get poShortClosed;

  /// No description provided for @poReceivedValue.
  ///
  /// In zh, this message translates to:
  /// **'已收货 {amount}'**
  String poReceivedValue(String amount);

  /// No description provided for @poLinesFooter.
  ///
  /// In zh, this message translates to:
  /// **'「收 / 拒」是收货单接受和拒收的数量；「开票」是批发商已经开发票的数量。'**
  String get poLinesFooter;

  /// No description provided for @homeToReceive.
  ///
  /// In zh, this message translates to:
  /// **'等收货'**
  String get homeToReceive;

  /// No description provided for @homeInvoicesToReview.
  ///
  /// In zh, this message translates to:
  /// **'发票等批准'**
  String get homeInvoicesToReview;

  /// No description provided for @homeStatementsDue.
  ///
  /// In zh, this message translates to:
  /// **'月结单还没付清'**
  String get homeStatementsDue;

  /// No description provided for @inboxInvoiceSubmitted.
  ///
  /// In zh, this message translates to:
  /// **'发票 {no} 等批准'**
  String inboxInvoiceSubmitted(String no);

  /// No description provided for @inboxInvoiceBody.
  ///
  /// In zh, this message translates to:
  /// **'{supplier}，{amount}，采购单 {po}'**
  String inboxInvoiceBody(String supplier, String amount, String po);

  /// No description provided for @inboxInvoiceException.
  ///
  /// In zh, this message translates to:
  /// **'发票 {no} 对不上'**
  String inboxInvoiceException(String no);

  /// No description provided for @inboxInvoiceDue.
  ///
  /// In zh, this message translates to:
  /// **'发票 {no} 快到期了'**
  String inboxInvoiceDue(String no);

  /// No description provided for @inboxInvoiceDueBody.
  ///
  /// In zh, this message translates to:
  /// **'{supplier}，还欠 {amount}，{date} 到期'**
  String inboxInvoiceDueBody(String supplier, String amount, String date);

  /// No description provided for @inboxStatement.
  ///
  /// In zh, this message translates to:
  /// **'月结单 {no}'**
  String inboxStatement(String no);

  /// No description provided for @inboxStatementBody.
  ///
  /// In zh, this message translates to:
  /// **'{supplier}，还欠 {amount}'**
  String inboxStatementBody(String supplier, String amount);

  /// No description provided for @inboxCreditDecided.
  ///
  /// In zh, this message translates to:
  /// **'{supplier} 回复了记账申请'**
  String inboxCreditDecided(String supplier);

  /// No description provided for @inboxCreditApproved.
  ///
  /// In zh, this message translates to:
  /// **'同意：{days} 天'**
  String inboxCreditApproved(int days);

  /// No description provided for @inboxCreditDeclined.
  ///
  /// In zh, this message translates to:
  /// **'不同意，照原来的条件'**
  String get inboxCreditDeclined;

  /// No description provided for @inboxCreditRevoked.
  ///
  /// In zh, this message translates to:
  /// **'取消了记账'**
  String get inboxCreditRevoked;

  /// No description provided for @inboxPaymentConfirmed.
  ///
  /// In zh, this message translates to:
  /// **'{supplier} 确认收到 {amount}'**
  String inboxPaymentConfirmed(String supplier, String amount);

  /// No description provided for @inboxPaymentDisputed.
  ///
  /// In zh, this message translates to:
  /// **'{supplier} 说没收到 {amount}'**
  String inboxPaymentDisputed(String supplier, String amount);

  /// No description provided for @inboxAutoReceived.
  ///
  /// In zh, this message translates to:
  /// **'{po} 已自动当成收到'**
  String inboxAutoReceived(String po);

  /// No description provided for @inboxAutoReceivedBody.
  ///
  /// In zh, this message translates to:
  /// **'{site} 超过期限没有开收货单'**
  String inboxAutoReceivedBody(String site);

  /// No description provided for @errOverReceipt.
  ///
  /// In zh, this message translates to:
  /// **'收的数量超过订的了，请重新看一下'**
  String get errOverReceipt;

  /// No description provided for @errNothingToInvoice.
  ///
  /// In zh, this message translates to:
  /// **'没有可以开发票的数量'**
  String get errNothingToInvoice;

  /// No description provided for @errDuplicateInvoiceNo.
  ///
  /// In zh, this message translates to:
  /// **'这个发票号码用过了'**
  String get errDuplicateInvoiceNo;

  /// No description provided for @errInvoiceState.
  ///
  /// In zh, this message translates to:
  /// **'这张发票的状态变了，请重新整理'**
  String get errInvoiceState;

  /// No description provided for @errInvalidDays.
  ///
  /// In zh, this message translates to:
  /// **'天数只能选 7、14、30、45、60'**
  String get errInvalidDays;

  /// No description provided for @errInvalidAmount.
  ///
  /// In zh, this message translates to:
  /// **'金额不对'**
  String get errInvalidAmount;

  /// No description provided for @navRfqs.
  ///
  /// In zh, this message translates to:
  /// **'询价'**
  String get navRfqs;

  /// No description provided for @rfqsHint.
  ///
  /// In zh, this message translates to:
  /// **'没上架的货、大量的货：邀请批发商报价或竞价，并排比较，选好了变成采购单。'**
  String get rfqsHint;

  /// No description provided for @rfqNew.
  ///
  /// In zh, this message translates to:
  /// **'开新询价'**
  String get rfqNew;

  /// No description provided for @rfqsEmpty.
  ///
  /// In zh, this message translates to:
  /// **'还没有询价'**
  String get rfqsEmpty;

  /// No description provided for @colRfq.
  ///
  /// In zh, this message translates to:
  /// **'询价'**
  String get colRfq;

  /// No description provided for @colQuotes.
  ///
  /// In zh, this message translates to:
  /// **'报价'**
  String get colQuotes;

  /// No description provided for @colDeadline.
  ///
  /// In zh, this message translates to:
  /// **'截止'**
  String get colDeadline;

  /// No description provided for @rfqQuoteCount.
  ///
  /// In zh, this message translates to:
  /// **'{n} / {m} 家'**
  String rfqQuoteCount(int n, int m);

  /// No description provided for @rfqStartsAt.
  ///
  /// In zh, this message translates to:
  /// **'{time} 开始'**
  String rfqStartsAt(String time);

  /// No description provided for @rfqAwardPending.
  ///
  /// In zh, this message translates to:
  /// **'中标等审批'**
  String get rfqAwardPending;

  /// No description provided for @rfqStDraft.
  ///
  /// In zh, this message translates to:
  /// **'草稿'**
  String get rfqStDraft;

  /// No description provided for @rfqStScheduled.
  ///
  /// In zh, this message translates to:
  /// **'还没开始'**
  String get rfqStScheduled;

  /// No description provided for @rfqStOpen.
  ///
  /// In zh, this message translates to:
  /// **'进行中'**
  String get rfqStOpen;

  /// No description provided for @rfqStClosed.
  ///
  /// In zh, this message translates to:
  /// **'已截止'**
  String get rfqStClosed;

  /// No description provided for @rfqStAwarded.
  ///
  /// In zh, this message translates to:
  /// **'已选中标'**
  String get rfqStAwarded;

  /// No description provided for @rfqStCancelled.
  ///
  /// In zh, this message translates to:
  /// **'已取消'**
  String get rfqStCancelled;

  /// No description provided for @rfqKindQuotation.
  ///
  /// In zh, this message translates to:
  /// **'公开报价'**
  String get rfqKindQuotation;

  /// No description provided for @rfqKindSealed.
  ///
  /// In zh, this message translates to:
  /// **'密封报价'**
  String get rfqKindSealed;

  /// No description provided for @rfqKindAuction.
  ///
  /// In zh, this message translates to:
  /// **'限时竞价'**
  String get rfqKindAuction;

  /// No description provided for @rfqKindQuotationHelp.
  ///
  /// In zh, this message translates to:
  /// **'批发商一报价你就看得到，随时可以还价、选中标。'**
  String get rfqKindQuotationHelp;

  /// No description provided for @rfqKindSealedHelp.
  ///
  /// In zh, this message translates to:
  /// **'截止之前谁都看不到价钱（只知道几家报了），截止时一起打开。比较公平。'**
  String get rfqKindSealedHelp;

  /// No description provided for @rfqKindAuctionHelp.
  ///
  /// In zh, this message translates to:
  /// **'在限定的时间里，批发商互相压价：每次出价要比上一次低，看得到自己的名次。结束后选最低的。'**
  String get rfqKindAuctionHelp;

  /// No description provided for @rfqInvInvited.
  ///
  /// In zh, this message translates to:
  /// **'已邀请'**
  String get rfqInvInvited;

  /// No description provided for @rfqInvViewed.
  ///
  /// In zh, this message translates to:
  /// **'看过了'**
  String get rfqInvViewed;

  /// No description provided for @rfqInvDeclined.
  ///
  /// In zh, this message translates to:
  /// **'不报价'**
  String get rfqInvDeclined;

  /// No description provided for @rfqInvQuoted.
  ///
  /// In zh, this message translates to:
  /// **'已报价'**
  String get rfqInvQuoted;

  /// No description provided for @rfqLeftDays.
  ///
  /// In zh, this message translates to:
  /// **'{d} 天 {h} 小时'**
  String rfqLeftDays(int d, int h);

  /// No description provided for @rfqLeftHours.
  ///
  /// In zh, this message translates to:
  /// **'{h} 小时 {m} 分'**
  String rfqLeftHours(int h, int m);

  /// No description provided for @rfqLeftDone.
  ///
  /// In zh, this message translates to:
  /// **'已截止'**
  String get rfqLeftDone;

  /// No description provided for @rfqEditTitle.
  ///
  /// In zh, this message translates to:
  /// **'改询价草稿'**
  String get rfqEditTitle;

  /// No description provided for @rfqEditHint.
  ///
  /// In zh, this message translates to:
  /// **'先存成草稿，再邀请批发商、发出。发出之后不能改内容。'**
  String get rfqEditHint;

  /// No description provided for @rfqSecBasics.
  ///
  /// In zh, this message translates to:
  /// **'基本资料'**
  String get rfqSecBasics;

  /// No description provided for @rfqFieldTitle.
  ///
  /// In zh, this message translates to:
  /// **'标题'**
  String get rfqFieldTitle;

  /// No description provided for @rfqFieldSite.
  ///
  /// In zh, this message translates to:
  /// **'送到哪个分店'**
  String get rfqFieldSite;

  /// No description provided for @rfqFieldNeededBy.
  ///
  /// In zh, this message translates to:
  /// **'哪天要用'**
  String get rfqFieldNeededBy;

  /// No description provided for @rfqFieldKind.
  ///
  /// In zh, this message translates to:
  /// **'方式'**
  String get rfqFieldKind;

  /// No description provided for @rfqAuctionNeedsPlan.
  ///
  /// In zh, this message translates to:
  /// **'限时竞价要 Pro 以上的方案。'**
  String get rfqAuctionNeedsPlan;

  /// No description provided for @rfqSecAuction.
  ///
  /// In zh, this message translates to:
  /// **'竞价时间和规则'**
  String get rfqSecAuction;

  /// No description provided for @rfqSecDeadline.
  ///
  /// In zh, this message translates to:
  /// **'截止时间'**
  String get rfqSecDeadline;

  /// No description provided for @rfqFieldDeadline.
  ///
  /// In zh, this message translates to:
  /// **'报价截止'**
  String get rfqFieldDeadline;

  /// No description provided for @rfqFieldStarts.
  ///
  /// In zh, this message translates to:
  /// **'竞价开始'**
  String get rfqFieldStarts;

  /// No description provided for @rfqFieldEnds.
  ///
  /// In zh, this message translates to:
  /// **'竞价结束'**
  String get rfqFieldEnds;

  /// No description provided for @rfqFieldDecrement.
  ///
  /// In zh, this message translates to:
  /// **'每次至少降（%）'**
  String get rfqFieldDecrement;

  /// No description provided for @rfqFieldExtend.
  ///
  /// In zh, this message translates to:
  /// **'最后几分钟出价就延长'**
  String get rfqFieldExtend;

  /// No description provided for @rfqRuleOwn.
  ///
  /// In zh, this message translates to:
  /// **'比自己上一次低就可以'**
  String get rfqRuleOwn;

  /// No description provided for @rfqRuleBest.
  ///
  /// In zh, this message translates to:
  /// **'一定要比现在最低的低'**
  String get rfqRuleBest;

  /// No description provided for @rfqShowRank.
  ///
  /// In zh, this message translates to:
  /// **'让批发商看到自己的名次'**
  String get rfqShowRank;

  /// No description provided for @rfqShowBest.
  ///
  /// In zh, this message translates to:
  /// **'让批发商看到现在的最低总价'**
  String get rfqShowBest;

  /// No description provided for @rfqShowBestHelp.
  ///
  /// In zh, this message translates to:
  /// **'只有金额，不会显示是哪一家。'**
  String get rfqShowBestHelp;

  /// No description provided for @rfqTimeHelp.
  ///
  /// In zh, this message translates to:
  /// **'时间用马来西亚时间，格式 2026-12-05 17:00。'**
  String get rfqTimeHelp;

  /// No description provided for @rfqSecLines.
  ///
  /// In zh, this message translates to:
  /// **'要的货'**
  String get rfqSecLines;

  /// No description provided for @rfqLinesHelp.
  ///
  /// In zh, this message translates to:
  /// **'一行一样货。写清楚规格，批发商才报得准。'**
  String get rfqLinesHelp;

  /// No description provided for @rfqLineDescription.
  ///
  /// In zh, this message translates to:
  /// **'货品'**
  String get rfqLineDescription;

  /// No description provided for @rfqLineSpec.
  ///
  /// In zh, this message translates to:
  /// **'规格（可不填）'**
  String get rfqLineSpec;

  /// No description provided for @rfqLineQty.
  ///
  /// In zh, this message translates to:
  /// **'数量'**
  String get rfqLineQty;

  /// No description provided for @rfqLineUnit.
  ///
  /// In zh, this message translates to:
  /// **'单位'**
  String get rfqLineUnit;

  /// No description provided for @rfqLinePack.
  ///
  /// In zh, this message translates to:
  /// **'每单位几个'**
  String get rfqLinePack;

  /// No description provided for @rfqLineTarget.
  ///
  /// In zh, this message translates to:
  /// **'心里的价钱 (RM)'**
  String get rfqLineTarget;

  /// No description provided for @rfqLineRemove.
  ///
  /// In zh, this message translates to:
  /// **'拿掉这一行'**
  String get rfqLineRemove;

  /// No description provided for @rfqLineAdd.
  ///
  /// In zh, this message translates to:
  /// **'加一行'**
  String get rfqLineAdd;

  /// No description provided for @rfqTargetHelp.
  ///
  /// In zh, this message translates to:
  /// **'心里的价钱只有自己公司看得到，批发商永远看不到。'**
  String get rfqTargetHelp;

  /// No description provided for @rfqSecTerms.
  ///
  /// In zh, this message translates to:
  /// **'条件'**
  String get rfqSecTerms;

  /// No description provided for @rfqFieldCredit.
  ///
  /// In zh, this message translates to:
  /// **'想要记账几天'**
  String get rfqFieldCredit;

  /// No description provided for @rfqFieldNotes.
  ///
  /// In zh, this message translates to:
  /// **'给批发商的备注'**
  String get rfqFieldNotes;

  /// No description provided for @rfqSaveDraft.
  ///
  /// In zh, this message translates to:
  /// **'存草稿'**
  String get rfqSaveDraft;

  /// No description provided for @rfqSaveHelp.
  ///
  /// In zh, this message translates to:
  /// **'存好之后去邀请批发商，再发出。'**
  String get rfqSaveHelp;

  /// No description provided for @rfqSaved.
  ///
  /// In zh, this message translates to:
  /// **'草稿存好了'**
  String get rfqSaved;

  /// No description provided for @rfqErrLine.
  ///
  /// In zh, this message translates to:
  /// **'第 {n} 行：要有货品名字和数量'**
  String rfqErrLine(int n);

  /// No description provided for @rfqErrTitle.
  ///
  /// In zh, this message translates to:
  /// **'请写标题'**
  String get rfqErrTitle;

  /// No description provided for @rfqErrSite.
  ///
  /// In zh, this message translates to:
  /// **'请选分店'**
  String get rfqErrSite;

  /// No description provided for @rfqErrDate.
  ///
  /// In zh, this message translates to:
  /// **'日期格式不对（例如 2026-12-09）'**
  String get rfqErrDate;

  /// No description provided for @rfqErrDateTime.
  ///
  /// In zh, this message translates to:
  /// **'时间格式不对（例如 2026-12-05 17:00）'**
  String get rfqErrDateTime;

  /// No description provided for @rfqPublishTitle.
  ///
  /// In zh, this message translates to:
  /// **'发出这张询价？'**
  String get rfqPublishTitle;

  /// No description provided for @rfqPublishBody.
  ///
  /// In zh, this message translates to:
  /// **'会通知 {n} 家批发商。发出之后不能改内容。'**
  String rfqPublishBody(int n);

  /// No description provided for @rfqPublish.
  ///
  /// In zh, this message translates to:
  /// **'发出'**
  String get rfqPublish;

  /// No description provided for @rfqPublished.
  ///
  /// In zh, this message translates to:
  /// **'发出了，已通知批发商'**
  String get rfqPublished;

  /// No description provided for @rfqCloseTitle.
  ///
  /// In zh, this message translates to:
  /// **'现在就截止？'**
  String get rfqCloseTitle;

  /// No description provided for @rfqCloseBody.
  ///
  /// In zh, this message translates to:
  /// **'截止之后批发商不能再报价。'**
  String get rfqCloseBody;

  /// No description provided for @rfqCloseNow.
  ///
  /// In zh, this message translates to:
  /// **'现在截止'**
  String get rfqCloseNow;

  /// No description provided for @rfqClosedDone.
  ///
  /// In zh, this message translates to:
  /// **'截止了'**
  String get rfqClosedDone;

  /// No description provided for @rfqReopenTitle.
  ///
  /// In zh, this message translates to:
  /// **'重开一轮'**
  String get rfqReopenTitle;

  /// No description provided for @rfqReopenHelp.
  ///
  /// In zh, this message translates to:
  /// **'给新的截止时间（马来西亚时间）。最多 3 轮。'**
  String get rfqReopenHelp;

  /// No description provided for @rfqReopened.
  ///
  /// In zh, this message translates to:
  /// **'重开了，已通知批发商'**
  String get rfqReopened;

  /// No description provided for @rfqReopen.
  ///
  /// In zh, this message translates to:
  /// **'重开一轮'**
  String get rfqReopen;

  /// No description provided for @rfqCancelTitle.
  ///
  /// In zh, this message translates to:
  /// **'取消 {no}？'**
  String rfqCancelTitle(String no);

  /// No description provided for @rfqCancelHelp.
  ///
  /// In zh, this message translates to:
  /// **'报过价的批发商会收到通知。'**
  String get rfqCancelHelp;

  /// No description provided for @rfqCancelled.
  ///
  /// In zh, this message translates to:
  /// **'询价取消了'**
  String get rfqCancelled;

  /// No description provided for @rfqCancel.
  ///
  /// In zh, this message translates to:
  /// **'取消询价'**
  String get rfqCancel;

  /// No description provided for @rfqInvitesSaved.
  ///
  /// In zh, this message translates to:
  /// **'邀请名单存好了'**
  String get rfqInvitesSaved;

  /// No description provided for @rfqCounterSent.
  ///
  /// In zh, this message translates to:
  /// **'还价送出了'**
  String get rfqCounterSent;

  /// No description provided for @rfqAwardTitle.
  ///
  /// In zh, this message translates to:
  /// **'选中标？'**
  String get rfqAwardTitle;

  /// No description provided for @rfqAwardBody.
  ///
  /// In zh, this message translates to:
  /// **'{lines} 行给 {suppliers} 家，共 {total}。会开一张中标申请单走公司的审批，批准后直接发采购单。'**
  String rfqAwardBody(int lines, int suppliers, String total);

  /// No description provided for @rfqAward.
  ///
  /// In zh, this message translates to:
  /// **'选中标'**
  String get rfqAward;

  /// No description provided for @rfqAwardAuto.
  ///
  /// In zh, this message translates to:
  /// **'{pr} 已自动批准，采购单发出了'**
  String rfqAwardAuto(String pr);

  /// No description provided for @rfqAwardSent.
  ///
  /// In zh, this message translates to:
  /// **'{pr} 送去审批了'**
  String rfqAwardSent(String pr);

  /// No description provided for @rfqEdit.
  ///
  /// In zh, this message translates to:
  /// **'改草稿'**
  String get rfqEdit;

  /// No description provided for @rfqInvite.
  ///
  /// In zh, this message translates to:
  /// **'邀请批发商'**
  String get rfqInvite;

  /// No description provided for @rfqDays.
  ///
  /// In zh, this message translates to:
  /// **'{n} 天'**
  String rfqDays(int n);

  /// No description provided for @rfqRound.
  ///
  /// In zh, this message translates to:
  /// **'第几轮'**
  String get rfqRound;

  /// No description provided for @rfqFromPr.
  ///
  /// In zh, this message translates to:
  /// **'来自申请单'**
  String get rfqFromPr;

  /// No description provided for @rfqCreatedBy.
  ///
  /// In zh, this message translates to:
  /// **'建立的人'**
  String get rfqCreatedBy;

  /// No description provided for @rfqClosesIn.
  ///
  /// In zh, this message translates to:
  /// **'离截止还有'**
  String get rfqClosesIn;

  /// No description provided for @rfqDraftHelp.
  ///
  /// In zh, this message translates to:
  /// **'这还是草稿：邀请批发商之后按「发出」。'**
  String get rfqDraftHelp;

  /// No description provided for @rfqCancelReason.
  ///
  /// In zh, this message translates to:
  /// **'取消原因：{reason}'**
  String rfqCancelReason(String reason);

  /// No description provided for @rfqSealedBanner.
  ///
  /// In zh, this message translates to:
  /// **'密封报价：截止之前看不到价钱。已经有 {n} 家报价。'**
  String rfqSealedBanner(int n);

  /// No description provided for @rfqBasicBanner.
  ///
  /// In zh, this message translates to:
  /// **'{m} 家里有 {n} 家报了价。价钱只有公司管理员和财务看得到。'**
  String rfqBasicBanner(int n, int m);

  /// No description provided for @rfqAwardedTo.
  ///
  /// In zh, this message translates to:
  /// **'给了谁'**
  String get rfqAwardedTo;

  /// No description provided for @rfqQty.
  ///
  /// In zh, this message translates to:
  /// **'{qty} {unit}'**
  String rfqQty(int qty, String unit);

  /// No description provided for @rfqQtyPack.
  ///
  /// In zh, this message translates to:
  /// **'{qty} {unit}（每{unit} {pack} 个）'**
  String rfqQtyPack(int qty, String unit, int pack);

  /// No description provided for @rfqSecInvites.
  ///
  /// In zh, this message translates to:
  /// **'邀请的批发商'**
  String get rfqSecInvites;

  /// No description provided for @rfqInvitesEmpty.
  ///
  /// In zh, this message translates to:
  /// **'还没邀请人'**
  String get rfqInvitesEmpty;

  /// No description provided for @rfqColQuote.
  ///
  /// In zh, this message translates to:
  /// **'报价总额'**
  String get rfqColQuote;

  /// No description provided for @rfqColTerms.
  ///
  /// In zh, this message translates to:
  /// **'交货 / 付款'**
  String get rfqColTerms;

  /// No description provided for @rfqQuotedHidden.
  ///
  /// In zh, this message translates to:
  /// **'报了（截止才看得到）'**
  String get rfqQuotedHidden;

  /// No description provided for @rfqTermsLead.
  ///
  /// In zh, this message translates to:
  /// **'{n} 天送到'**
  String rfqTermsLead(int n);

  /// No description provided for @rfqTermsCredit.
  ///
  /// In zh, this message translates to:
  /// **'记账 {n} 天'**
  String rfqTermsCredit(int n);

  /// No description provided for @rfqCod.
  ///
  /// In zh, this message translates to:
  /// **'货到付款'**
  String get rfqCod;

  /// No description provided for @rfqSecTimeline.
  ///
  /// In zh, this message translates to:
  /// **'记录'**
  String get rfqSecTimeline;

  /// No description provided for @rfqEvCreated.
  ///
  /// In zh, this message translates to:
  /// **'开了询价'**
  String get rfqEvCreated;

  /// No description provided for @rfqEvPublished.
  ///
  /// In zh, this message translates to:
  /// **'发出'**
  String get rfqEvPublished;

  /// No description provided for @rfqEvInvited.
  ///
  /// In zh, this message translates to:
  /// **'加邀请'**
  String get rfqEvInvited;

  /// No description provided for @rfqEvBid.
  ///
  /// In zh, this message translates to:
  /// **'报价'**
  String get rfqEvBid;

  /// No description provided for @rfqEvWithdrawn.
  ///
  /// In zh, this message translates to:
  /// **'撤回报价'**
  String get rfqEvWithdrawn;

  /// No description provided for @rfqEvDeclined.
  ///
  /// In zh, this message translates to:
  /// **'不报价'**
  String get rfqEvDeclined;

  /// No description provided for @rfqEvCounterSent.
  ///
  /// In zh, this message translates to:
  /// **'还价'**
  String get rfqEvCounterSent;

  /// No description provided for @rfqEvCounterAccepted.
  ///
  /// In zh, this message translates to:
  /// **'接受还价'**
  String get rfqEvCounterAccepted;

  /// No description provided for @rfqEvCounterRejected.
  ///
  /// In zh, this message translates to:
  /// **'不接受还价'**
  String get rfqEvCounterRejected;

  /// No description provided for @rfqEvCounterExpired.
  ///
  /// In zh, this message translates to:
  /// **'还价过期'**
  String get rfqEvCounterExpired;

  /// No description provided for @rfqEvAuctionStarted.
  ///
  /// In zh, this message translates to:
  /// **'竞价开始'**
  String get rfqEvAuctionStarted;

  /// No description provided for @rfqEvAuctionBid.
  ///
  /// In zh, this message translates to:
  /// **'出价'**
  String get rfqEvAuctionBid;

  /// No description provided for @rfqEvExtended.
  ///
  /// In zh, this message translates to:
  /// **'自动延长'**
  String get rfqEvExtended;

  /// No description provided for @rfqEvClosed.
  ///
  /// In zh, this message translates to:
  /// **'截止'**
  String get rfqEvClosed;

  /// No description provided for @rfqEvReopened.
  ///
  /// In zh, this message translates to:
  /// **'重开一轮'**
  String get rfqEvReopened;

  /// No description provided for @rfqEvCancelled.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get rfqEvCancelled;

  /// No description provided for @rfqEvAwardProposed.
  ///
  /// In zh, this message translates to:
  /// **'选中标（等审批）'**
  String get rfqEvAwardProposed;

  /// No description provided for @rfqEvAwarded.
  ///
  /// In zh, this message translates to:
  /// **'中标，采购单发出'**
  String get rfqEvAwarded;

  /// No description provided for @rfqEvAwardRejected.
  ///
  /// In zh, this message translates to:
  /// **'中标没有批准'**
  String get rfqEvAwardRejected;

  /// No description provided for @rfqAwardApproved.
  ///
  /// In zh, this message translates to:
  /// **'已选中标：{names}，共 {total}。'**
  String rfqAwardApproved(String names, String total);

  /// No description provided for @rfqAwardRejected.
  ///
  /// In zh, this message translates to:
  /// **'中标申请单 {pr} 没有批准，可以重新选。'**
  String rfqAwardRejected(String pr);

  /// No description provided for @rfqAwardWaiting.
  ///
  /// In zh, this message translates to:
  /// **'中标申请单 {pr} 在等审批：{names}，共 {total}。'**
  String rfqAwardWaiting(String pr, String names, String total);

  /// No description provided for @rfqMonitorTitle.
  ///
  /// In zh, this message translates to:
  /// **'竞价实时看板'**
  String get rfqMonitorTitle;

  /// No description provided for @rfqLive.
  ///
  /// In zh, this message translates to:
  /// **'进行中'**
  String get rfqLive;

  /// No description provided for @rfqStartsIn.
  ///
  /// In zh, this message translates to:
  /// **'离开始还有'**
  String get rfqStartsIn;

  /// No description provided for @rfqEndsIn.
  ///
  /// In zh, this message translates to:
  /// **'离结束还有'**
  String get rfqEndsIn;

  /// No description provided for @rfqEnded.
  ///
  /// In zh, this message translates to:
  /// **'结束了'**
  String get rfqEnded;

  /// No description provided for @rfqBestTotal.
  ///
  /// In zh, this message translates to:
  /// **'现在最低总价'**
  String get rfqBestTotal;

  /// No description provided for @rfqBidders.
  ///
  /// In zh, this message translates to:
  /// **'出价的批发商'**
  String get rfqBidders;

  /// No description provided for @rfqBidCount.
  ///
  /// In zh, this message translates to:
  /// **'出价次数'**
  String get rfqBidCount;

  /// No description provided for @rfqExtensions.
  ///
  /// In zh, this message translates to:
  /// **'延长次数'**
  String get rfqExtensions;

  /// No description provided for @rfqAuctionRules.
  ///
  /// In zh, this message translates to:
  /// **'每次至少降 {pct}%；最后 {minutes} 分钟有人出价就延长 {minutes} 分钟；{rule}。'**
  String rfqAuctionRules(String pct, int minutes, String rule);

  /// No description provided for @rfqRanking.
  ///
  /// In zh, this message translates to:
  /// **'现在的名次'**
  String get rfqRanking;

  /// No description provided for @rfqNoBidsYet.
  ///
  /// In zh, this message translates to:
  /// **'还没有人出价'**
  String get rfqNoBidsYet;

  /// No description provided for @rfqBidLog.
  ///
  /// In zh, this message translates to:
  /// **'最近的出价'**
  String get rfqBidLog;

  /// No description provided for @rfqCannotSupply.
  ///
  /// In zh, this message translates to:
  /// **'不能供'**
  String get rfqCannotSupply;

  /// No description provided for @rfqLowest.
  ///
  /// In zh, this message translates to:
  /// **'最低'**
  String get rfqLowest;

  /// No description provided for @rfqLineTotal.
  ///
  /// In zh, this message translates to:
  /// **'这一行 {total}'**
  String rfqLineTotal(String total);

  /// No description provided for @rfqPerPiece.
  ///
  /// In zh, this message translates to:
  /// **'每个 {sen} 仙'**
  String rfqPerPiece(String sen);

  /// No description provided for @rfqAlt.
  ///
  /// In zh, this message translates to:
  /// **'替代品：{desc}'**
  String rfqAlt(String desc);

  /// No description provided for @rfqBidAwarded.
  ///
  /// In zh, this message translates to:
  /// **'中标'**
  String get rfqBidAwarded;

  /// No description provided for @rfqBidNotAwarded.
  ///
  /// In zh, this message translates to:
  /// **'没中'**
  String get rfqBidNotAwarded;

  /// No description provided for @rfqSourceBuyer.
  ///
  /// In zh, this message translates to:
  /// **'买方录入'**
  String get rfqSourceBuyer;

  /// No description provided for @rfqSourceCounter.
  ///
  /// In zh, this message translates to:
  /// **'还价后'**
  String get rfqSourceCounter;

  /// No description provided for @rfqCounterWaiting.
  ///
  /// In zh, this message translates to:
  /// **'还价等回复'**
  String get rfqCounterWaiting;

  /// No description provided for @rfqGoods.
  ///
  /// In zh, this message translates to:
  /// **'货价'**
  String get rfqGoods;

  /// No description provided for @rfqShipping.
  ///
  /// In zh, this message translates to:
  /// **'运费'**
  String get rfqShipping;

  /// No description provided for @rfqTotal.
  ///
  /// In zh, this message translates to:
  /// **'总额'**
  String get rfqTotal;

  /// No description provided for @rfqLeadTime.
  ///
  /// In zh, this message translates to:
  /// **'几天送到'**
  String get rfqLeadTime;

  /// No description provided for @rfqCreditTerms.
  ///
  /// In zh, this message translates to:
  /// **'付款'**
  String get rfqCreditTerms;

  /// No description provided for @rfqSecCompare.
  ///
  /// In zh, this message translates to:
  /// **'报价比较'**
  String get rfqSecCompare;

  /// No description provided for @rfqCompareHelp.
  ///
  /// In zh, this message translates to:
  /// **'每一行按一下选要跟哪一家买（可以不同行给不同家），或用下面的按钮一键选。'**
  String get rfqCompareHelp;

  /// No description provided for @rfqCompareReadOnly.
  ///
  /// In zh, this message translates to:
  /// **'每一行最低的价钱标了出来。'**
  String get rfqCompareReadOnly;

  /// No description provided for @rfqBestSingle.
  ///
  /// In zh, this message translates to:
  /// **'一家全包最便宜 {total}'**
  String rfqBestSingle(String total);

  /// No description provided for @rfqBestSplit.
  ///
  /// In zh, this message translates to:
  /// **'每行选最便宜 {total}'**
  String rfqBestSplit(String total);

  /// No description provided for @rfqPickHint.
  ///
  /// In zh, this message translates to:
  /// **'还没选'**
  String get rfqPickHint;

  /// No description provided for @rfqPicked.
  ///
  /// In zh, this message translates to:
  /// **'选了 {n} / {m} 行，共 {total}（含运费）'**
  String rfqPicked(int n, int m, String total);

  /// No description provided for @rfqAwardHelp.
  ///
  /// In zh, this message translates to:
  /// **'中标也要走公司的审批；从已批准的申请单来、又没超过批准金额的会自动批准。'**
  String get rfqAwardHelp;

  /// No description provided for @rfqTargetIs.
  ///
  /// In zh, this message translates to:
  /// **'心里的价钱 {price}'**
  String rfqTargetIs(String price);

  /// No description provided for @rfqCounter.
  ///
  /// In zh, this message translates to:
  /// **'还价'**
  String get rfqCounter;

  /// No description provided for @rfqCounterLeft.
  ///
  /// In zh, this message translates to:
  /// **'还价（还可以 {n} 次）'**
  String rfqCounterLeft(int n);

  /// No description provided for @rfqCounterNone.
  ///
  /// In zh, this message translates to:
  /// **'不能再还价'**
  String get rfqCounterNone;

  /// No description provided for @rfqInviteTitle.
  ///
  /// In zh, this message translates to:
  /// **'邀请批发商'**
  String get rfqInviteTitle;

  /// No description provided for @rfqInviteHelp.
  ///
  /// In zh, this message translates to:
  /// **'送这一区、有卖这些货的排在前面。只能邀请已经审核通过的批发商。'**
  String get rfqInviteHelp;

  /// No description provided for @rfqInviteHelpLive.
  ///
  /// In zh, this message translates to:
  /// **'已经发出了：只能再加人，不能拿掉。新加的会马上收到通知。'**
  String get rfqInviteHelpLive;

  /// No description provided for @rfqSuggestDelivers.
  ///
  /// In zh, this message translates to:
  /// **'送这一区'**
  String get rfqSuggestDelivers;

  /// No description provided for @rfqSuggestNoDelivery.
  ///
  /// In zh, this message translates to:
  /// **'平常不送这一区'**
  String get rfqSuggestNoDelivery;

  /// No description provided for @rfqSuggestMatched.
  ///
  /// In zh, this message translates to:
  /// **'有卖 {n} 样'**
  String rfqSuggestMatched(int n);

  /// No description provided for @rfqSuggestBought.
  ///
  /// In zh, this message translates to:
  /// **'买过'**
  String get rfqSuggestBought;

  /// No description provided for @rfqInviteSave.
  ///
  /// In zh, this message translates to:
  /// **'邀请这 {n} 家'**
  String rfqInviteSave(int n);

  /// No description provided for @rfqCounterTitle.
  ///
  /// In zh, this message translates to:
  /// **'向 {name} 还价'**
  String rfqCounterTitle(String name);

  /// No description provided for @rfqCounterHelp.
  ///
  /// In zh, this message translates to:
  /// **'只填要改的行。对方可以接受（变成新的报价）或不接受，48 小时没回就过期。'**
  String get rfqCounterHelp;

  /// No description provided for @rfqCounterNow.
  ///
  /// In zh, this message translates to:
  /// **'现在报 {price}'**
  String rfqCounterNow(String price);

  /// No description provided for @rfqCounterPrice.
  ///
  /// In zh, this message translates to:
  /// **'你的价钱'**
  String get rfqCounterPrice;

  /// No description provided for @rfqCounterMessage.
  ///
  /// In zh, this message translates to:
  /// **'留言（可不填）'**
  String get rfqCounterMessage;

  /// No description provided for @rfqCounterNeedPrice.
  ///
  /// In zh, this message translates to:
  /// **'至少填一行的价钱'**
  String get rfqCounterNeedPrice;

  /// No description provided for @rfqCounterSend.
  ///
  /// In zh, this message translates to:
  /// **'送出还价'**
  String get rfqCounterSend;

  /// No description provided for @rfqFromRequisition.
  ///
  /// In zh, this message translates to:
  /// **'开询价'**
  String get rfqFromRequisition;

  /// No description provided for @rfqFromRequisitionDone.
  ///
  /// In zh, this message translates to:
  /// **'询价草稿开好了'**
  String get rfqFromRequisitionDone;

  /// No description provided for @reqFromRfq.
  ///
  /// In zh, this message translates to:
  /// **'询价中标'**
  String get reqFromRfq;

  /// No description provided for @errRfqNotOpen.
  ///
  /// In zh, this message translates to:
  /// **'这张询价已经截止了'**
  String get errRfqNotOpen;

  /// No description provided for @errRfqState.
  ///
  /// In zh, this message translates to:
  /// **'这张询价的状态变了，请重新整理'**
  String get errRfqState;

  /// No description provided for @errRfqSealed.
  ///
  /// In zh, this message translates to:
  /// **'密封报价：截止之前看不到'**
  String get errRfqSealed;

  /// No description provided for @errAuctionNeedsTwo.
  ///
  /// In zh, this message translates to:
  /// **'竞价至少要邀请两家批发商'**
  String get errAuctionNeedsTwo;

  /// No description provided for @errAuctionWindow.
  ///
  /// In zh, this message translates to:
  /// **'竞价要在将来开始，长度 15 分钟到 7 天'**
  String get errAuctionWindow;

  /// No description provided for @errQuoteDeadline.
  ///
  /// In zh, this message translates to:
  /// **'截止时间要在将来'**
  String get errQuoteDeadline;

  /// No description provided for @errRfqInvites.
  ///
  /// In zh, this message translates to:
  /// **'还没邀请批发商'**
  String get errRfqInvites;

  /// No description provided for @errRfqLines.
  ///
  /// In zh, this message translates to:
  /// **'至少要有一行货'**
  String get errRfqLines;

  /// No description provided for @errCounterLimit.
  ///
  /// In zh, this message translates to:
  /// **'这一家已经还过最多次数了'**
  String get errCounterLimit;

  /// No description provided for @errCounterNotAllowed.
  ///
  /// In zh, this message translates to:
  /// **'现在不能还价'**
  String get errCounterNotAllowed;

  /// No description provided for @errInvalidAward.
  ///
  /// In zh, this message translates to:
  /// **'选的报价不能中标了（可能改过、撤回了），请重新整理'**
  String get errInvalidAward;

  /// No description provided for @errNoSourcingLines.
  ///
  /// In zh, this message translates to:
  /// **'这张申请单没有要找货的行'**
  String get errNoSourcingLines;

  /// No description provided for @inboxRfqBid.
  ///
  /// In zh, this message translates to:
  /// **'{no} 收到报价'**
  String inboxRfqBid(String no);

  /// No description provided for @inboxRfqBidBody.
  ///
  /// In zh, this message translates to:
  /// **'{name} 报价 {total}'**
  String inboxRfqBidBody(String name, String total);

  /// No description provided for @inboxRfqBidSealed.
  ///
  /// In zh, this message translates to:
  /// **'{name} 报价了（截止后一起打开）'**
  String inboxRfqBidSealed(String name);

  /// No description provided for @inboxRfqCounterAccepted.
  ///
  /// In zh, this message translates to:
  /// **'{name} 接受了还价，新总额 {total}'**
  String inboxRfqCounterAccepted(String name, String total);

  /// No description provided for @inboxRfqCounterRejected.
  ///
  /// In zh, this message translates to:
  /// **'{name} 不接受还价'**
  String inboxRfqCounterRejected(String name);

  /// No description provided for @inboxRfqClosed.
  ///
  /// In zh, this message translates to:
  /// **'{no} 截止了'**
  String inboxRfqClosed(String no);

  /// No description provided for @inboxRfqClosedBody.
  ///
  /// In zh, this message translates to:
  /// **'收到 {n} 份报价，可以比较、选中标了'**
  String inboxRfqClosedBody(int n);

  /// No description provided for @inboxRfqAwardRejected.
  ///
  /// In zh, this message translates to:
  /// **'中标申请单 {pr} 没有批准，可以重新选'**
  String inboxRfqAwardRejected(String pr);
}

class _L10nDelegate extends LocalizationsDelegate<L10n> {
  const _L10nDelegate();

  @override
  Future<L10n> load(Locale locale) {
    return SynchronousFuture<L10n>(lookupL10n(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en', 'ms', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_L10nDelegate old) => false;
}

L10n lookupL10n(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return L10nEn();
    case 'ms':
      return L10nMs();
    case 'zh':
      return L10nZh();
  }

  throw FlutterError(
    'L10n.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
