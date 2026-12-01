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
  /// **'新山批发'**
  String get appTitle;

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

  /// No description provided for @ok.
  ///
  /// In zh, this message translates to:
  /// **'好'**
  String get ok;

  /// No description provided for @save.
  ///
  /// In zh, this message translates to:
  /// **'保存'**
  String get save;

  /// No description provided for @next.
  ///
  /// In zh, this message translates to:
  /// **'下一步'**
  String get next;

  /// No description provided for @back.
  ///
  /// In zh, this message translates to:
  /// **'返回'**
  String get back;

  /// No description provided for @optional.
  ///
  /// In zh, this message translates to:
  /// **'可以不填'**
  String get optional;

  /// No description provided for @errNetwork.
  ///
  /// In zh, this message translates to:
  /// **'连不上网络，请检查网络再试'**
  String get errNetwork;

  /// No description provided for @errUnknown.
  ///
  /// In zh, this message translates to:
  /// **'出了点问题，请再试一次'**
  String get errUnknown;

  /// No description provided for @errAuth.
  ///
  /// In zh, this message translates to:
  /// **'验证码不对或过期了，请再试一次'**
  String get errAuth;

  /// No description provided for @errNotAllowed.
  ///
  /// In zh, this message translates to:
  /// **'你没有权限做这件事'**
  String get errNotAllowed;

  /// No description provided for @errPriceChanged.
  ///
  /// In zh, this message translates to:
  /// **'刚刚有批发商改了价钱，请再看一次总额'**
  String get errPriceChanged;

  /// No description provided for @errCartHasProblems.
  ///
  /// In zh, this message translates to:
  /// **'购物车里有问题，请先处理红色的部分'**
  String get errCartHasProblems;

  /// No description provided for @errCartEmpty.
  ///
  /// In zh, this message translates to:
  /// **'购物车是空的'**
  String get errCartEmpty;

  /// No description provided for @errUnlockCooldown.
  ///
  /// In zh, this message translates to:
  /// **'现在还不能换掉已选的批发商'**
  String get errUnlockCooldown;

  /// No description provided for @errTooManyWholesalers.
  ///
  /// In zh, this message translates to:
  /// **'免费版选的批发商太多了'**
  String get errTooManyWholesalers;

  /// No description provided for @errWholesalerNotAvailable.
  ///
  /// In zh, this message translates to:
  /// **'这家批发商现在不送你那区'**
  String get errWholesalerNotAvailable;

  /// No description provided for @errInvalidTransition.
  ///
  /// In zh, this message translates to:
  /// **'订单状态已经变了，请刷新再看'**
  String get errInvalidTransition;

  /// No description provided for @errOrderNotDelivered.
  ///
  /// In zh, this message translates to:
  /// **'货还没送到，送到后才能评价'**
  String get errOrderNotDelivered;

  /// No description provided for @errNoPreviousOrder.
  ///
  /// In zh, this message translates to:
  /// **'你还没下过单'**
  String get errNoPreviousOrder;

  /// No description provided for @languagePageTitle.
  ///
  /// In zh, this message translates to:
  /// **'请选择语言 · Choose language · Pilih bahasa'**
  String get languagePageTitle;

  /// No description provided for @loginTitle.
  ///
  /// In zh, this message translates to:
  /// **'用手机号登录'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'我们会发一个验证码到你的手机'**
  String get loginSubtitle;

  /// No description provided for @phoneLabel.
  ///
  /// In zh, this message translates to:
  /// **'手机号码'**
  String get phoneLabel;

  /// No description provided for @phoneInvalid.
  ///
  /// In zh, this message translates to:
  /// **'这不像手机号码，请再检查一次'**
  String get phoneInvalid;

  /// No description provided for @sendCode.
  ///
  /// In zh, this message translates to:
  /// **'发送验证码'**
  String get sendCode;

  /// No description provided for @otpTitle.
  ///
  /// In zh, this message translates to:
  /// **'输入验证码'**
  String get otpTitle;

  /// No description provided for @otpSentTo.
  ///
  /// In zh, this message translates to:
  /// **'验证码已经发到 {phone}'**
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

  /// No description provided for @registerTitle.
  ///
  /// In zh, this message translates to:
  /// **'开你的店'**
  String get registerTitle;

  /// No description provided for @shopNameQuestion.
  ///
  /// In zh, this message translates to:
  /// **'你的店叫什么名字？'**
  String get shopNameQuestion;

  /// No description provided for @shopNameHint.
  ///
  /// In zh, this message translates to:
  /// **'例如：阿明茶餐室'**
  String get shopNameHint;

  /// No description provided for @shopTypeQuestion.
  ///
  /// In zh, this message translates to:
  /// **'你的店是做什么的？'**
  String get shopTypeQuestion;

  /// No description provided for @shopTypeRestaurant.
  ///
  /// In zh, this message translates to:
  /// **'餐馆'**
  String get shopTypeRestaurant;

  /// No description provided for @shopTypeDrinkStall.
  ///
  /// In zh, this message translates to:
  /// **'饮料店'**
  String get shopTypeDrinkStall;

  /// No description provided for @shopTypeGrocery.
  ///
  /// In zh, this message translates to:
  /// **'杂货店'**
  String get shopTypeGrocery;

  /// No description provided for @shopTypeOther.
  ///
  /// In zh, this message translates to:
  /// **'其他'**
  String get shopTypeOther;

  /// No description provided for @zoneQuestion.
  ///
  /// In zh, this message translates to:
  /// **'你的店在哪一区？'**
  String get zoneQuestion;

  /// No description provided for @addressQuestion.
  ///
  /// In zh, this message translates to:
  /// **'店的地址（送货用）'**
  String get addressQuestion;

  /// No description provided for @addressHint.
  ///
  /// In zh, this message translates to:
  /// **'例如：12, Jalan Molek 1/2, Taman Molek'**
  String get addressHint;

  /// No description provided for @registerFinish.
  ///
  /// In zh, this message translates to:
  /// **'开始用'**
  String get registerFinish;

  /// No description provided for @homeReorder.
  ///
  /// In zh, this message translates to:
  /// **'跟上次一样'**
  String get homeReorder;

  /// No description provided for @homeReorderLast.
  ///
  /// In zh, this message translates to:
  /// **'上次：{date}，{total}'**
  String homeReorderLast(String date, String total);

  /// No description provided for @homeShop.
  ///
  /// In zh, this message translates to:
  /// **'买东西'**
  String get homeShop;

  /// No description provided for @homeOrders.
  ///
  /// In zh, this message translates to:
  /// **'我的订单'**
  String get homeOrders;

  /// No description provided for @homeActiveOrders.
  ///
  /// In zh, this message translates to:
  /// **'{count} 张进行中'**
  String homeActiveOrders(int count);

  /// No description provided for @homeCart.
  ///
  /// In zh, this message translates to:
  /// **'购物车（{count} 样）'**
  String homeCart(int count);

  /// No description provided for @trialBanner.
  ///
  /// In zh, this message translates to:
  /// **'免费试用还有 {days} 天，全部价钱都看得到'**
  String trialBanner(int days);

  /// No description provided for @freeBanner.
  ///
  /// In zh, this message translates to:
  /// **'免费版：可以选 {count} 家批发商看价钱'**
  String freeBanner(int count);

  /// No description provided for @chooseWholesalers.
  ///
  /// In zh, this message translates to:
  /// **'选批发商'**
  String get chooseWholesalers;

  /// No description provided for @settings.
  ///
  /// In zh, this message translates to:
  /// **'设定'**
  String get settings;

  /// No description provided for @browseTitle.
  ///
  /// In zh, this message translates to:
  /// **'买东西'**
  String get browseTitle;

  /// No description provided for @browseByProduct.
  ///
  /// In zh, this message translates to:
  /// **'看商品'**
  String get browseByProduct;

  /// No description provided for @browseByWholesaler.
  ///
  /// In zh, this message translates to:
  /// **'看批发商'**
  String get browseByWholesaler;

  /// No description provided for @searchHint.
  ///
  /// In zh, this message translates to:
  /// **'找东西，例如：杯'**
  String get searchHint;

  /// No description provided for @noResults.
  ///
  /// In zh, this message translates to:
  /// **'找不到'**
  String get noResults;

  /// No description provided for @categoryItemCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 样'**
  String categoryItemCount(int count);

  /// No description provided for @sellerCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 家有卖'**
  String sellerCount(int count);

  /// No description provided for @cheapestPerUnit.
  ///
  /// In zh, this message translates to:
  /// **'最便宜每个 {sen} 仙'**
  String cheapestPerUnit(String sen);

  /// No description provided for @compareTitle.
  ///
  /// In zh, this message translates to:
  /// **'比价钱'**
  String get compareTitle;

  /// No description provided for @perUnit.
  ///
  /// In zh, this message translates to:
  /// **'每个 {sen} 仙'**
  String perUnit(String sen);

  /// No description provided for @pricePerSellUnit.
  ///
  /// In zh, this message translates to:
  /// **'{price} / {unit}'**
  String pricePerSellUnit(String price, String unit);

  /// No description provided for @packQty.
  ///
  /// In zh, this message translates to:
  /// **'一{unit} {qty} 个'**
  String packQty(String unit, int qty);

  /// No description provided for @priceLocked.
  ///
  /// In zh, this message translates to:
  /// **'价钱未开放'**
  String get priceLocked;

  /// No description provided for @rating.
  ///
  /// In zh, this message translates to:
  /// **'{avg}（{count} 个评价）'**
  String rating(String avg, int count);

  /// No description provided for @noRatings.
  ///
  /// In zh, this message translates to:
  /// **'还没有评价'**
  String get noRatings;

  /// No description provided for @leadTime.
  ///
  /// In zh, this message translates to:
  /// **'{days, plural, =0{今天送到} =1{明天送到} other{{days} 天送到}}'**
  String leadTime(int days);

  /// No description provided for @minOrderQty.
  ///
  /// In zh, this message translates to:
  /// **'最少买 {qty} {unit}'**
  String minOrderQty(int qty, String unit);

  /// No description provided for @shippingFee.
  ///
  /// In zh, this message translates to:
  /// **'运费 {fee}'**
  String shippingFee(String fee);

  /// No description provided for @freeShippingOver.
  ///
  /// In zh, this message translates to:
  /// **'满 {amount} 免运费'**
  String freeShippingOver(String amount);

  /// No description provided for @minOrderAmount.
  ///
  /// In zh, this message translates to:
  /// **'最低消费 {amount}'**
  String minOrderAmount(String amount);

  /// No description provided for @outOfStock.
  ///
  /// In zh, this message translates to:
  /// **'缺货'**
  String get outOfStock;

  /// No description provided for @lowStock.
  ///
  /// In zh, this message translates to:
  /// **'快卖完'**
  String get lowStock;

  /// No description provided for @founding.
  ///
  /// In zh, this message translates to:
  /// **'创始会员'**
  String get founding;

  /// No description provided for @addToCart.
  ///
  /// In zh, this message translates to:
  /// **'放进购物车'**
  String get addToCart;

  /// No description provided for @inCart.
  ///
  /// In zh, this message translates to:
  /// **'购物车里有 {qty}'**
  String inCart(int qty);

  /// No description provided for @updateCart.
  ///
  /// In zh, this message translates to:
  /// **'更新购物车'**
  String get updateCart;

  /// No description provided for @removeFromCart.
  ///
  /// In zh, this message translates to:
  /// **'拿掉'**
  String get removeFromCart;

  /// No description provided for @addedToCart.
  ///
  /// In zh, this message translates to:
  /// **'已经放进购物车'**
  String get addedToCart;

  /// No description provided for @lockedHint.
  ///
  /// In zh, this message translates to:
  /// **'免费版只看得到你选的批发商的价钱'**
  String get lockedHint;

  /// No description provided for @chooseThisWholesaler.
  ///
  /// In zh, this message translates to:
  /// **'把这家加进免费名单'**
  String get chooseThisWholesaler;

  /// No description provided for @freeSlotsFull.
  ///
  /// In zh, this message translates to:
  /// **'免费名单满了，去「选批发商」换一家'**
  String get freeSlotsFull;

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
  /// **'扎'**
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

  /// No description provided for @productCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 样货'**
  String productCount(int count);

  /// No description provided for @deliveryDays.
  ///
  /// In zh, this message translates to:
  /// **'送货日：{days}'**
  String deliveryDays(String days);

  /// No description provided for @weekdayShort1.
  ///
  /// In zh, this message translates to:
  /// **'一'**
  String get weekdayShort1;

  /// No description provided for @weekdayShort2.
  ///
  /// In zh, this message translates to:
  /// **'二'**
  String get weekdayShort2;

  /// No description provided for @weekdayShort3.
  ///
  /// In zh, this message translates to:
  /// **'三'**
  String get weekdayShort3;

  /// No description provided for @weekdayShort4.
  ///
  /// In zh, this message translates to:
  /// **'四'**
  String get weekdayShort4;

  /// No description provided for @weekdayShort5.
  ///
  /// In zh, this message translates to:
  /// **'五'**
  String get weekdayShort5;

  /// No description provided for @weekdayShort6.
  ///
  /// In zh, this message translates to:
  /// **'六'**
  String get weekdayShort6;

  /// No description provided for @weekdayShort7.
  ///
  /// In zh, this message translates to:
  /// **'日'**
  String get weekdayShort7;

  /// No description provided for @paymentCod.
  ///
  /// In zh, this message translates to:
  /// **'货到付款'**
  String get paymentCod;

  /// No description provided for @paymentTransfer.
  ///
  /// In zh, this message translates to:
  /// **'转账'**
  String get paymentTransfer;

  /// No description provided for @paymentCredit.
  ///
  /// In zh, this message translates to:
  /// **'月结'**
  String get paymentCredit;

  /// No description provided for @cartTitle.
  ///
  /// In zh, this message translates to:
  /// **'购物车'**
  String get cartTitle;

  /// No description provided for @cartEmpty.
  ///
  /// In zh, this message translates to:
  /// **'购物车是空的'**
  String get cartEmpty;

  /// No description provided for @goodsSubtotal.
  ///
  /// In zh, this message translates to:
  /// **'货价'**
  String get goodsSubtotal;

  /// No description provided for @shipping.
  ///
  /// In zh, this message translates to:
  /// **'运费'**
  String get shipping;

  /// No description provided for @freeShipping.
  ///
  /// In zh, this message translates to:
  /// **'免运费'**
  String get freeShipping;

  /// No description provided for @total.
  ///
  /// In zh, this message translates to:
  /// **'总额'**
  String get total;

  /// No description provided for @shortOfFreeShipping.
  ///
  /// In zh, this message translates to:
  /// **'再买 {amount} 就免运费'**
  String shortOfFreeShipping(String amount);

  /// No description provided for @shortOfMinOrder.
  ///
  /// In zh, this message translates to:
  /// **'还差 {amount} 才到最低消费'**
  String shortOfMinOrder(String amount);

  /// No description provided for @expectedDelivery.
  ///
  /// In zh, this message translates to:
  /// **'预计 {date} 送到'**
  String expectedDelivery(String date);

  /// No description provided for @problemProductUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'这样货下架了，请拿掉'**
  String get problemProductUnavailable;

  /// No description provided for @problemNotDelivering.
  ///
  /// In zh, this message translates to:
  /// **'这家现在不送你那区'**
  String get problemNotDelivering;

  /// No description provided for @problemWholesalerLocked.
  ///
  /// In zh, this message translates to:
  /// **'免费版看不到这家的价钱，不能下单'**
  String get problemWholesalerLocked;

  /// No description provided for @problemOutOfStock.
  ///
  /// In zh, this message translates to:
  /// **'缺货了，请拿掉'**
  String get problemOutOfStock;

  /// No description provided for @problemBelowMinQty.
  ///
  /// In zh, this message translates to:
  /// **'最少要买 {qty}'**
  String problemBelowMinQty(int qty);

  /// No description provided for @goToConfirm.
  ///
  /// In zh, this message translates to:
  /// **'下一步：确认订单'**
  String get goToConfirm;

  /// No description provided for @fixProblemsFirst.
  ///
  /// In zh, this message translates to:
  /// **'请先处理红色的问题'**
  String get fixProblemsFirst;

  /// No description provided for @confirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'确认订单'**
  String get confirmTitle;

  /// No description provided for @ordersWillSplit.
  ///
  /// In zh, this message translates to:
  /// **'会分成 {count} 张单，每家批发商自己送货'**
  String ordersWillSplit(int count);

  /// No description provided for @noteLabel.
  ///
  /// In zh, this message translates to:
  /// **'备注'**
  String get noteLabel;

  /// No description provided for @placeOrder.
  ///
  /// In zh, this message translates to:
  /// **'确认下单 {total}'**
  String placeOrder(String total);

  /// No description provided for @priceChangedTitle.
  ///
  /// In zh, this message translates to:
  /// **'价钱改了'**
  String get priceChangedTitle;

  /// No description provided for @reorderPriceChanges.
  ///
  /// In zh, this message translates to:
  /// **'这几样改了价：'**
  String get reorderPriceChanges;

  /// No description provided for @reorderSkipped.
  ///
  /// In zh, this message translates to:
  /// **'这几样买不到了，已经拿掉：'**
  String get reorderSkipped;

  /// No description provided for @priceChangeLine.
  ///
  /// In zh, this message translates to:
  /// **'{name}：{oldPrice} → {newPrice}'**
  String priceChangeLine(String name, String oldPrice, String newPrice);

  /// No description provided for @orderPlacedTitle.
  ///
  /// In zh, this message translates to:
  /// **'下单成功！'**
  String get orderPlacedTitle;

  /// No description provided for @orderPlacedBody.
  ///
  /// In zh, this message translates to:
  /// **'批发商确认后会通知你'**
  String get orderPlacedBody;

  /// No description provided for @viewOrders.
  ///
  /// In zh, this message translates to:
  /// **'看我的订单'**
  String get viewOrders;

  /// No description provided for @backHome.
  ///
  /// In zh, this message translates to:
  /// **'回首页'**
  String get backHome;

  /// No description provided for @ordersTitle.
  ///
  /// In zh, this message translates to:
  /// **'我的订单'**
  String get ordersTitle;

  /// No description provided for @noOrders.
  ///
  /// In zh, this message translates to:
  /// **'还没有订单'**
  String get noOrders;

  /// No description provided for @statusPending.
  ///
  /// In zh, this message translates to:
  /// **'待确认'**
  String get statusPending;

  /// No description provided for @statusConfirmed.
  ///
  /// In zh, this message translates to:
  /// **'已确认'**
  String get statusConfirmed;

  /// No description provided for @statusOutOfStock.
  ///
  /// In zh, this message translates to:
  /// **'缺货'**
  String get statusOutOfStock;

  /// No description provided for @statusDelivering.
  ///
  /// In zh, this message translates to:
  /// **'送货中'**
  String get statusDelivering;

  /// No description provided for @statusDelivered.
  ///
  /// In zh, this message translates to:
  /// **'已送达'**
  String get statusDelivered;

  /// No description provided for @statusCancelled.
  ///
  /// In zh, this message translates to:
  /// **'已取消'**
  String get statusCancelled;

  /// No description provided for @itemCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 样货'**
  String itemCount(int count);

  /// No description provided for @outOfStockCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 样缺货'**
  String outOfStockCount(int count);

  /// No description provided for @orderTitle.
  ///
  /// In zh, this message translates to:
  /// **'订单 {orderNo}'**
  String orderTitle(String orderNo);

  /// No description provided for @orderedAt.
  ///
  /// In zh, this message translates to:
  /// **'下单：{date}'**
  String orderedAt(String date);

  /// No description provided for @callWholesaler.
  ///
  /// In zh, this message translates to:
  /// **'打电话给批发商'**
  String get callWholesaler;

  /// No description provided for @markReceived.
  ///
  /// In zh, this message translates to:
  /// **'收到了'**
  String get markReceived;

  /// No description provided for @markReceivedConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确定货已经收到了？'**
  String get markReceivedConfirm;

  /// No description provided for @cancelOrder.
  ///
  /// In zh, this message translates to:
  /// **'取消订单'**
  String get cancelOrder;

  /// No description provided for @cancelOrderConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确定要取消这张单？'**
  String get cancelOrderConfirm;

  /// No description provided for @cancelReasonHint.
  ///
  /// In zh, this message translates to:
  /// **'原因（可以不填）'**
  String get cancelReasonHint;

  /// No description provided for @cancelledReason.
  ///
  /// In zh, this message translates to:
  /// **'取消原因：{reason}'**
  String cancelledReason(String reason);

  /// No description provided for @writeReview.
  ///
  /// In zh, this message translates to:
  /// **'给批发商评分'**
  String get writeReview;

  /// No description provided for @editReview.
  ///
  /// In zh, this message translates to:
  /// **'改评价'**
  String get editReview;

  /// No description provided for @yourReview.
  ///
  /// In zh, this message translates to:
  /// **'你的评价'**
  String get yourReview;

  /// No description provided for @itemOutOfStockLabel.
  ///
  /// In zh, this message translates to:
  /// **'缺货（不算钱）'**
  String get itemOutOfStockLabel;

  /// No description provided for @paymentTerms.
  ///
  /// In zh, this message translates to:
  /// **'付款方式：{terms}'**
  String paymentTerms(String terms);

  /// No description provided for @reviewTitle.
  ///
  /// In zh, this message translates to:
  /// **'评分'**
  String get reviewTitle;

  /// No description provided for @reviewQuestion.
  ///
  /// In zh, this message translates to:
  /// **'这家批发商怎么样？'**
  String get reviewQuestion;

  /// No description provided for @tagOnTime.
  ///
  /// In zh, this message translates to:
  /// **'准时'**
  String get tagOnTime;

  /// No description provided for @tagGoodQuality.
  ///
  /// In zh, this message translates to:
  /// **'货好'**
  String get tagGoodQuality;

  /// No description provided for @tagWellPacked.
  ///
  /// In zh, this message translates to:
  /// **'包装好'**
  String get tagWellPacked;

  /// No description provided for @tagGoodPrice.
  ///
  /// In zh, this message translates to:
  /// **'价钱好'**
  String get tagGoodPrice;

  /// No description provided for @tagFriendly.
  ///
  /// In zh, this message translates to:
  /// **'态度好'**
  String get tagFriendly;

  /// No description provided for @tagLate.
  ///
  /// In zh, this message translates to:
  /// **'迟到'**
  String get tagLate;

  /// No description provided for @tagWrongItems.
  ///
  /// In zh, this message translates to:
  /// **'送错货'**
  String get tagWrongItems;

  /// No description provided for @tagDamaged.
  ///
  /// In zh, this message translates to:
  /// **'有破损'**
  String get tagDamaged;

  /// No description provided for @tagMissingItems.
  ///
  /// In zh, this message translates to:
  /// **'少了货'**
  String get tagMissingItems;

  /// No description provided for @reviewCommentHint.
  ///
  /// In zh, this message translates to:
  /// **'想说的话（可以不填）'**
  String get reviewCommentHint;

  /// No description provided for @submitReview.
  ///
  /// In zh, this message translates to:
  /// **'送出'**
  String get submitReview;

  /// No description provided for @reviewThanks.
  ///
  /// In zh, this message translates to:
  /// **'谢谢你的评价！'**
  String get reviewThanks;

  /// No description provided for @freeWholesalersTitle.
  ///
  /// In zh, this message translates to:
  /// **'免费看价钱的批发商'**
  String get freeWholesalersTitle;

  /// No description provided for @freeWholesalersBody.
  ///
  /// In zh, this message translates to:
  /// **'免费版可以选 {count} 家批发商，完整看到他们的价钱，也可以向他们下单'**
  String freeWholesalersBody(int count);

  /// No description provided for @freeWholesalersCooldown.
  ///
  /// In zh, this message translates to:
  /// **'要换掉已选的批发商，要等到 {date}'**
  String freeWholesalersCooldown(String date);

  /// No description provided for @selectedCount.
  ///
  /// In zh, this message translates to:
  /// **'已选 {selected}/{max}'**
  String selectedCount(int selected, int max);

  /// No description provided for @fullAccessNoNeed.
  ///
  /// In zh, this message translates to:
  /// **'你现在全部价钱都看得到，不用选'**
  String get fullAccessNoNeed;

  /// No description provided for @saved.
  ///
  /// In zh, this message translates to:
  /// **'保存好了'**
  String get saved;

  /// No description provided for @settingsTitle.
  ///
  /// In zh, this message translates to:
  /// **'设定'**
  String get settingsTitle;

  /// No description provided for @language.
  ///
  /// In zh, this message translates to:
  /// **'语言'**
  String get language;

  /// No description provided for @myShop.
  ///
  /// In zh, this message translates to:
  /// **'我的店'**
  String get myShop;

  /// No description provided for @subscription.
  ///
  /// In zh, this message translates to:
  /// **'订阅'**
  String get subscription;

  /// No description provided for @subTrial.
  ///
  /// In zh, this message translates to:
  /// **'免费试用到 {date}'**
  String subTrial(String date);

  /// No description provided for @subActive.
  ///
  /// In zh, this message translates to:
  /// **'已订阅，下次续费 {date}'**
  String subActive(String date);

  /// No description provided for @subPastDue.
  ///
  /// In zh, this message translates to:
  /// **'订阅到期了，{date} 前续费可以保留原价'**
  String subPastDue(String date);

  /// No description provided for @subFree.
  ///
  /// In zh, this message translates to:
  /// **'免费版'**
  String get subFree;

  /// No description provided for @lockedPrice.
  ///
  /// In zh, this message translates to:
  /// **'你的月费锁定 {price}，一直续费就不会涨'**
  String lockedPrice(String price);

  /// No description provided for @subscribeComingSoon.
  ///
  /// In zh, this message translates to:
  /// **'付费订阅很快推出'**
  String get subscribeComingSoon;

  /// No description provided for @logout.
  ///
  /// In zh, this message translates to:
  /// **'登出'**
  String get logout;

  /// No description provided for @logoutConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确定要登出？'**
  String get logoutConfirm;

  /// No description provided for @sellerComingSoon.
  ///
  /// In zh, this message translates to:
  /// **'批发商的功能正在做，很快就可以用'**
  String get sellerComingSoon;

  /// No description provided for @sellerPending.
  ///
  /// In zh, this message translates to:
  /// **'你的批发商资料正在等客服审核'**
  String get sellerPending;

  /// No description provided for @adminUseWeb.
  ///
  /// In zh, this message translates to:
  /// **'客服请用网页后台'**
  String get adminUseWeb;

  /// No description provided for @pushChannelName.
  ///
  /// In zh, this message translates to:
  /// **'订单通知'**
  String get pushChannelName;

  /// No description provided for @pushChannelDescription.
  ///
  /// In zh, this message translates to:
  /// **'新订单、订单状态和每天的送货总结'**
  String get pushChannelDescription;

  /// No description provided for @pushAskTitle.
  ///
  /// In zh, this message translates to:
  /// **'打开通知？'**
  String get pushAskTitle;

  /// No description provided for @pushAskSellerBody.
  ///
  /// In zh, this message translates to:
  /// **'有新订单时手机会响，不会漏单。'**
  String get pushAskSellerBody;

  /// No description provided for @pushAskBuyerBody.
  ///
  /// In zh, this message translates to:
  /// **'批发商确认、缺货或出发送货时，马上通知你。'**
  String get pushAskBuyerBody;

  /// No description provided for @pushAskAllow.
  ///
  /// In zh, this message translates to:
  /// **'打开通知'**
  String get pushAskAllow;

  /// No description provided for @pushAskLater.
  ///
  /// In zh, this message translates to:
  /// **'以后再说'**
  String get pushAskLater;

  /// No description provided for @pushDenied.
  ///
  /// In zh, this message translates to:
  /// **'通知没有打开。想打开的话，到手机的「设定」→「通知」。'**
  String get pushDenied;

  /// No description provided for @sellerErrUnsupportedFile.
  ///
  /// In zh, this message translates to:
  /// **'这种文件看不懂。请拍照，或选 Excel、PDF、CSV 文件。'**
  String get sellerErrUnsupportedFile;

  /// No description provided for @sellerErrFileTooLarge.
  ///
  /// In zh, this message translates to:
  /// **'文件太大了（最多 10 MB）'**
  String get sellerErrFileTooLarge;

  /// No description provided for @sellerErrAiFailed.
  ///
  /// In zh, this message translates to:
  /// **'AI 读不懂这份价目表。请拍清楚一点再试一次。'**
  String get sellerErrAiFailed;

  /// No description provided for @sellerErrImportTimeout.
  ///
  /// In zh, this message translates to:
  /// **'AI 还没读完。请过几分钟再回来看。'**
  String get sellerErrImportTimeout;

  /// No description provided for @sellerErrImportDone.
  ///
  /// In zh, this message translates to:
  /// **'这份价目表已经处理过了'**
  String get sellerErrImportDone;

  /// No description provided for @sellerErrRowIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'第 {row} 行还缺名字、单位、包装数量或价钱'**
  String sellerErrRowIncomplete(int row);

  /// No description provided for @sellerErrRowInvalidProduct.
  ///
  /// In zh, this message translates to:
  /// **'第 {row} 行对到的商品不对，请重新选'**
  String sellerErrRowInvalidProduct(int row);

  /// No description provided for @sellerErrDuplicateProduct.
  ///
  /// In zh, this message translates to:
  /// **'第 {row} 行跟另一行改同一样商品，请改掉其中一行'**
  String sellerErrDuplicateProduct(int row);

  /// No description provided for @sellerErrItemNotInOrder.
  ///
  /// In zh, this message translates to:
  /// **'这样东西不在这张订单里，请重新打开订单'**
  String get sellerErrItemNotInOrder;

  /// No description provided for @sellerErrNotFound.
  ///
  /// In zh, this message translates to:
  /// **'找不到，可能已经被删掉了'**
  String get sellerErrNotFound;

  /// No description provided for @sellerHomeNewOrders.
  ///
  /// In zh, this message translates to:
  /// **'新订单（{count}）'**
  String sellerHomeNewOrders(int count);

  /// No description provided for @sellerNoNewOrders.
  ///
  /// In zh, this message translates to:
  /// **'没有新订单'**
  String get sellerNoNewOrders;

  /// No description provided for @sellerOldestWaiting.
  ///
  /// In zh, this message translates to:
  /// **'最久的一张等了 {duration}'**
  String sellerOldestWaiting(String duration);

  /// No description provided for @sellerWaiting.
  ///
  /// In zh, this message translates to:
  /// **'等了 {duration}'**
  String sellerWaiting(String duration);

  /// No description provided for @sellerMinutes.
  ///
  /// In zh, this message translates to:
  /// **'{count} 分钟'**
  String sellerMinutes(int count);

  /// No description provided for @sellerHours.
  ///
  /// In zh, this message translates to:
  /// **'{count} 小时'**
  String sellerHours(int count);

  /// No description provided for @sellerDays.
  ///
  /// In zh, this message translates to:
  /// **'{count} 天'**
  String sellerDays(int count);

  /// No description provided for @sellerHomeToday.
  ///
  /// In zh, this message translates to:
  /// **'今天要送（{count}）'**
  String sellerHomeToday(int count);

  /// No description provided for @sellerTodayTotal.
  ///
  /// In zh, this message translates to:
  /// **'总额 {total}'**
  String sellerTodayTotal(String total);

  /// No description provided for @sellerNothingToday.
  ///
  /// In zh, this message translates to:
  /// **'今天没有要送的单'**
  String get sellerNothingToday;

  /// No description provided for @sellerHomeProducts.
  ///
  /// In zh, this message translates to:
  /// **'商品和价钱'**
  String get sellerHomeProducts;

  /// No description provided for @sellerProductsActive.
  ///
  /// In zh, this message translates to:
  /// **'上架 {count} 样'**
  String sellerProductsActive(int count);

  /// No description provided for @sellerProductsOutOfStock.
  ///
  /// In zh, this message translates to:
  /// **'{count} 样缺货'**
  String sellerProductsOutOfStock(int count);

  /// No description provided for @sellerProductsLowStock.
  ///
  /// In zh, this message translates to:
  /// **'{count} 样快卖完'**
  String sellerProductsLowStock(int count);

  /// No description provided for @sellerProductsDraft.
  ///
  /// In zh, this message translates to:
  /// **'{count} 样草稿'**
  String sellerProductsDraft(int count);

  /// No description provided for @sellerHomeImport.
  ///
  /// In zh, this message translates to:
  /// **'上传价目表'**
  String get sellerHomeImport;

  /// No description provided for @sellerImportNone.
  ///
  /// In zh, this message translates to:
  /// **'拍照或选 Excel，AI 帮你建商品'**
  String get sellerImportNone;

  /// No description provided for @sellerImportProcessing.
  ///
  /// In zh, this message translates to:
  /// **'AI 正在读你的价目表…'**
  String get sellerImportProcessing;

  /// No description provided for @sellerImportReview.
  ///
  /// In zh, this message translates to:
  /// **'AI 读好了，去确认上架'**
  String get sellerImportReview;

  /// No description provided for @sellerImportFailed.
  ///
  /// In zh, this message translates to:
  /// **'上次的读不到，请再上传一次'**
  String get sellerImportFailed;

  /// No description provided for @sellerImportApplied.
  ///
  /// In zh, this message translates to:
  /// **'{date} 上架了'**
  String sellerImportApplied(String date);

  /// No description provided for @sellerPendingBanner.
  ///
  /// In zh, this message translates to:
  /// **'客服正在审核你的资料。审核好之前买家还看不到你，你可以先放商品和价钱。'**
  String get sellerPendingBanner;

  /// No description provided for @sellerSuspendedBanner.
  ///
  /// In zh, this message translates to:
  /// **'你的账号暂停了，买家现在看不到你。请联系客服。'**
  String get sellerSuspendedBanner;

  /// No description provided for @sellerOrdersTitle.
  ///
  /// In zh, this message translates to:
  /// **'订单'**
  String get sellerOrdersTitle;

  /// No description provided for @sellerTabPending.
  ///
  /// In zh, this message translates to:
  /// **'新订单'**
  String get sellerTabPending;

  /// No description provided for @sellerTabToday.
  ///
  /// In zh, this message translates to:
  /// **'今天要送'**
  String get sellerTabToday;

  /// No description provided for @sellerTabAll.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get sellerTabAll;

  /// No description provided for @sellerTabWithCount.
  ///
  /// In zh, this message translates to:
  /// **'{label}（{count}）'**
  String sellerTabWithCount(String label, int count);

  /// No description provided for @sellerTodayCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 张单，总额 {total}'**
  String sellerTodayCount(int count, String total);

  /// No description provided for @sellerOpenSummary.
  ///
  /// In zh, this message translates to:
  /// **'送货单（拣货、打印）'**
  String get sellerOpenSummary;

  /// No description provided for @sellerDeliverOn.
  ///
  /// In zh, this message translates to:
  /// **'送货：{date}'**
  String sellerDeliverOn(String date);

  /// No description provided for @sellerBuyerNote.
  ///
  /// In zh, this message translates to:
  /// **'买家备注：{note}'**
  String sellerBuyerNote(String note);

  /// No description provided for @sellerCall.
  ///
  /// In zh, this message translates to:
  /// **'打电话'**
  String get sellerCall;

  /// No description provided for @sellerWhatsapp.
  ///
  /// In zh, this message translates to:
  /// **'WhatsApp'**
  String get sellerWhatsapp;

  /// No description provided for @sellerWhatsappHello.
  ///
  /// In zh, this message translates to:
  /// **'你好，关于你的订单 {orderNo}：'**
  String sellerWhatsappHello(String orderNo);

  /// No description provided for @sellerCannotOpen.
  ///
  /// In zh, this message translates to:
  /// **'打不开，请检查手机有没有装这个 App'**
  String get sellerCannotOpen;

  /// No description provided for @sellerContact.
  ///
  /// In zh, this message translates to:
  /// **'联络人：{name}'**
  String sellerContact(String name);

  /// No description provided for @sellerConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确认'**
  String get sellerConfirm;

  /// No description provided for @sellerOutOfStock.
  ///
  /// In zh, this message translates to:
  /// **'缺货'**
  String get sellerOutOfStock;

  /// No description provided for @sellerChecklistTitle.
  ///
  /// In zh, this message translates to:
  /// **'哪几样缺货？'**
  String get sellerChecklistTitle;

  /// No description provided for @sellerChecklistHint.
  ///
  /// In zh, this message translates to:
  /// **'缺货的勾起来，那几样不算钱。全部都有货就直接按确认。'**
  String get sellerChecklistHint;

  /// No description provided for @sellerConfirmAllInStock.
  ///
  /// In zh, this message translates to:
  /// **'全部有货，确认'**
  String get sellerConfirmAllInStock;

  /// No description provided for @sellerConfirmWithOos.
  ///
  /// In zh, this message translates to:
  /// **'确认（{count} 样缺货）'**
  String sellerConfirmWithOos(int count);

  /// No description provided for @sellerConfirmAllOos.
  ///
  /// In zh, this message translates to:
  /// **'全部都缺货'**
  String get sellerConfirmAllOos;

  /// No description provided for @sellerOosConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'整张单都缺货？'**
  String get sellerOosConfirmTitle;

  /// No description provided for @sellerOosConfirmBody.
  ///
  /// In zh, this message translates to:
  /// **'买家会收到通知，这张单不会送。'**
  String get sellerOosConfirmBody;

  /// No description provided for @sellerOosConfirmButton.
  ///
  /// In zh, this message translates to:
  /// **'整张单缺货'**
  String get sellerOosConfirmButton;

  /// No description provided for @sellerConfirmedMsg.
  ///
  /// In zh, this message translates to:
  /// **'已确认，买家会收到通知'**
  String get sellerConfirmedMsg;

  /// No description provided for @sellerOosMsg.
  ///
  /// In zh, this message translates to:
  /// **'已标缺货，买家会收到通知'**
  String get sellerOosMsg;

  /// No description provided for @sellerStartDelivery.
  ///
  /// In zh, this message translates to:
  /// **'出发送货'**
  String get sellerStartDelivery;

  /// No description provided for @sellerMarkDelivered.
  ///
  /// In zh, this message translates to:
  /// **'已送达'**
  String get sellerMarkDelivered;

  /// No description provided for @sellerDeliveredConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确定货已经送到了？'**
  String get sellerDeliveredConfirm;

  /// No description provided for @sellerDeliveringMsg.
  ///
  /// In zh, this message translates to:
  /// **'已出发，买家会收到通知'**
  String get sellerDeliveringMsg;

  /// No description provided for @sellerDeliveredMsg.
  ///
  /// In zh, this message translates to:
  /// **'送到了，谢谢！'**
  String get sellerDeliveredMsg;

  /// No description provided for @sellerMyBusiness.
  ///
  /// In zh, this message translates to:
  /// **'我的公司'**
  String get sellerMyBusiness;

  /// No description provided for @sellerNotifyTitle.
  ///
  /// In zh, this message translates to:
  /// **'新订单怎么通知你？'**
  String get sellerNotifyTitle;

  /// No description provided for @sellerNotifyAuto.
  ///
  /// In zh, this message translates to:
  /// **'自动（建议）'**
  String get sellerNotifyAuto;

  /// No description provided for @sellerNotifyAutoHint.
  ///
  /// In zh, this message translates to:
  /// **'手机有装 App 就用推送，没有就用 WhatsApp'**
  String get sellerNotifyAutoHint;

  /// No description provided for @sellerNotifyPush.
  ///
  /// In zh, this message translates to:
  /// **'App 推送'**
  String get sellerNotifyPush;

  /// No description provided for @sellerNotifyWhatsapp.
  ///
  /// In zh, this message translates to:
  /// **'WhatsApp'**
  String get sellerNotifyWhatsapp;

  /// No description provided for @sellerNotifyWhatsappTo.
  ///
  /// In zh, this message translates to:
  /// **'发到 {phone}'**
  String sellerNotifyWhatsappTo(String phone);

  /// No description provided for @sellerNotifyNoWhatsapp.
  ///
  /// In zh, this message translates to:
  /// **'还没有 WhatsApp 号码，客服可以帮你加'**
  String get sellerNotifyNoWhatsapp;

  /// No description provided for @sellerWhatsappOptIn.
  ///
  /// In zh, this message translates to:
  /// **'同意用 WhatsApp 收订单'**
  String get sellerWhatsappOptIn;

  /// No description provided for @sellerWhatsappOptInHint.
  ///
  /// In zh, this message translates to:
  /// **'关掉的话，我们不会发 WhatsApp 给你'**
  String get sellerWhatsappOptInHint;

  /// No description provided for @sellerNotifyOwnerOnly.
  ///
  /// In zh, this message translates to:
  /// **'只有老板可以改。客服也可以帮你改。'**
  String get sellerNotifyOwnerOnly;

  /// No description provided for @pushSettingsTitle.
  ///
  /// In zh, this message translates to:
  /// **'这部手机的通知'**
  String get pushSettingsTitle;

  /// No description provided for @pushStatusOn.
  ///
  /// In zh, this message translates to:
  /// **'已经打开，有新订单手机会响'**
  String get pushStatusOn;

  /// No description provided for @pushStatusOff.
  ///
  /// In zh, this message translates to:
  /// **'通知还没打开'**
  String get pushStatusOff;

  /// No description provided for @pushNotSupported.
  ///
  /// In zh, this message translates to:
  /// **'这部手机收不到 App 推送，可以改用 WhatsApp 收订单'**
  String get pushNotSupported;

  /// No description provided for @sellerSummaryTitle.
  ///
  /// In zh, this message translates to:
  /// **'送货单'**
  String get sellerSummaryTitle;

  /// No description provided for @sellerSummaryHeading.
  ///
  /// In zh, this message translates to:
  /// **'送货单 {date}'**
  String sellerSummaryHeading(String date);

  /// No description provided for @sellerSummaryPrevDay.
  ///
  /// In zh, this message translates to:
  /// **'前一天'**
  String get sellerSummaryPrevDay;

  /// No description provided for @sellerSummaryNextDay.
  ///
  /// In zh, this message translates to:
  /// **'后一天'**
  String get sellerSummaryNextDay;

  /// No description provided for @sellerSummaryPending.
  ///
  /// In zh, this message translates to:
  /// **'还有 {count} 张没确认'**
  String sellerSummaryPending(int count);

  /// No description provided for @sellerSummaryGoConfirm.
  ///
  /// In zh, this message translates to:
  /// **'去确认'**
  String get sellerSummaryGoConfirm;

  /// No description provided for @sellerSummaryPicking.
  ///
  /// In zh, this message translates to:
  /// **'拣货单'**
  String get sellerSummaryPicking;

  /// No description provided for @sellerSummaryPickingHint.
  ///
  /// In zh, this message translates to:
  /// **'全部单加起来，缺货的不算'**
  String get sellerSummaryPickingHint;

  /// No description provided for @sellerSummaryQty.
  ///
  /// In zh, this message translates to:
  /// **'{qty} {unit}'**
  String sellerSummaryQty(int qty, String unit);

  /// No description provided for @sellerSummaryEmpty.
  ///
  /// In zh, this message translates to:
  /// **'这天没有要送的单'**
  String get sellerSummaryEmpty;

  /// No description provided for @sellerSummaryOrders.
  ///
  /// In zh, this message translates to:
  /// **'每张单（按区、再按店）'**
  String get sellerSummaryOrders;

  /// No description provided for @sellerSummaryOtherArea.
  ///
  /// In zh, this message translates to:
  /// **'其他地区'**
  String get sellerSummaryOtherArea;

  /// No description provided for @sellerSummaryPrint.
  ///
  /// In zh, this message translates to:
  /// **'打印'**
  String get sellerSummaryPrint;

  /// No description provided for @sellerSummaryShare.
  ///
  /// In zh, this message translates to:
  /// **'分享给送货员'**
  String get sellerSummaryShare;

  /// No description provided for @sellerSummaryPhone.
  ///
  /// In zh, this message translates to:
  /// **'电话：{phone}'**
  String sellerSummaryPhone(String phone);

  /// No description provided for @sellerSummaryAddress.
  ///
  /// In zh, this message translates to:
  /// **'地址：{address}'**
  String sellerSummaryAddress(String address);

  /// No description provided for @sellerSummaryOosMark.
  ///
  /// In zh, this message translates to:
  /// **'（缺货）'**
  String get sellerSummaryOosMark;

  /// No description provided for @sellerSummarySignature.
  ///
  /// In zh, this message translates to:
  /// **'收货人签名：'**
  String get sellerSummarySignature;

  /// No description provided for @sellerSummaryPage.
  ///
  /// In zh, this message translates to:
  /// **'第 {page} / {total} 页'**
  String sellerSummaryPage(int page, int total);

  /// No description provided for @sellerSummaryColItem.
  ///
  /// In zh, this message translates to:
  /// **'商品'**
  String get sellerSummaryColItem;

  /// No description provided for @sellerSummaryColQty.
  ///
  /// In zh, this message translates to:
  /// **'数量'**
  String get sellerSummaryColQty;

  /// No description provided for @sellerSummaryColPack.
  ///
  /// In zh, this message translates to:
  /// **'包装'**
  String get sellerSummaryColPack;

  /// No description provided for @sellerSummaryPrintFailed.
  ///
  /// In zh, this message translates to:
  /// **'打印不了，请再试一次'**
  String get sellerSummaryPrintFailed;

  /// No description provided for @sellerSummaryShareFailed.
  ///
  /// In zh, this message translates to:
  /// **'分享不了，请再试一次'**
  String get sellerSummaryShareFailed;

  /// No description provided for @sellerProductsSearch.
  ///
  /// In zh, this message translates to:
  /// **'找商品'**
  String get sellerProductsSearch;

  /// No description provided for @sellerFilterAll.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get sellerFilterAll;

  /// No description provided for @sellerFilterOutOfStock.
  ///
  /// In zh, this message translates to:
  /// **'缺货'**
  String get sellerFilterOutOfStock;

  /// No description provided for @sellerFilterDraft.
  ///
  /// In zh, this message translates to:
  /// **'草稿'**
  String get sellerFilterDraft;

  /// No description provided for @sellerStockIn.
  ///
  /// In zh, this message translates to:
  /// **'有货'**
  String get sellerStockIn;

  /// No description provided for @sellerStockLow.
  ///
  /// In zh, this message translates to:
  /// **'快卖完'**
  String get sellerStockLow;

  /// No description provided for @sellerStockOut.
  ///
  /// In zh, this message translates to:
  /// **'缺货'**
  String get sellerStockOut;

  /// No description provided for @sellerStatusDraft.
  ///
  /// In zh, this message translates to:
  /// **'草稿'**
  String get sellerStatusDraft;

  /// No description provided for @sellerStatusArchived.
  ///
  /// In zh, this message translates to:
  /// **'已下架'**
  String get sellerStatusArchived;

  /// No description provided for @sellerProductsEmpty.
  ///
  /// In zh, this message translates to:
  /// **'还没有商品。按「新增商品」一样一样加，或者上传价目表让 AI 帮你建。'**
  String get sellerProductsEmpty;

  /// No description provided for @sellerProductsNoMatch.
  ///
  /// In zh, this message translates to:
  /// **'找不到符合的商品'**
  String get sellerProductsNoMatch;

  /// No description provided for @sellerAddProduct.
  ///
  /// In zh, this message translates to:
  /// **'新增商品'**
  String get sellerAddProduct;

  /// No description provided for @sellerEditProduct.
  ///
  /// In zh, this message translates to:
  /// **'改商品'**
  String get sellerEditProduct;

  /// No description provided for @sellerFieldName.
  ///
  /// In zh, this message translates to:
  /// **'商品名字'**
  String get sellerFieldName;

  /// No description provided for @sellerFieldNameHint.
  ///
  /// In zh, this message translates to:
  /// **'例如：16安士 PP杯 95口径'**
  String get sellerFieldNameHint;

  /// No description provided for @sellerFieldUnit.
  ///
  /// In zh, this message translates to:
  /// **'用什么单位卖？'**
  String get sellerFieldUnit;

  /// No description provided for @sellerFieldPackQty.
  ///
  /// In zh, this message translates to:
  /// **'一{unit}有几个？'**
  String sellerFieldPackQty(String unit);

  /// No description provided for @sellerFieldPrice.
  ///
  /// In zh, this message translates to:
  /// **'一{unit}多少钱？'**
  String sellerFieldPrice(String unit);

  /// No description provided for @sellerFieldPriceHint.
  ///
  /// In zh, this message translates to:
  /// **'例如 12.50'**
  String get sellerFieldPriceHint;

  /// No description provided for @sellerFieldMinQty.
  ///
  /// In zh, this message translates to:
  /// **'最少要买几{unit}？'**
  String sellerFieldMinQty(String unit);

  /// No description provided for @sellerFieldStock.
  ///
  /// In zh, this message translates to:
  /// **'还有货吗？'**
  String get sellerFieldStock;

  /// No description provided for @sellerFieldStatus.
  ///
  /// In zh, this message translates to:
  /// **'买家看得到吗？'**
  String get sellerFieldStatus;

  /// No description provided for @sellerOnSale.
  ///
  /// In zh, this message translates to:
  /// **'上架'**
  String get sellerOnSale;

  /// No description provided for @sellerOffSale.
  ///
  /// In zh, this message translates to:
  /// **'下架'**
  String get sellerOffSale;

  /// No description provided for @sellerDraftHint.
  ///
  /// In zh, this message translates to:
  /// **'这是草稿，买家还看不到。选「上架」再保存。'**
  String get sellerDraftHint;

  /// No description provided for @sellerOffSaleHint.
  ///
  /// In zh, this message translates to:
  /// **'下架了买家就看不到，以后可以再上架'**
  String get sellerOffSaleHint;

  /// No description provided for @sellerErrName.
  ///
  /// In zh, this message translates to:
  /// **'请写商品名字'**
  String get sellerErrName;

  /// No description provided for @sellerErrPrice.
  ///
  /// In zh, this message translates to:
  /// **'请写价钱，例如 12.50'**
  String get sellerErrPrice;

  /// No description provided for @sellerErrPackQty.
  ///
  /// In zh, this message translates to:
  /// **'最少 1 个'**
  String get sellerErrPackQty;

  /// No description provided for @sellerErrForm.
  ///
  /// In zh, this message translates to:
  /// **'还有资料没填好，请看红色的地方'**
  String get sellerErrForm;

  /// No description provided for @sellerPhoto.
  ///
  /// In zh, this message translates to:
  /// **'照片（可以不放）'**
  String get sellerPhoto;

  /// No description provided for @sellerPhotoTake.
  ///
  /// In zh, this message translates to:
  /// **'拍照'**
  String get sellerPhotoTake;

  /// No description provided for @sellerPhotoPick.
  ///
  /// In zh, this message translates to:
  /// **'选照片'**
  String get sellerPhotoPick;

  /// No description provided for @sellerPhotoRemove.
  ///
  /// In zh, this message translates to:
  /// **'拿掉照片'**
  String get sellerPhotoRemove;

  /// No description provided for @sellerErrPhotoFile.
  ///
  /// In zh, this message translates to:
  /// **'照片只收 JPG、PNG、WebP，最多 5 MB'**
  String get sellerErrPhotoFile;

  /// No description provided for @sellerErrNoPermission.
  ///
  /// In zh, this message translates to:
  /// **'请到手机的「设定」，允许这个 App 用相机和照片'**
  String get sellerErrNoPermission;

  /// No description provided for @sellerImportIntro.
  ///
  /// In zh, this message translates to:
  /// **'拍价目表的照片，或选 Excel、PDF 文件。AI 会读成商品，你检查好了才上架。'**
  String get sellerImportIntro;

  /// No description provided for @sellerImportCamera.
  ///
  /// In zh, this message translates to:
  /// **'拍照'**
  String get sellerImportCamera;

  /// No description provided for @sellerImportCameraHint.
  ///
  /// In zh, this message translates to:
  /// **'对着纸本价目表拍，拍清楚一点'**
  String get sellerImportCameraHint;

  /// No description provided for @sellerImportGallery.
  ///
  /// In zh, this message translates to:
  /// **'选照片'**
  String get sellerImportGallery;

  /// No description provided for @sellerImportGalleryHint.
  ///
  /// In zh, this message translates to:
  /// **'手机里的照片或截图'**
  String get sellerImportGalleryHint;

  /// No description provided for @sellerImportFile.
  ///
  /// In zh, this message translates to:
  /// **'选文件（Excel、PDF）'**
  String get sellerImportFile;

  /// No description provided for @sellerImportFileHint.
  ///
  /// In zh, this message translates to:
  /// **'Excel、PDF 或 CSV，最多 10 MB'**
  String get sellerImportFileHint;

  /// No description provided for @sellerImportUploading.
  ///
  /// In zh, this message translates to:
  /// **'正在上传…'**
  String get sellerImportUploading;

  /// No description provided for @sellerImportUploaded.
  ///
  /// In zh, this message translates to:
  /// **'已经上传'**
  String get sellerImportUploaded;

  /// No description provided for @sellerImportWaitHint.
  ///
  /// In zh, this message translates to:
  /// **'通常要 1 到 3 分钟。你可以先离开这一页，读好了首页会告诉你。'**
  String get sellerImportWaitHint;

  /// No description provided for @sellerImportStillReading.
  ///
  /// In zh, this message translates to:
  /// **'还在读，价目表长的话要久一点…'**
  String get sellerImportStillReading;

  /// No description provided for @sellerImportFailedTitle.
  ///
  /// In zh, this message translates to:
  /// **'AI 读不到这份价目表'**
  String get sellerImportFailedTitle;

  /// No description provided for @sellerImportRetry.
  ///
  /// In zh, this message translates to:
  /// **'再上传一次'**
  String get sellerImportRetry;

  /// No description provided for @sellerBackHome.
  ///
  /// In zh, this message translates to:
  /// **'回首页'**
  String get sellerBackHome;

  /// No description provided for @sellerErrHeic.
  ///
  /// In zh, this message translates to:
  /// **'这是 iPhone 的 HEIC 照片，AI 看不懂。请按「选照片」再选一次这张，App 会自动转成 JPG。'**
  String get sellerErrHeic;

  /// No description provided for @sellerImportErrRefused.
  ///
  /// In zh, this message translates to:
  /// **'AI 不肯读这份文件。请确认是价目表，再试一次。'**
  String get sellerImportErrRefused;

  /// No description provided for @sellerImportErrTruncated.
  ///
  /// In zh, this message translates to:
  /// **'价目表太长，AI 读不完。请分成几张照片或几个文件，一份一份上传。'**
  String get sellerImportErrTruncated;

  /// No description provided for @sellerReviewTitle.
  ///
  /// In zh, this message translates to:
  /// **'检查价目表'**
  String get sellerReviewTitle;

  /// No description provided for @sellerReviewSummary.
  ///
  /// In zh, this message translates to:
  /// **'共 {total} 行：新增 {create}、更新 {update}、跳过 {skip}'**
  String sellerReviewSummary(int total, int create, int update, int skip);

  /// No description provided for @sellerReviewUnsure.
  ///
  /// In zh, this message translates to:
  /// **'有 {count} 行 AI 不太肯定，请检查黄色的'**
  String sellerReviewUnsure(int count);

  /// No description provided for @sellerReviewHint.
  ///
  /// In zh, this message translates to:
  /// **'每一行选「新增」「更新」或「跳过」。不对的按「改」。'**
  String get sellerReviewHint;

  /// No description provided for @sellerReviewRow.
  ///
  /// In zh, this message translates to:
  /// **'第 {row} 行'**
  String sellerReviewRow(int row);

  /// No description provided for @sellerReviewCheck.
  ///
  /// In zh, this message translates to:
  /// **'请检查'**
  String get sellerReviewCheck;

  /// No description provided for @sellerReviewNoName.
  ///
  /// In zh, this message translates to:
  /// **'（没有名字）'**
  String get sellerReviewNoName;

  /// No description provided for @sellerReviewNoPrice.
  ///
  /// In zh, this message translates to:
  /// **'没有价钱'**
  String get sellerReviewNoPrice;

  /// No description provided for @sellerReviewRaw.
  ///
  /// In zh, this message translates to:
  /// **'原文：{text}'**
  String sellerReviewRaw(String text);

  /// No description provided for @sellerReviewMatched.
  ///
  /// In zh, this message translates to:
  /// **'会更新：{name}'**
  String sellerReviewMatched(String name);

  /// No description provided for @sellerReviewPriceNow.
  ///
  /// In zh, this message translates to:
  /// **'现在 {price}'**
  String sellerReviewPriceNow(String price);

  /// No description provided for @sellerReviewNoMatch.
  ///
  /// In zh, this message translates to:
  /// **'你的商品里没有一样的，会新增。要改旧商品的价钱，按「更新」选是哪一样。'**
  String get sellerReviewNoMatch;

  /// No description provided for @sellerReviewNoRows.
  ///
  /// In zh, this message translates to:
  /// **'AI 在这份价目表里找不到商品'**
  String get sellerReviewNoRows;

  /// No description provided for @sellerActionCreate.
  ///
  /// In zh, this message translates to:
  /// **'新增'**
  String get sellerActionCreate;

  /// No description provided for @sellerActionUpdate.
  ///
  /// In zh, this message translates to:
  /// **'更新'**
  String get sellerActionUpdate;

  /// No description provided for @sellerActionSkip.
  ///
  /// In zh, this message translates to:
  /// **'跳过'**
  String get sellerActionSkip;

  /// No description provided for @sellerReviewMissing.
  ///
  /// In zh, this message translates to:
  /// **'还缺：{fields}'**
  String sellerReviewMissing(String fields);

  /// No description provided for @sellerMissingName.
  ///
  /// In zh, this message translates to:
  /// **'名字'**
  String get sellerMissingName;

  /// No description provided for @sellerMissingUnit.
  ///
  /// In zh, this message translates to:
  /// **'单位'**
  String get sellerMissingUnit;

  /// No description provided for @sellerMissingPack.
  ///
  /// In zh, this message translates to:
  /// **'包装数量'**
  String get sellerMissingPack;

  /// No description provided for @sellerMissingPrice.
  ///
  /// In zh, this message translates to:
  /// **'价钱'**
  String get sellerMissingPrice;

  /// No description provided for @sellerMissingMatch.
  ///
  /// In zh, this message translates to:
  /// **'要更新哪样商品'**
  String get sellerMissingMatch;

  /// No description provided for @sellerReviewEdit.
  ///
  /// In zh, this message translates to:
  /// **'改'**
  String get sellerReviewEdit;

  /// No description provided for @sellerReviewEditTitle.
  ///
  /// In zh, this message translates to:
  /// **'改第 {row} 行'**
  String sellerReviewEditTitle(int row);

  /// No description provided for @sellerApply.
  ///
  /// In zh, this message translates to:
  /// **'确认上架（{count} 样）'**
  String sellerApply(int count);

  /// No description provided for @sellerApplyDone.
  ///
  /// In zh, this message translates to:
  /// **'上架好了：新增 {created} 样，更新 {updated} 样'**
  String sellerApplyDone(int created, int updated);

  /// No description provided for @sellerReviewApplied.
  ///
  /// In zh, this message translates to:
  /// **'这份价目表已经上架了'**
  String get sellerReviewApplied;

  /// No description provided for @sellerReviewGoProducts.
  ///
  /// In zh, this message translates to:
  /// **'去看商品'**
  String get sellerReviewGoProducts;

  /// No description provided for @sellerReviewWait.
  ///
  /// In zh, this message translates to:
  /// **'等 AI 读完'**
  String get sellerReviewWait;

  /// No description provided for @sellerImportUploadOther.
  ///
  /// In zh, this message translates to:
  /// **'上传另一份'**
  String get sellerImportUploadOther;

  /// No description provided for @sellerImportCheckFailed.
  ///
  /// In zh, this message translates to:
  /// **'查不到这份价目表读得怎样'**
  String get sellerImportCheckFailed;

  /// No description provided for @sellerImportRecovered.
  ///
  /// In zh, this message translates to:
  /// **'刚才选的价目表找回来了，正在上传'**
  String get sellerImportRecovered;

  /// No description provided for @sellerImportErrService.
  ///
  /// In zh, this message translates to:
  /// **'AI 服务暂时有问题。请过几分钟再上传一次。'**
  String get sellerImportErrService;

  /// No description provided for @sellerImportErrTimeout.
  ///
  /// In zh, this message translates to:
  /// **'AI 读太久还没读完。价目表很长的话，请分成几份上传；不长的话，请过几分钟再试。'**
  String get sellerImportErrTimeout;

  /// No description provided for @sellerErrPhotoTooLarge.
  ///
  /// In zh, this message translates to:
  /// **'照片太大了（最多 7 MB）。请用「拍照」重新拍，或选小一点的照片。'**
  String get sellerErrPhotoTooLarge;

  /// No description provided for @sellerErrLoginExpired.
  ///
  /// In zh, this message translates to:
  /// **'登录过期了。请到「设定」登出，再登录一次。'**
  String get sellerErrLoginExpired;

  /// No description provided for @sellerReviewChooseProduct.
  ///
  /// In zh, this message translates to:
  /// **'要更新哪一样商品？'**
  String get sellerReviewChooseProduct;

  /// No description provided for @sellerReviewChangeProduct.
  ///
  /// In zh, this message translates to:
  /// **'换一样商品'**
  String get sellerReviewChangeProduct;

  /// No description provided for @sellerReviewClearMatch.
  ///
  /// In zh, this message translates to:
  /// **'都不是（当新商品）'**
  String get sellerReviewClearMatch;

  /// No description provided for @sellerReviewUsedByRow.
  ///
  /// In zh, this message translates to:
  /// **'第 {row} 行已经对到这样'**
  String sellerReviewUsedByRow(int row);

  /// No description provided for @sellerReviewWillRelist.
  ///
  /// In zh, this message translates to:
  /// **'现在是「{status}」，确认后会上架给买家看'**
  String sellerReviewWillRelist(String status);

  /// No description provided for @sellerReviewPackChange.
  ///
  /// In zh, this message translates to:
  /// **'包装会改：{before} → {after}'**
  String sellerReviewPackChange(String before, String after);

  /// No description provided for @sellerUnitPlural.
  ///
  /// In zh, this message translates to:
  /// **'{unit, select, carton{箱} pack{包} bag{袋} roll{卷} bundle{扎} box{盒} dozen{打} kg{公斤} other{个}}'**
  String sellerUnitPlural(String unit);

  /// No description provided for @sellerErrTooManyImports.
  ///
  /// In zh, this message translates to:
  /// **'刚才上传太多份了。请等 {minutes} 分钟再上传下一份。'**
  String sellerErrTooManyImports(int minutes);

  /// No description provided for @sellerErrSuspended.
  ///
  /// In zh, this message translates to:
  /// **'你的账号暂停了，现在不能上传价目表。请联系客服。'**
  String get sellerErrSuspended;

  /// No description provided for @sellerErrQuotaUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'系统现在太忙，这份还没开始读。请过几分钟再上传一次。'**
  String get sellerErrQuotaUnavailable;

  /// No description provided for @sellerImportErrNoProductsFile.
  ///
  /// In zh, this message translates to:
  /// **'AI 在这个文件里找不到商品名字和价钱。请看看是不是价目表（要有商品名字和价钱），再上传一次。'**
  String get sellerImportErrNoProductsFile;

  /// No description provided for @sellerReviewProductUnknown.
  ///
  /// In zh, this message translates to:
  /// **'读不到会更新哪一样商品。请往下拉再读一次。'**
  String get sellerReviewProductUnknown;

  /// No description provided for @sellerReviewIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'还有 {count} 行没填好（红色的）。请填好，或选「跳过」。'**
  String sellerReviewIncomplete(int count);

  /// No description provided for @voiceHold.
  ///
  /// In zh, this message translates to:
  /// **'按住说话下单'**
  String get voiceHold;

  /// No description provided for @voiceHoldHint.
  ///
  /// In zh, this message translates to:
  /// **'按住按钮，说要买什么（华语、广东话、福建话、马来文、英文都可以），说完放开'**
  String get voiceHoldHint;

  /// No description provided for @voiceRecording.
  ///
  /// In zh, this message translates to:
  /// **'正在录音 {seconds} 秒…放开就送出'**
  String voiceRecording(int seconds);

  /// No description provided for @voiceListening.
  ///
  /// In zh, this message translates to:
  /// **'AI 正在听…'**
  String get voiceListening;

  /// No description provided for @voiceTooShort.
  ///
  /// In zh, this message translates to:
  /// **'太短了。请按住按钮再说一次'**
  String get voiceTooShort;

  /// No description provided for @voiceNoPermission.
  ///
  /// In zh, this message translates to:
  /// **'要允许使用麦克风，才能语音下单'**
  String get voiceNoPermission;

  /// No description provided for @voiceDraftTitle.
  ///
  /// In zh, this message translates to:
  /// **'确认语音订单'**
  String get voiceDraftTitle;

  /// No description provided for @voiceHeard.
  ///
  /// In zh, this message translates to:
  /// **'我听到的：'**
  String get voiceHeard;

  /// No description provided for @voiceYouSaid.
  ///
  /// In zh, this message translates to:
  /// **'你说：「{said}」'**
  String voiceYouSaid(String said);

  /// No description provided for @voiceUnsure.
  ///
  /// In zh, this message translates to:
  /// **'AI 不太确定，请看一下对不对'**
  String get voiceUnsure;

  /// No description provided for @voiceUnmatched.
  ///
  /// In zh, this message translates to:
  /// **'这些没对上商品：'**
  String get voiceUnmatched;

  /// No description provided for @voiceFind.
  ///
  /// In zh, this message translates to:
  /// **'找商品'**
  String get voiceFind;

  /// No description provided for @voiceSwap.
  ///
  /// In zh, this message translates to:
  /// **'换一样'**
  String get voiceSwap;

  /// No description provided for @voiceRemove.
  ///
  /// In zh, this message translates to:
  /// **'删掉'**
  String get voiceRemove;

  /// No description provided for @voiceAddItem.
  ///
  /// In zh, this message translates to:
  /// **'加一样'**
  String get voiceAddItem;

  /// No description provided for @voiceNoItems.
  ///
  /// In zh, this message translates to:
  /// **'还没有商品。按「加一样」，或回去再说一次。'**
  String get voiceNoItems;

  /// No description provided for @voiceSubmit.
  ///
  /// In zh, this message translates to:
  /// **'确认下单 {total}'**
  String voiceSubmit(String total);

  /// No description provided for @voiceDiscard.
  ///
  /// In zh, this message translates to:
  /// **'不要了'**
  String get voiceDiscard;

  /// No description provided for @voiceDiscardConfirm.
  ///
  /// In zh, this message translates to:
  /// **'不要这张语音订单？'**
  String get voiceDiscardConfirm;

  /// No description provided for @voiceDiscarded.
  ///
  /// In zh, this message translates to:
  /// **'已经不要了'**
  String get voiceDiscarded;

  /// No description provided for @voiceDone.
  ///
  /// In zh, this message translates to:
  /// **'这张已经下单了'**
  String get voiceDone;

  /// No description provided for @voiceRejected.
  ///
  /// In zh, this message translates to:
  /// **'这张已经不要了'**
  String get voiceRejected;

  /// No description provided for @voicePendingDrafts.
  ///
  /// In zh, this message translates to:
  /// **'你有 {count} 张语音订单还没确认'**
  String voicePendingDrafts(int count);

  /// No description provided for @voicePickTitle.
  ///
  /// In zh, this message translates to:
  /// **'选商品'**
  String get voicePickTitle;

  /// No description provided for @voiceSearch.
  ///
  /// In zh, this message translates to:
  /// **'找商品名字'**
  String get voiceSearch;

  /// No description provided for @voicePickEmpty.
  ///
  /// In zh, this message translates to:
  /// **'找不到。换个名字试试'**
  String get voicePickEmpty;

  /// No description provided for @voiceErrTooMany.
  ///
  /// In zh, this message translates to:
  /// **'刚才说太多次了。请等 {minutes} 分钟再试'**
  String voiceErrTooMany(int minutes);

  /// No description provided for @voiceErrNoSpeech.
  ///
  /// In zh, this message translates to:
  /// **'听不到声音。请靠近手机再说一次'**
  String get voiceErrNoSpeech;

  /// No description provided for @voiceErrTooLong.
  ///
  /// In zh, this message translates to:
  /// **'太长了，请一次说一分钟以内'**
  String get voiceErrTooLong;

  /// No description provided for @voiceErrUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'语音下单现在不能用，请用一般方式下单'**
  String get voiceErrUnavailable;

  /// No description provided for @voiceErrNotUnderstood.
  ///
  /// In zh, this message translates to:
  /// **'AI 听不懂。请再说一次，或用一般方式下单'**
  String get voiceErrNotUnderstood;

  /// No description provided for @voiceErrRecordAgain.
  ///
  /// In zh, this message translates to:
  /// **'录音有问题，请再录一次'**
  String get voiceErrRecordAgain;

  /// No description provided for @voiceErrNoProducts.
  ///
  /// In zh, this message translates to:
  /// **'现在还没有可以下单的商品'**
  String get voiceErrNoProducts;

  /// No description provided for @voiceErrNotPending.
  ///
  /// In zh, this message translates to:
  /// **'这张语音订单已经处理过了'**
  String get voiceErrNotPending;

  /// No description provided for @voiceErrNotFound.
  ///
  /// In zh, this message translates to:
  /// **'找不到这张语音订单'**
  String get voiceErrNotFound;

  /// No description provided for @voiceErrInvalidProduct.
  ///
  /// In zh, this message translates to:
  /// **'这样商品现在不能下单，请换一样'**
  String get voiceErrInvalidProduct;

  /// No description provided for @subDetails.
  ///
  /// In zh, this message translates to:
  /// **'看订阅和付款记录'**
  String get subDetails;

  /// No description provided for @billTrial.
  ///
  /// In zh, this message translates to:
  /// **'免费试用中，还有 {days} 天'**
  String billTrial(int days);

  /// No description provided for @billActive.
  ///
  /// In zh, this message translates to:
  /// **'已订阅，全部价钱都看得到'**
  String get billActive;

  /// No description provided for @billPastDue.
  ///
  /// In zh, this message translates to:
  /// **'订阅到期了'**
  String get billPastDue;

  /// No description provided for @billUntil.
  ///
  /// In zh, this message translates to:
  /// **'用到 {date}（还有 {days} 天）'**
  String billUntil(String date, int days);

  /// No description provided for @billGraceUntil.
  ///
  /// In zh, this message translates to:
  /// **'{date} 前续费可以保留原价'**
  String billGraceUntil(String date);

  /// No description provided for @billCurrentPrice.
  ///
  /// In zh, this message translates to:
  /// **'现在的月费 {price}'**
  String billCurrentPrice(String price);

  /// No description provided for @payChooseMonths.
  ///
  /// In zh, this message translates to:
  /// **'付几个月？'**
  String get payChooseMonths;

  /// No description provided for @payMonths.
  ///
  /// In zh, this message translates to:
  /// **'{n} 个月'**
  String payMonths(int n);

  /// No description provided for @payTotal.
  ///
  /// In zh, this message translates to:
  /// **'总共'**
  String get payTotal;

  /// No description provided for @payButton.
  ///
  /// In zh, this message translates to:
  /// **'付款 {amount}'**
  String payButton(String amount);

  /// No description provided for @payMethodsNote.
  ///
  /// In zh, this message translates to:
  /// **'可以用 FPX 网银、DuitNow、Touch \'n Go、GrabPay、ShopeePay、Boost'**
  String get payMethodsNote;

  /// No description provided for @payCheck.
  ///
  /// In zh, this message translates to:
  /// **'我付好了，看一下'**
  String get payCheck;

  /// No description provided for @payOpenFailed.
  ///
  /// In zh, this message translates to:
  /// **'打不开付款页，请再试一次'**
  String get payOpenFailed;

  /// No description provided for @payDone.
  ///
  /// In zh, this message translates to:
  /// **'收到付款 {amount}，谢谢！'**
  String payDone(String amount);

  /// No description provided for @payNotYet.
  ///
  /// In zh, this message translates to:
  /// **'还没收到付款。付好了的话，等一下再看'**
  String get payNotYet;

  /// No description provided for @payHistory.
  ///
  /// In zh, this message translates to:
  /// **'付过的'**
  String get payHistory;

  /// No description provided for @payMethodFpx.
  ///
  /// In zh, this message translates to:
  /// **'FPX 网银'**
  String get payMethodFpx;

  /// No description provided for @payMethodDuitnow.
  ///
  /// In zh, this message translates to:
  /// **'DuitNow'**
  String get payMethodDuitnow;

  /// No description provided for @payMethodEwallet.
  ///
  /// In zh, this message translates to:
  /// **'电子钱包'**
  String get payMethodEwallet;

  /// No description provided for @payMethodCard.
  ///
  /// In zh, this message translates to:
  /// **'银行卡'**
  String get payMethodCard;

  /// No description provided for @payMethodOther.
  ///
  /// In zh, this message translates to:
  /// **'其他'**
  String get payMethodOther;

  /// No description provided for @payErrNotReady.
  ///
  /// In zh, this message translates to:
  /// **'网上付款还没开通，请联络客服'**
  String get payErrNotReady;

  /// No description provided for @payErrNothingDue.
  ///
  /// In zh, this message translates to:
  /// **'这一项已经付过了'**
  String get payErrNothingDue;

  /// No description provided for @payErrFoundingFull.
  ///
  /// In zh, this message translates to:
  /// **'创始会员名额满了'**
  String get payErrFoundingFull;

  /// No description provided for @payErrTooMany.
  ///
  /// In zh, this message translates to:
  /// **'按太多次了，请等一下再试'**
  String get payErrTooMany;

  /// No description provided for @payErrGateway.
  ///
  /// In zh, this message translates to:
  /// **'付款系统暂时不能用，请等一下再试'**
  String get payErrGateway;

  /// No description provided for @sellerBillingTitle.
  ///
  /// In zh, this message translates to:
  /// **'收费和账单'**
  String get sellerBillingTitle;

  /// No description provided for @sellerBillingHint.
  ///
  /// In zh, this message translates to:
  /// **'佣金账单、创始会员上架费'**
  String get sellerBillingHint;

  /// No description provided for @sellerBillingOutstanding.
  ///
  /// In zh, this message translates to:
  /// **'还有 {amount} 佣金没付'**
  String sellerBillingOutstanding(String amount);

  /// No description provided for @sellerCommissionRate.
  ///
  /// In zh, this message translates to:
  /// **'你的佣金：每张单 {rate}'**
  String sellerCommissionRate(String rate);

  /// No description provided for @sellerCommissionRule.
  ///
  /// In zh, this message translates to:
  /// **'只算已送达的货价，不算运费；缺货和取消的不算。每个月 1 号收到上个月的账单。'**
  String get sellerCommissionRule;

  /// No description provided for @sellerThisMonthOrders.
  ///
  /// In zh, this message translates to:
  /// **'已送达的单'**
  String get sellerThisMonthOrders;

  /// No description provided for @sellerThisMonthGoods.
  ///
  /// In zh, this message translates to:
  /// **'货价（不含运费）'**
  String get sellerThisMonthGoods;

  /// No description provided for @sellerThisMonthCommission.
  ///
  /// In zh, this message translates to:
  /// **'这个月到现在的佣金'**
  String get sellerThisMonthCommission;

  /// No description provided for @sellerInvoices.
  ///
  /// In zh, this message translates to:
  /// **'每月账单'**
  String get sellerInvoices;

  /// No description provided for @sellerNoInvoices.
  ///
  /// In zh, this message translates to:
  /// **'还没有账单'**
  String get sellerNoInvoices;

  /// No description provided for @listingFeeTitle.
  ///
  /// In zh, this message translates to:
  /// **'创始会员上架费'**
  String get listingFeeTitle;

  /// No description provided for @listingFeePaid.
  ///
  /// In zh, this message translates to:
  /// **'已付，谢谢！'**
  String get listingFeePaid;

  /// No description provided for @listingFeePaidNo.
  ///
  /// In zh, this message translates to:
  /// **'创始会员第 {no} 号，上架费已付'**
  String listingFeePaidNo(int no);

  /// No description provided for @listingFeeDue.
  ///
  /// In zh, this message translates to:
  /// **'你是创始会员第 {no} 号，上架费 {fee}（一次）'**
  String listingFeeDue(String fee, int no);

  /// No description provided for @listingFeeJoin.
  ///
  /// In zh, this message translates to:
  /// **'付 {fee}（一次）成为创始会员，佣金比较低。还有 {seats} 个名额'**
  String listingFeeJoin(String fee, int seats);

  /// No description provided for @listingFeeFull.
  ///
  /// In zh, this message translates to:
  /// **'创始会员名额满了'**
  String get listingFeeFull;

  /// No description provided for @invoiceTitle.
  ///
  /// In zh, this message translates to:
  /// **'佣金账单'**
  String get invoiceTitle;

  /// No description provided for @invoicePdf.
  ///
  /// In zh, this message translates to:
  /// **'印 / 存 PDF'**
  String get invoicePdf;

  /// No description provided for @invoiceDraft.
  ///
  /// In zh, this message translates to:
  /// **'草稿'**
  String get invoiceDraft;

  /// No description provided for @invoiceIssued.
  ///
  /// In zh, this message translates to:
  /// **'待付款'**
  String get invoiceIssued;

  /// No description provided for @invoiceOverdue.
  ///
  /// In zh, this message translates to:
  /// **'逾期'**
  String get invoiceOverdue;

  /// No description provided for @invoicePaid.
  ///
  /// In zh, this message translates to:
  /// **'已付'**
  String get invoicePaid;

  /// No description provided for @invoiceVoid.
  ///
  /// In zh, this message translates to:
  /// **'作废'**
  String get invoiceVoid;

  /// No description provided for @invoiceDue.
  ///
  /// In zh, this message translates to:
  /// **'{date} 前付'**
  String invoiceDue(String date);

  /// No description provided for @invoicePaidOn.
  ///
  /// In zh, this message translates to:
  /// **'{date} 付了'**
  String invoicePaidOn(String date);

  /// No description provided for @invoiceCommission.
  ///
  /// In zh, this message translates to:
  /// **'佣金'**
  String get invoiceCommission;

  /// No description provided for @invoiceLines.
  ///
  /// In zh, this message translates to:
  /// **'每张单'**
  String get invoiceLines;

  /// No description provided for @invoiceLineText.
  ///
  /// In zh, this message translates to:
  /// **'货价 {goods} x {rate}'**
  String invoiceLineText(String goods, String rate);

  /// No description provided for @invoiceColOrder.
  ///
  /// In zh, this message translates to:
  /// **'订单'**
  String get invoiceColOrder;

  /// No description provided for @invoiceColShop.
  ///
  /// In zh, this message translates to:
  /// **'店'**
  String get invoiceColShop;

  /// No description provided for @invoiceColGoods.
  ///
  /// In zh, this message translates to:
  /// **'货价'**
  String get invoiceColGoods;

  /// No description provided for @invoiceColRate.
  ///
  /// In zh, this message translates to:
  /// **'比例'**
  String get invoiceColRate;

  /// No description provided for @sellerOrdersLoadMore.
  ///
  /// In zh, this message translates to:
  /// **'再看更早的订单'**
  String get sellerOrdersLoadMore;

  /// No description provided for @sellerShopWhatsapp.
  ///
  /// In zh, this message translates to:
  /// **'WhatsApp：{phone}'**
  String sellerShopWhatsapp(String phone);

  /// No description provided for @sellerReviewAppliedRows.
  ///
  /// In zh, this message translates to:
  /// **'这一份已经上架了，下面的内容不能再改。要改价钱请到「商品和价钱」。'**
  String get sellerReviewAppliedRows;

  /// No description provided for @plErrEmptyFile.
  ///
  /// In zh, this message translates to:
  /// **'这个文件是空的（0 KB），里面什么都没有。请重新存一次再上传，或直接拍照。'**
  String get plErrEmptyFile;

  /// No description provided for @plErrFileNotFound.
  ///
  /// In zh, this message translates to:
  /// **'上传的文件不见了，AI 拿不到。请再上传一次。'**
  String get plErrFileNotFound;

  /// No description provided for @plErrInvalidFilePath.
  ///
  /// In zh, this message translates to:
  /// **'文件存放的位置不对，系统读不到。请重新上传；还是不行请联系客服。'**
  String get plErrInvalidFilePath;

  /// No description provided for @plErrDownloadFailed.
  ///
  /// In zh, this message translates to:
  /// **'系统暂时拿不到你上传的文件。请过几分钟再上传一次。'**
  String get plErrDownloadFailed;

  /// No description provided for @plErrSpreadsheetUnreadable.
  ///
  /// In zh, this message translates to:
  /// **'这个 Excel 文件打不开（可能坏了或设了密码）。请在电脑上打开，另存成 .xlsx 再上传，或拍照上传。'**
  String get plErrSpreadsheetUnreadable;

  /// No description provided for @plErrEmptySpreadsheet.
  ///
  /// In zh, this message translates to:
  /// **'这个表格里面没有资料。请确认选对了文件、价目表有写在表格里，再上传。'**
  String get plErrEmptySpreadsheet;

  /// No description provided for @plErrTooManyRows.
  ///
  /// In zh, this message translates to:
  /// **'这个表格太长了（最多大约 1200 样商品）。请分成几个文件，一份一份上传。'**
  String get plErrTooManyRows;

  /// No description provided for @plErrAiInvalidOutput.
  ///
  /// In zh, this message translates to:
  /// **'AI 读出来的结果乱掉了。请再上传一次；照片的话请拍正、拍清楚一点。'**
  String get plErrAiInvalidOutput;

  /// No description provided for @plErrNoProductsPhoto.
  ///
  /// In zh, this message translates to:
  /// **'AI 在照片里找不到商品名字和价钱。请把整张价目表拍清楚（不要反光、不要太远），再试一次。'**
  String get plErrNoProductsPhoto;

  /// No description provided for @plErrAiBusy.
  ///
  /// In zh, this message translates to:
  /// **'现在很多人在用 AI，排不到。请等 5 分钟再上传一次。'**
  String get plErrAiBusy;

  /// No description provided for @plErrAiUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'AI 服务暂时停了。请过半小时再上传；急的话可以先在「商品和价钱」自己加。'**
  String get plErrAiUnavailable;

  /// No description provided for @plErrAiFailed.
  ///
  /// In zh, this message translates to:
  /// **'AI 读的时候出错了，这份没读完。请再上传一次。'**
  String get plErrAiFailed;

  /// No description provided for @plErrAiAuthFailed.
  ///
  /// In zh, this message translates to:
  /// **'AI 服务的设定出了问题（不是你的错）。请联系客服，我们修好后再上传。'**
  String get plErrAiAuthFailed;

  /// No description provided for @plErrAiRequestRejected.
  ///
  /// In zh, this message translates to:
  /// **'AI 不收这份文件（可能页数太多或格式特别）。请拍照上传，或另存成 PDF 再试。'**
  String get plErrAiRequestRejected;

  /// No description provided for @plErrAiNotConfigured.
  ///
  /// In zh, this message translates to:
  /// **'价目表 AI 还没开放。请先在「商品和价钱」自己加，或请客服帮你加。'**
  String get plErrAiNotConfigured;

  /// No description provided for @plErrDbError.
  ///
  /// In zh, this message translates to:
  /// **'系统存资料的时候出错了。请过几分钟再上传一次。'**
  String get plErrDbError;

  /// No description provided for @plErrInternal.
  ///
  /// In zh, this message translates to:
  /// **'系统出错了，这份没读到。请再上传一次；一直这样请联系客服。'**
  String get plErrInternal;

  /// No description provided for @plErrStartFailed.
  ///
  /// In zh, this message translates to:
  /// **'这份价目表没有开始读（叫不到 AI）。请再上传一次。'**
  String get plErrStartFailed;

  /// No description provided for @plErrNetwork.
  ///
  /// In zh, this message translates to:
  /// **'上传的时候网络断了，AI 没开始读。请检查网络，再上传一次。'**
  String get plErrNetwork;

  /// No description provided for @plErrInvalidImportId.
  ///
  /// In zh, this message translates to:
  /// **'这份价目表的编号不对。请回到首页，重新上传。'**
  String get plErrInvalidImportId;

  /// No description provided for @plErrImportNotFound.
  ///
  /// In zh, this message translates to:
  /// **'找不到这份价目表（可能已经删掉了）。请重新上传。'**
  String get plErrImportNotFound;

  /// No description provided for @plErrImportNotProcessing.
  ///
  /// In zh, this message translates to:
  /// **'这份价目表已经读过了。请回首页看结果，或上传新的一份。'**
  String get plErrImportNotProcessing;

  /// No description provided for @plErrConfigMissing.
  ///
  /// In zh, this message translates to:
  /// **'价目表功能的设定还没弄好（不是你的错）。请联系客服。'**
  String get plErrConfigMissing;

  /// No description provided for @plErrMethodNotAllowed.
  ///
  /// In zh, this message translates to:
  /// **'App 版本太旧了。请更新 App 再上传。'**
  String get plErrMethodNotAllowed;

  /// No description provided for @companySectionTitle.
  ///
  /// In zh, this message translates to:
  /// **'我的公司'**
  String get companySectionTitle;

  /// No description provided for @companyMemberOf.
  ///
  /// In zh, this message translates to:
  /// **'你是这家公司的成员：{roles}'**
  String companyMemberOf(String roles);

  /// No description provided for @companyComingSoon.
  ///
  /// In zh, this message translates to:
  /// **'审批和申请在「公司采购」里；收货下一版推出。'**
  String get companyComingSoon;

  /// No description provided for @companyPlanManaged.
  ///
  /// In zh, this message translates to:
  /// **'方案由贵公司管理'**
  String get companyPlanManaged;

  /// No description provided for @companySuspended.
  ///
  /// In zh, this message translates to:
  /// **'公司已停权'**
  String get companySuspended;

  /// No description provided for @companyRoleAdmin.
  ///
  /// In zh, this message translates to:
  /// **'管理员'**
  String get companyRoleAdmin;

  /// No description provided for @companyRoleApprover.
  ///
  /// In zh, this message translates to:
  /// **'审批'**
  String get companyRoleApprover;

  /// No description provided for @companyRoleFinance.
  ///
  /// In zh, this message translates to:
  /// **'财务'**
  String get companyRoleFinance;

  /// No description provided for @companyRoleRequester.
  ///
  /// In zh, this message translates to:
  /// **'申请人'**
  String get companyRoleRequester;

  /// No description provided for @navHome.
  ///
  /// In zh, this message translates to:
  /// **'首页'**
  String get navHome;

  /// No description provided for @navBrowse.
  ///
  /// In zh, this message translates to:
  /// **'分类'**
  String get navBrowse;

  /// No description provided for @navCart.
  ///
  /// In zh, this message translates to:
  /// **'购物车'**
  String get navCart;

  /// No description provided for @navOrders.
  ///
  /// In zh, this message translates to:
  /// **'订单'**
  String get navOrders;

  /// No description provided for @navMe.
  ///
  /// In zh, this message translates to:
  /// **'我的'**
  String get navMe;

  /// No description provided for @homeFrequent.
  ///
  /// In zh, this message translates to:
  /// **'常买的商品'**
  String get homeFrequent;

  /// No description provided for @homeRecentOrders.
  ///
  /// In zh, this message translates to:
  /// **'最近的订单'**
  String get homeRecentOrders;

  /// No description provided for @seeAll.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get seeAll;

  /// No description provided for @lastOrdered.
  ///
  /// In zh, this message translates to:
  /// **'上次 {qty} {unit}'**
  String lastOrdered(int qty, String unit);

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

  /// No description provided for @colAmount.
  ///
  /// In zh, this message translates to:
  /// **'金额'**
  String get colAmount;

  /// No description provided for @cheapestTag.
  ///
  /// In zh, this message translates to:
  /// **'最便宜'**
  String get cheapestTag;

  /// No description provided for @addShort.
  ///
  /// In zh, this message translates to:
  /// **'加入'**
  String get addShort;

  /// No description provided for @companyProcurement.
  ///
  /// In zh, this message translates to:
  /// **'公司采购'**
  String get companyProcurement;

  /// No description provided for @companyOpenProcurement.
  ///
  /// In zh, this message translates to:
  /// **'打开公司采购（审批、申请）'**
  String get companyOpenProcurement;

  /// No description provided for @companyPendingCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 张申请单等你审批'**
  String companyPendingCount(int count);

  /// No description provided for @companyApprovals.
  ///
  /// In zh, this message translates to:
  /// **'等我审批'**
  String get companyApprovals;

  /// No description provided for @companyApprovalsEmpty.
  ///
  /// In zh, this message translates to:
  /// **'现在没有要你批的申请单'**
  String get companyApprovalsEmpty;

  /// No description provided for @companyMyRequisitions.
  ///
  /// In zh, this message translates to:
  /// **'我的申请单'**
  String get companyMyRequisitions;

  /// No description provided for @companyMyRequisitionsOf.
  ///
  /// In zh, this message translates to:
  /// **'我的申请单（{name}）'**
  String companyMyRequisitionsOf(String name);

  /// No description provided for @companyMyRequisitionsEmpty.
  ///
  /// In zh, this message translates to:
  /// **'还没有申请单'**
  String get companyMyRequisitionsEmpty;

  /// No description provided for @companyNewRequisition.
  ///
  /// In zh, this message translates to:
  /// **'开新申请'**
  String get companyNewRequisition;

  /// No description provided for @companyNewRequisitionHint.
  ///
  /// In zh, this message translates to:
  /// **'选商品 → 加入申请单 → 送出审批'**
  String get companyNewRequisitionHint;

  /// No description provided for @companyPickSite.
  ///
  /// In zh, this message translates to:
  /// **'送到哪个分店？'**
  String get companyPickSite;

  /// No description provided for @companyRequisition.
  ///
  /// In zh, this message translates to:
  /// **'申请单'**
  String get companyRequisition;

  /// No description provided for @companyFlagsHigh.
  ///
  /// In zh, this message translates to:
  /// **'{count} 个要留意'**
  String companyFlagsHigh(int count);

  /// No description provided for @companyReqDraft.
  ///
  /// In zh, this message translates to:
  /// **'草稿'**
  String get companyReqDraft;

  /// No description provided for @companyReqPending.
  ///
  /// In zh, this message translates to:
  /// **'等审批'**
  String get companyReqPending;

  /// No description provided for @companyReqReturned.
  ///
  /// In zh, this message translates to:
  /// **'退回修改'**
  String get companyReqReturned;

  /// No description provided for @companyReqRejected.
  ///
  /// In zh, this message translates to:
  /// **'不批'**
  String get companyReqRejected;

  /// No description provided for @companyReqApproved.
  ///
  /// In zh, this message translates to:
  /// **'已批准'**
  String get companyReqApproved;

  /// No description provided for @companyReqPartiallyOrdered.
  ///
  /// In zh, this message translates to:
  /// **'部分已下单'**
  String get companyReqPartiallyOrdered;

  /// No description provided for @companyReqOrdered.
  ///
  /// In zh, this message translates to:
  /// **'已下单'**
  String get companyReqOrdered;

  /// No description provided for @companyReqClosed.
  ///
  /// In zh, this message translates to:
  /// **'已完成'**
  String get companyReqClosed;

  /// No description provided for @companyReqCancelled.
  ///
  /// In zh, this message translates to:
  /// **'已取消'**
  String get companyReqCancelled;

  /// No description provided for @companySevHigh.
  ///
  /// In zh, this message translates to:
  /// **'要留意'**
  String get companySevHigh;

  /// No description provided for @companySevMedium.
  ///
  /// In zh, this message translates to:
  /// **'看一下'**
  String get companySevMedium;

  /// No description provided for @companySevLow.
  ///
  /// In zh, this message translates to:
  /// **'提示'**
  String get companySevLow;

  /// No description provided for @companyAssistant.
  ///
  /// In zh, this message translates to:
  /// **'审批助手'**
  String get companyAssistant;

  /// No description provided for @companyAssistantHint.
  ///
  /// In zh, this message translates to:
  /// **'系统照固定规则查到的。批不批由你决定。'**
  String get companyAssistantHint;

  /// No description provided for @companyNoFlags.
  ///
  /// In zh, this message translates to:
  /// **'没有发现要留意的地方'**
  String get companyNoFlags;

  /// No description provided for @companyFlagSplit.
  ///
  /// In zh, this message translates to:
  /// **'可能拆单'**
  String get companyFlagSplit;

  /// No description provided for @companyFlagSplitBody.
  ///
  /// In zh, this message translates to:
  /// **'72 小时内还有 {count} 张相关的申请单，加起来 {combined}，超过审批限额 {limit}。'**
  String companyFlagSplitBody(int count, String combined, String limit);

  /// No description provided for @companyFlagOverBudget.
  ///
  /// In zh, this message translates to:
  /// **'超预算'**
  String get companyFlagOverBudget;

  /// No description provided for @companyFlagOverBudgetBody.
  ///
  /// In zh, this message translates to:
  /// **'这个月预算 {amount}，批了这张会超 {over}。'**
  String companyFlagOverBudgetBody(String amount, String over);

  /// No description provided for @companyFlagAboveBenchmark.
  ///
  /// In zh, this message translates to:
  /// **'价钱比市价高'**
  String get companyFlagAboveBenchmark;

  /// No description provided for @companyFlagAboveBenchmarkBody.
  ///
  /// In zh, this message translates to:
  /// **'每个 {price} 仙，市价 {median} 仙，高 {pct}%。'**
  String companyFlagAboveBenchmarkBody(String price, String median, String pct);

  /// No description provided for @companyFlagAboveLastPaid.
  ///
  /// In zh, this message translates to:
  /// **'比上次买的贵'**
  String get companyFlagAboveLastPaid;

  /// No description provided for @companyFlagAboveLastPaidBody.
  ///
  /// In zh, this message translates to:
  /// **'每个 {price} 仙，上次 {last} 仙，高 {pct}%。'**
  String companyFlagAboveLastPaidBody(String price, String last, String pct);

  /// No description provided for @companyFlagCheaper.
  ///
  /// In zh, this message translates to:
  /// **'别家更便宜'**
  String get companyFlagCheaper;

  /// No description provided for @companyFlagCheaperBody.
  ///
  /// In zh, this message translates to:
  /// **'{supplier} 每个 {best} 仙，便宜 {pct}%。'**
  String companyFlagCheaperBody(String supplier, String best, String pct);

  /// No description provided for @companyFlagUnusualQty.
  ///
  /// In zh, this message translates to:
  /// **'数量比平常多'**
  String get companyFlagUnusualQty;

  /// No description provided for @companyFlagUnusualQtyBody.
  ///
  /// In zh, this message translates to:
  /// **'这次 {qty} 个，平常 {median} 个。'**
  String companyFlagUnusualQtyBody(int qty, int median);

  /// No description provided for @companyFlagNewSupplier.
  ///
  /// In zh, this message translates to:
  /// **'新的批发商'**
  String get companyFlagNewSupplier;

  /// No description provided for @companyFlagNewSupplierBody.
  ///
  /// In zh, this message translates to:
  /// **'公司没跟 {supplier} 买过。'**
  String companyFlagNewSupplierBody(String supplier);

  /// No description provided for @companyFlagFreeText.
  ///
  /// In zh, this message translates to:
  /// **'有没价钱的行'**
  String get companyFlagFreeText;

  /// No description provided for @companyFlagFreeTextBody.
  ///
  /// In zh, this message translates to:
  /// **'{count} 行没有价钱，要先询价。'**
  String companyFlagFreeTextBody(int count);

  /// No description provided for @companyAiSuggests.
  ///
  /// In zh, this message translates to:
  /// **'AI 建议：{what}'**
  String companyAiSuggests(String what);

  /// No description provided for @companyAiApprove.
  ///
  /// In zh, this message translates to:
  /// **'可以批'**
  String get companyAiApprove;

  /// No description provided for @companyAiReview.
  ///
  /// In zh, this message translates to:
  /// **'再看一下'**
  String get companyAiReview;

  /// No description provided for @companyAiReject.
  ///
  /// In zh, this message translates to:
  /// **'不要批'**
  String get companyAiReject;

  /// No description provided for @companyAiYouDecide.
  ///
  /// In zh, this message translates to:
  /// **'只是建议，最后由你决定'**
  String get companyAiYouDecide;

  /// No description provided for @companyAiWriting.
  ///
  /// In zh, this message translates to:
  /// **'AI 在写说明……'**
  String get companyAiWriting;

  /// No description provided for @companyAiUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'现在没有 AI 说明（上面的警告照样可以看）'**
  String get companyAiUnavailable;

  /// No description provided for @companyProbUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'商品下架了'**
  String get companyProbUnavailable;

  /// No description provided for @companyProbNotDelivering.
  ///
  /// In zh, this message translates to:
  /// **'不送这个分店'**
  String get companyProbNotDelivering;

  /// No description provided for @companyProbLocked.
  ///
  /// In zh, this message translates to:
  /// **'看不到价钱'**
  String get companyProbLocked;

  /// No description provided for @companyProbOutOfStock.
  ///
  /// In zh, this message translates to:
  /// **'缺货'**
  String get companyProbOutOfStock;

  /// No description provided for @companyProbMinQty.
  ///
  /// In zh, this message translates to:
  /// **'不到起订量'**
  String get companyProbMinQty;

  /// No description provided for @companyProbMinOrder.
  ///
  /// In zh, this message translates to:
  /// **'不到最低消费'**
  String get companyProbMinOrder;

  /// No description provided for @companyProbOther.
  ///
  /// In zh, this message translates to:
  /// **'有问题'**
  String get companyProbOther;

  /// No description provided for @companyAdd.
  ///
  /// In zh, this message translates to:
  /// **'加入申请单'**
  String get companyAdd;

  /// No description provided for @companyAdded.
  ///
  /// In zh, this message translates to:
  /// **'加入申请单了'**
  String get companyAdded;

  /// No description provided for @companyBrowseEmpty.
  ///
  /// In zh, this message translates to:
  /// **'找不到商品'**
  String get companyBrowseEmpty;

  /// No description provided for @companyPriceHidden.
  ///
  /// In zh, this message translates to:
  /// **'看不到价钱'**
  String get companyPriceHidden;

  /// No description provided for @companyMinQty.
  ///
  /// In zh, this message translates to:
  /// **'最少 {qty} {unit}'**
  String companyMinQty(int qty, String unit);

  /// No description provided for @companyOpenDraft.
  ///
  /// In zh, this message translates to:
  /// **'看申请单（加了 {count} 样）'**
  String companyOpenDraft(int count);

  /// No description provided for @companyApprove.
  ///
  /// In zh, this message translates to:
  /// **'批准'**
  String get companyApprove;

  /// No description provided for @companyReturn.
  ///
  /// In zh, this message translates to:
  /// **'退回'**
  String get companyReturn;

  /// No description provided for @companyReject.
  ///
  /// In zh, this message translates to:
  /// **'不批'**
  String get companyReject;

  /// No description provided for @companyApproveTitle.
  ///
  /// In zh, this message translates to:
  /// **'批准这张 {amount} 的申请单？'**
  String companyApproveTitle(String amount);

  /// No description provided for @companyApproveHighWarning.
  ///
  /// In zh, this message translates to:
  /// **'这张单有「要留意」的警告，请先看过上面的审批助手。'**
  String get companyApproveHighWarning;

  /// No description provided for @companyApproved.
  ///
  /// In zh, this message translates to:
  /// **'批准了'**
  String get companyApproved;

  /// No description provided for @companyReturnTitle.
  ///
  /// In zh, this message translates to:
  /// **'退回给申请人修改？'**
  String get companyReturnTitle;

  /// No description provided for @companyRejectTitle.
  ///
  /// In zh, this message translates to:
  /// **'不批这张申请单？'**
  String get companyRejectTitle;

  /// No description provided for @companyReturnHelp.
  ///
  /// In zh, this message translates to:
  /// **'申请人改好可以再送出。'**
  String get companyReturnHelp;

  /// No description provided for @companyRejectHelp.
  ///
  /// In zh, this message translates to:
  /// **'这张单就结束了。'**
  String get companyRejectHelp;

  /// No description provided for @companyReason.
  ///
  /// In zh, this message translates to:
  /// **'原因'**
  String get companyReason;

  /// No description provided for @companyReasonRequired.
  ///
  /// In zh, this message translates to:
  /// **'请写原因'**
  String get companyReasonRequired;

  /// No description provided for @companyReturned.
  ///
  /// In zh, this message translates to:
  /// **'退回了'**
  String get companyReturned;

  /// No description provided for @companyRejected.
  ///
  /// In zh, this message translates to:
  /// **'不批'**
  String get companyRejected;

  /// No description provided for @companyReturnedBecause.
  ///
  /// In zh, this message translates to:
  /// **'退回修改：{reason}'**
  String companyReturnedBecause(String reason);

  /// No description provided for @companyRejectedBecause.
  ///
  /// In zh, this message translates to:
  /// **'不批：{reason}'**
  String companyRejectedBecause(String reason);

  /// No description provided for @companySubmit.
  ///
  /// In zh, this message translates to:
  /// **'送出审批'**
  String get companySubmit;

  /// No description provided for @companySubmitted.
  ///
  /// In zh, this message translates to:
  /// **'送出了，等审批'**
  String get companySubmitted;

  /// No description provided for @companySubmittedAuto.
  ///
  /// In zh, this message translates to:
  /// **'金额小：自动批准了'**
  String get companySubmittedAuto;

  /// No description provided for @companyTotal.
  ///
  /// In zh, this message translates to:
  /// **'总额（含运费）'**
  String get companyTotal;

  /// No description provided for @companyCancelShort.
  ///
  /// In zh, this message translates to:
  /// **'不要了'**
  String get companyCancelShort;

  /// No description provided for @companyCancelTitle.
  ///
  /// In zh, this message translates to:
  /// **'取消这张申请单？'**
  String get companyCancelTitle;

  /// No description provided for @companyCancelConfirm.
  ///
  /// In zh, this message translates to:
  /// **'取消申请单'**
  String get companyCancelConfirm;

  /// No description provided for @companyCancelled.
  ///
  /// In zh, this message translates to:
  /// **'取消了'**
  String get companyCancelled;

  /// No description provided for @companyRequestedBy.
  ///
  /// In zh, this message translates to:
  /// **'申请人：{name}'**
  String companyRequestedBy(String name);

  /// No description provided for @companyNeededBy.
  ///
  /// In zh, this message translates to:
  /// **'{date} 要'**
  String companyNeededBy(String date);

  /// No description provided for @companyStepOf.
  ///
  /// In zh, this message translates to:
  /// **'第 {step} / {total} 层审批'**
  String companyStepOf(int step, int total);

  /// No description provided for @companyLines.
  ///
  /// In zh, this message translates to:
  /// **'要买的东西（{count}）'**
  String companyLines(int count);

  /// No description provided for @companyNoPrice.
  ///
  /// In zh, this message translates to:
  /// **'没价钱，要先询价'**
  String get companyNoPrice;

  /// No description provided for @companyGroupShort.
  ///
  /// In zh, this message translates to:
  /// **'{supplier}：还差 {amount} 才到最低消费'**
  String companyGroupShort(String supplier, String amount);

  /// No description provided for @companyAddMore.
  ///
  /// In zh, this message translates to:
  /// **'再加商品'**
  String get companyAddMore;

  /// No description provided for @companyApprovalSteps.
  ///
  /// In zh, this message translates to:
  /// **'审批'**
  String get companyApprovalSteps;

  /// No description provided for @companyStepLine.
  ///
  /// In zh, this message translates to:
  /// **'第 {n} 层：{who}'**
  String companyStepLine(int n, String who);

  /// No description provided for @companyStepAuto.
  ///
  /// In zh, this message translates to:
  /// **'规则自动批准'**
  String get companyStepAuto;

  /// No description provided for @companyPurchaseOrders.
  ///
  /// In zh, this message translates to:
  /// **'采购单'**
  String get companyPurchaseOrders;

  /// No description provided for @companySellerPo.
  ///
  /// In zh, this message translates to:
  /// **'采购单 {no} · {company}'**
  String companySellerPo(String no, String company);

  /// No description provided for @companySellerPoCod.
  ///
  /// In zh, this message translates to:
  /// **'公司采购单：货到付款'**
  String get companySellerPoCod;

  /// No description provided for @companySellerPoCredit.
  ///
  /// In zh, this message translates to:
  /// **'公司采购单：赊账 {days} 天'**
  String companySellerPoCredit(int days);

  /// No description provided for @companyErrStepDecided.
  ///
  /// In zh, this message translates to:
  /// **'这一层已经有人批了'**
  String get companyErrStepDecided;

  /// No description provided for @companyErrOwn.
  ///
  /// In zh, this message translates to:
  /// **'不能批自己的申请单'**
  String get companyErrOwn;

  /// No description provided for @companyErrState.
  ///
  /// In zh, this message translates to:
  /// **'这张单的状态变了，请拉一下更新'**
  String get companyErrState;

  /// No description provided for @companyErrNoApprover.
  ///
  /// In zh, this message translates to:
  /// **'找不到能批的人，请公司的管理员看审批规则'**
  String get companyErrNoApprover;

  /// No description provided for @companyErrProblems.
  ///
  /// In zh, this message translates to:
  /// **'有几样有问题（看红色的），改好才能送出'**
  String get companyErrProblems;

  /// No description provided for @companyErrPlan.
  ///
  /// In zh, this message translates to:
  /// **'公司的方案现在不能用，请找公司的管理员'**
  String get companyErrPlan;

  /// No description provided for @companyErrUsePo.
  ///
  /// In zh, this message translates to:
  /// **'这是公司的采购单，不能在这里取消或收货'**
  String get companyErrUsePo;

  /// No description provided for @companySend.
  ///
  /// In zh, this message translates to:
  /// **'送出'**
  String get companySend;

  /// No description provided for @companyTermsCod.
  ///
  /// In zh, this message translates to:
  /// **'货到付款'**
  String get companyTermsCod;

  /// No description provided for @companyTermsCredit.
  ///
  /// In zh, this message translates to:
  /// **'记账 {days} 天'**
  String companyTermsCredit(int days);

  /// No description provided for @companyReceiving.
  ///
  /// In zh, this message translates to:
  /// **'收货（{n}）'**
  String companyReceiving(int n);

  /// No description provided for @companyReceivingHint.
  ///
  /// In zh, this message translates to:
  /// **'货到了，按进去点数量'**
  String get companyReceivingHint;

  /// No description provided for @companyReceivingNone.
  ///
  /// In zh, this message translates to:
  /// **'现在没有等收货的采购单'**
  String get companyReceivingNone;

  /// No description provided for @companyReceivingTitle.
  ///
  /// In zh, this message translates to:
  /// **'收货'**
  String get companyReceivingTitle;

  /// No description provided for @companyReceivingEmpty.
  ///
  /// In zh, this message translates to:
  /// **'没有等收货的采购单。批发商确认了订单才会出现在这里。'**
  String get companyReceivingEmpty;

  /// No description provided for @companyPoPartly.
  ///
  /// In zh, this message translates to:
  /// **'收了一部分'**
  String get companyPoPartly;

  /// No description provided for @companyPoToReceive.
  ///
  /// In zh, this message translates to:
  /// **'等收货'**
  String get companyPoToReceive;

  /// No description provided for @companyPoSupplierDelivered.
  ///
  /// In zh, this message translates to:
  /// **'批发商说已送达'**
  String get companyPoSupplierDelivered;

  /// No description provided for @companyPoOnTheWay.
  ///
  /// In zh, this message translates to:
  /// **'送货中'**
  String get companyPoOnTheWay;

  /// No description provided for @companyReceiveNotAllowed.
  ///
  /// In zh, this message translates to:
  /// **'这张采购单现在不能收货（批发商还没确认，或已经收完了）。'**
  String get companyReceiveNotAllowed;

  /// No description provided for @companyScanDo.
  ///
  /// In zh, this message translates to:
  /// **'拍送货单（AI 先填好）'**
  String get companyScanDo;

  /// No description provided for @companyAiReading.
  ///
  /// In zh, this message translates to:
  /// **'AI 在读…'**
  String get companyAiReading;

  /// No description provided for @companyAiFilled.
  ///
  /// In zh, this message translates to:
  /// **'AI 填好了 {n} 行。请对一下数量再按「确认收货」。'**
  String companyAiFilled(int n);

  /// No description provided for @companyAiFilledUnmatched.
  ///
  /// In zh, this message translates to:
  /// **'AI 填好了 {n} 行；送货单上有 {m} 行对不到这张采购单，请自己看。'**
  String companyAiFilledUnmatched(int n, int m);

  /// No description provided for @companyAiNotConfigured.
  ///
  /// In zh, this message translates to:
  /// **'AI 还没设定，请自己点数量'**
  String get companyAiNotConfigured;

  /// No description provided for @companyAiFailed.
  ///
  /// In zh, this message translates to:
  /// **'AI 读不到，请自己点数量'**
  String get companyAiFailed;

  /// No description provided for @companyReceiveLines.
  ///
  /// In zh, this message translates to:
  /// **'这次到了几个'**
  String get companyReceiveLines;

  /// No description provided for @companyReceiveAll.
  ///
  /// In zh, this message translates to:
  /// **'全部到齐'**
  String get companyReceiveAll;

  /// No description provided for @companyReceiveDone.
  ///
  /// In zh, this message translates to:
  /// **'已经收完的'**
  String get companyReceiveDone;

  /// No description provided for @companyLineInfo.
  ///
  /// In zh, this message translates to:
  /// **'订 {qty} {unit} · 还差 {remaining}'**
  String companyLineInfo(int qty, String unit, int remaining);

  /// No description provided for @companyArrived.
  ///
  /// In zh, this message translates to:
  /// **'到了'**
  String get companyArrived;

  /// No description provided for @companyRecvRejected.
  ///
  /// In zh, this message translates to:
  /// **'其中拒收'**
  String get companyRecvRejected;

  /// No description provided for @companyRejectDamaged.
  ///
  /// In zh, this message translates to:
  /// **'坏了'**
  String get companyRejectDamaged;

  /// No description provided for @companyRejectWrongItem.
  ///
  /// In zh, this message translates to:
  /// **'送错货'**
  String get companyRejectWrongItem;

  /// No description provided for @companyRejectExpired.
  ///
  /// In zh, this message translates to:
  /// **'过期'**
  String get companyRejectExpired;

  /// No description provided for @companyRejectQuality.
  ///
  /// In zh, this message translates to:
  /// **'品质不对'**
  String get companyRejectQuality;

  /// No description provided for @companyRejectOther.
  ///
  /// In zh, this message translates to:
  /// **'其他'**
  String get companyRejectOther;

  /// No description provided for @companyRejectNeedReason.
  ///
  /// In zh, this message translates to:
  /// **'拒收的请选原因'**
  String get companyRejectNeedReason;

  /// No description provided for @companyLineAccepted.
  ///
  /// In zh, this message translates to:
  /// **'收 {n}'**
  String companyLineAccepted(int n);

  /// No description provided for @companyLineAcceptedRejected.
  ///
  /// In zh, this message translates to:
  /// **'收 {n}，拒收 {m}'**
  String companyLineAcceptedRejected(int n, int m);

  /// No description provided for @companyDoNo.
  ///
  /// In zh, this message translates to:
  /// **'送货单号码：{no}'**
  String companyDoNo(String no);

  /// No description provided for @companyConfirmReceipt.
  ///
  /// In zh, this message translates to:
  /// **'确认收货'**
  String get companyConfirmReceipt;

  /// No description provided for @companyReceivedPartly.
  ///
  /// In zh, this message translates to:
  /// **'收货单开好了，剩下的到了再收'**
  String get companyReceivedPartly;

  /// No description provided for @companyReceivedAll.
  ///
  /// In zh, this message translates to:
  /// **'全部收完了'**
  String get companyReceivedAll;

  /// No description provided for @companyErrOverReceipt.
  ///
  /// In zh, this message translates to:
  /// **'收的数量超过订的了'**
  String get companyErrOverReceipt;

  /// No description provided for @companyErrPoState.
  ///
  /// In zh, this message translates to:
  /// **'这张采购单的状态变了，请拉下来刷新'**
  String get companyErrPoState;

  /// No description provided for @companyErrNothingToInvoice.
  ///
  /// In zh, this message translates to:
  /// **'没有可以开发票的数量'**
  String get companyErrNothingToInvoice;

  /// No description provided for @companyErrDuplicateInvoiceNo.
  ///
  /// In zh, this message translates to:
  /// **'这个发票号码用过了'**
  String get companyErrDuplicateInvoiceNo;

  /// No description provided for @companyErrInvoiceState.
  ///
  /// In zh, this message translates to:
  /// **'这张发票的状态变了，请刷新'**
  String get companyErrInvoiceState;

  /// No description provided for @companyErrInvoiceNo.
  ///
  /// In zh, this message translates to:
  /// **'请先填发票号码'**
  String get companyErrInvoiceNo;

  /// No description provided for @companySellerProcurement.
  ///
  /// In zh, this message translates to:
  /// **'公司采购'**
  String get companySellerProcurement;

  /// No description provided for @companySellerProcurementHint.
  ///
  /// In zh, this message translates to:
  /// **'公司客户的发票、月结单、记账'**
  String get companySellerProcurementHint;

  /// No description provided for @companySellerToInvoice.
  ///
  /// In zh, this message translates to:
  /// **'要开发票（{n}）'**
  String companySellerToInvoice(int n);

  /// No description provided for @companySellerToInvoiceEmpty.
  ///
  /// In zh, this message translates to:
  /// **'没有要开发票的。公司收货以后会出现在这里。'**
  String get companySellerToInvoiceEmpty;

  /// No description provided for @companySellerCreditCount.
  ///
  /// In zh, this message translates to:
  /// **'{n} 个记账申请'**
  String companySellerCreditCount(int n);

  /// No description provided for @companySellerPaymentCount.
  ///
  /// In zh, this message translates to:
  /// **'{n} 笔付款等确认'**
  String companySellerPaymentCount(int n);

  /// No description provided for @companySellerStatementCount.
  ///
  /// In zh, this message translates to:
  /// **'{n} 张月结单'**
  String companySellerStatementCount(int n);

  /// No description provided for @companySellerUninvoicedHint.
  ///
  /// In zh, this message translates to:
  /// **'公司已经收货、还没开发票的货'**
  String get companySellerUninvoicedHint;

  /// No description provided for @companySellerInvoiceFromGrn.
  ///
  /// In zh, this message translates to:
  /// **'用收货数量开发票'**
  String get companySellerInvoiceFromGrn;

  /// No description provided for @companySellerInvoicePhoto.
  ///
  /// In zh, this message translates to:
  /// **'拍我的发票上传'**
  String get companySellerInvoicePhoto;

  /// No description provided for @companySellerCreditRequests.
  ///
  /// In zh, this message translates to:
  /// **'记账申请'**
  String get companySellerCreditRequests;

  /// No description provided for @companyCreditAsk.
  ///
  /// In zh, this message translates to:
  /// **'想要记账 {days} 天，额度 {limit}'**
  String companyCreditAsk(int days, String limit);

  /// No description provided for @companyCreditNoLimit.
  ///
  /// In zh, this message translates to:
  /// **'不限'**
  String get companyCreditNoLimit;

  /// No description provided for @companyCreditNow.
  ///
  /// In zh, this message translates to:
  /// **'现在：{terms}；已经欠 {amount}'**
  String companyCreditNow(String terms, String amount);

  /// No description provided for @companyCreditNowCod.
  ///
  /// In zh, this message translates to:
  /// **'现在：货到付款；已经欠 {amount}'**
  String companyCreditNowCod(String amount);

  /// No description provided for @companyCreditAgree.
  ///
  /// In zh, this message translates to:
  /// **'同意'**
  String get companyCreditAgree;

  /// No description provided for @companyCreditDecline.
  ///
  /// In zh, this message translates to:
  /// **'不同意'**
  String get companyCreditDecline;

  /// No description provided for @companyCreditAgreeTitle.
  ///
  /// In zh, this message translates to:
  /// **'同意让 {name} 记账？'**
  String companyCreditAgreeTitle(String name);

  /// No description provided for @companyCreditAgreeBody.
  ///
  /// In zh, this message translates to:
  /// **'记账 {days} 天，额度 {limit}。之后的采购单生效。平台不经手货款，收款是你和公司之间的事。'**
  String companyCreditAgreeBody(int days, String limit);

  /// No description provided for @companyCreditDeclineTitle.
  ///
  /// In zh, this message translates to:
  /// **'不同意 {name} 的申请？'**
  String companyCreditDeclineTitle(String name);

  /// No description provided for @companyCreditDeclineBody.
  ///
  /// In zh, this message translates to:
  /// **'照原来的条件。'**
  String get companyCreditDeclineBody;

  /// No description provided for @companyCreditAgreed.
  ///
  /// In zh, this message translates to:
  /// **'同意了，公司会收到通知'**
  String get companyCreditAgreed;

  /// No description provided for @companyCreditDeclined.
  ///
  /// In zh, this message translates to:
  /// **'已经回复不同意'**
  String get companyCreditDeclined;

  /// No description provided for @companySellerPayments.
  ///
  /// In zh, this message translates to:
  /// **'公司说付了，请确认'**
  String get companySellerPayments;

  /// No description provided for @companyPayInfo.
  ///
  /// In zh, this message translates to:
  /// **'{date} · 参考号 {reference}'**
  String companyPayInfo(String date, String reference);

  /// No description provided for @companyPayConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确认收到'**
  String get companyPayConfirm;

  /// No description provided for @companyPayNotReceived.
  ///
  /// In zh, this message translates to:
  /// **'没收到'**
  String get companyPayNotReceived;

  /// No description provided for @companyPayConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'确认收到 {amount}？'**
  String companyPayConfirmTitle(String amount);

  /// No description provided for @companyPayConfirmBody.
  ///
  /// In zh, this message translates to:
  /// **'{name} 付的款。请先看银行户口。确认后会从最早到期的发票扣。'**
  String companyPayConfirmBody(String name);

  /// No description provided for @companyPayConfirmedDone.
  ///
  /// In zh, this message translates to:
  /// **'确认了'**
  String get companyPayConfirmedDone;

  /// No description provided for @companyPayDisputeTitle.
  ///
  /// In zh, this message translates to:
  /// **'没收到这笔钱？'**
  String get companyPayDisputeTitle;

  /// No description provided for @companyPayDisputeHint.
  ///
  /// In zh, this message translates to:
  /// **'写一下，例如：户口还没看到'**
  String get companyPayDisputeHint;

  /// No description provided for @companyPayDisputedDone.
  ///
  /// In zh, this message translates to:
  /// **'已经告诉公司'**
  String get companyPayDisputedDone;

  /// No description provided for @companyPayRecorded.
  ///
  /// In zh, this message translates to:
  /// **'等确认'**
  String get companyPayRecorded;

  /// No description provided for @companyPayConfirmed.
  ///
  /// In zh, this message translates to:
  /// **'已确认收到'**
  String get companyPayConfirmed;

  /// No description provided for @companyPayDisputed.
  ///
  /// In zh, this message translates to:
  /// **'没收到'**
  String get companyPayDisputed;

  /// No description provided for @companySellerStatements.
  ///
  /// In zh, this message translates to:
  /// **'月结单'**
  String get companySellerStatements;

  /// No description provided for @companyStatementInvoices.
  ///
  /// In zh, this message translates to:
  /// **'{n} 张发票'**
  String companyStatementInvoices(int n);

  /// No description provided for @companyStatementTotal.
  ///
  /// In zh, this message translates to:
  /// **'总额'**
  String get companyStatementTotal;

  /// No description provided for @companyStatementPaid.
  ///
  /// In zh, this message translates to:
  /// **'已付'**
  String get companyStatementPaid;

  /// No description provided for @companyStatementDue.
  ///
  /// In zh, this message translates to:
  /// **'还欠'**
  String get companyStatementDue;

  /// No description provided for @companySellerInvoices.
  ///
  /// In zh, this message translates to:
  /// **'发票'**
  String get companySellerInvoices;

  /// No description provided for @companySellerInvoicesEmpty.
  ///
  /// In zh, this message translates to:
  /// **'还没有开过发票'**
  String get companySellerInvoicesEmpty;

  /// No description provided for @companySellerPaymentRecords.
  ///
  /// In zh, this message translates to:
  /// **'付款记录'**
  String get companySellerPaymentRecords;

  /// No description provided for @companySellerPaymentsEmpty.
  ///
  /// In zh, this message translates to:
  /// **'还没有付款记录'**
  String get companySellerPaymentsEmpty;

  /// No description provided for @companySellerNoMoney.
  ///
  /// In zh, this message translates to:
  /// **'平台不经手货款：付款是公司直接转给你的，这里只是记录。'**
  String get companySellerNoMoney;

  /// No description provided for @companyInvTitle.
  ///
  /// In zh, this message translates to:
  /// **'发票'**
  String get companyInvTitle;

  /// No description provided for @companyInvNoNumber.
  ///
  /// In zh, this message translates to:
  /// **'（还没有号码）'**
  String get companyInvNoNumber;

  /// No description provided for @companyInvDraft.
  ///
  /// In zh, this message translates to:
  /// **'草稿'**
  String get companyInvDraft;

  /// No description provided for @companyInvSubmitted.
  ///
  /// In zh, this message translates to:
  /// **'已送出'**
  String get companyInvSubmitted;

  /// No description provided for @companyInvMatched.
  ///
  /// In zh, this message translates to:
  /// **'对得上，等公司批准'**
  String get companyInvMatched;

  /// No description provided for @companyInvException.
  ///
  /// In zh, this message translates to:
  /// **'对不上，等公司看'**
  String get companyInvException;

  /// No description provided for @companyInvApproved.
  ///
  /// In zh, this message translates to:
  /// **'公司批准了'**
  String get companyInvApproved;

  /// No description provided for @companyInvDisputed.
  ///
  /// In zh, this message translates to:
  /// **'公司有疑问'**
  String get companyInvDisputed;

  /// No description provided for @companyInvPaid.
  ///
  /// In zh, this message translates to:
  /// **'已付清'**
  String get companyInvPaid;

  /// No description provided for @companyInvVoid.
  ///
  /// In zh, this message translates to:
  /// **'作废'**
  String get companyInvVoid;

  /// No description provided for @companyMatchOk.
  ///
  /// In zh, this message translates to:
  /// **'对得上'**
  String get companyMatchOk;

  /// No description provided for @companyMatchPrice.
  ///
  /// In zh, this message translates to:
  /// **'单价比采购单高'**
  String get companyMatchPrice;

  /// No description provided for @companyMatchQty.
  ///
  /// In zh, this message translates to:
  /// **'数量多过公司收的'**
  String get companyMatchQty;

  /// No description provided for @companyMatchNotReceived.
  ///
  /// In zh, this message translates to:
  /// **'公司还没收货'**
  String get companyMatchNotReceived;

  /// No description provided for @companyMatchNotOrdered.
  ///
  /// In zh, this message translates to:
  /// **'采购单没有这一样'**
  String get companyMatchNotOrdered;

  /// No description provided for @companyInvDraftHint.
  ///
  /// In zh, this message translates to:
  /// **'看一下对不对，改成你自己的发票号码，再按「送出发票」。'**
  String get companyInvDraftHint;

  /// No description provided for @companyInvExceptionHint.
  ///
  /// In zh, this message translates to:
  /// **'跟采购单或公司收货的数量不一样。公司的财务会看；要改的话请作废后重开。'**
  String get companyInvExceptionHint;

  /// No description provided for @companyInvDisputeHint.
  ///
  /// In zh, this message translates to:
  /// **'公司的疑问：{reason}。请作废后重开。'**
  String companyInvDisputeHint(String reason);

  /// No description provided for @companyInvChangeNo.
  ///
  /// In zh, this message translates to:
  /// **'改号码'**
  String get companyInvChangeNo;

  /// No description provided for @companyInvNoTitle.
  ///
  /// In zh, this message translates to:
  /// **'发票号码'**
  String get companyInvNoTitle;

  /// No description provided for @companyInvNoHint.
  ///
  /// In zh, this message translates to:
  /// **'你自己的发票号码'**
  String get companyInvNoHint;

  /// No description provided for @companyInvLines.
  ///
  /// In zh, this message translates to:
  /// **'发票内容'**
  String get companyInvLines;

  /// No description provided for @companyInvLineQty.
  ///
  /// In zh, this message translates to:
  /// **'{qty} × {price}'**
  String companyInvLineQty(int qty, String price);

  /// No description provided for @companyInvGoods.
  ///
  /// In zh, this message translates to:
  /// **'货价'**
  String get companyInvGoods;

  /// No description provided for @companyInvShipping.
  ///
  /// In zh, this message translates to:
  /// **'运费'**
  String get companyInvShipping;

  /// No description provided for @companyInvTax.
  ///
  /// In zh, this message translates to:
  /// **'税'**
  String get companyInvTax;

  /// No description provided for @companyInvTotal.
  ///
  /// In zh, this message translates to:
  /// **'总额'**
  String get companyInvTotal;

  /// No description provided for @companyInvDate.
  ///
  /// In zh, this message translates to:
  /// **'发票日期'**
  String get companyInvDate;

  /// No description provided for @companyInvDue.
  ///
  /// In zh, this message translates to:
  /// **'到期日'**
  String get companyInvDue;

  /// No description provided for @companyInvDueOn.
  ///
  /// In zh, this message translates to:
  /// **'{date} 到期'**
  String companyInvDueOn(String date);

  /// No description provided for @companyInvPaidAmount.
  ///
  /// In zh, this message translates to:
  /// **'已付'**
  String get companyInvPaidAmount;

  /// No description provided for @companyInvSubmit.
  ///
  /// In zh, this message translates to:
  /// **'送出发票'**
  String get companyInvSubmit;

  /// No description provided for @companyInvSubmittedDone.
  ///
  /// In zh, this message translates to:
  /// **'发票送出了'**
  String get companyInvSubmittedDone;

  /// No description provided for @companyInvVoidTitle.
  ///
  /// In zh, this message translates to:
  /// **'作废这张发票？'**
  String get companyInvVoidTitle;

  /// No description provided for @companyInvVoidHint.
  ///
  /// In zh, this message translates to:
  /// **'原因，例如：数量开错了'**
  String get companyInvVoidHint;

  /// No description provided for @companyInvVoided.
  ///
  /// In zh, this message translates to:
  /// **'发票作废了'**
  String get companyInvVoided;

  /// No description provided for @companyInvTerms.
  ///
  /// In zh, this message translates to:
  /// **'付款条件'**
  String get companyInvTerms;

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
  /// **'有结果了'**
  String get rfqStAwarded;

  /// No description provided for @rfqStCancelled.
  ///
  /// In zh, this message translates to:
  /// **'已取消'**
  String get rfqStCancelled;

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

  /// No description provided for @rfqSellerTile.
  ///
  /// In zh, this message translates to:
  /// **'询价（{n}）'**
  String rfqSellerTile(int n);

  /// No description provided for @rfqSellerTileCounters.
  ///
  /// In zh, this message translates to:
  /// **'有 {n} 份还价等您回'**
  String rfqSellerTileCounters(int n);

  /// No description provided for @rfqSellerTileHint.
  ///
  /// In zh, this message translates to:
  /// **'公司请您报价，按进去填价钱'**
  String get rfqSellerTileHint;

  /// No description provided for @rfqSellerTileNone.
  ///
  /// In zh, this message translates to:
  /// **'没有要处理的，按进去看报过的'**
  String get rfqSellerTileNone;

  /// No description provided for @rfqSellerTitle.
  ///
  /// In zh, this message translates to:
  /// **'询价'**
  String get rfqSellerTitle;

  /// No description provided for @rfqTabOpen.
  ///
  /// In zh, this message translates to:
  /// **'要处理'**
  String get rfqTabOpen;

  /// No description provided for @rfqTabSubmitted.
  ///
  /// In zh, this message translates to:
  /// **'已报价'**
  String get rfqTabSubmitted;

  /// No description provided for @rfqTabClosed.
  ///
  /// In zh, this message translates to:
  /// **'结束'**
  String get rfqTabClosed;

  /// No description provided for @rfqSellerEmptyOpen.
  ///
  /// In zh, this message translates to:
  /// **'没有要报价的询价'**
  String get rfqSellerEmptyOpen;

  /// No description provided for @rfqSellerEmptySubmitted.
  ///
  /// In zh, this message translates to:
  /// **'没有等结果的报价'**
  String get rfqSellerEmptySubmitted;

  /// No description provided for @rfqSellerEmptyClosed.
  ///
  /// In zh, this message translates to:
  /// **'还没有结束的询价'**
  String get rfqSellerEmptyClosed;

  /// No description provided for @rfqStartsAt.
  ///
  /// In zh, this message translates to:
  /// **'{time} 开始'**
  String rfqStartsAt(String time);

  /// No description provided for @rfqClosesAt.
  ///
  /// In zh, this message translates to:
  /// **'{time} 截止'**
  String rfqClosesAt(String time);

  /// No description provided for @rfqClosedAt.
  ///
  /// In zh, this message translates to:
  /// **'{time} 截止了'**
  String rfqClosedAt(String time);

  /// No description provided for @rfqLineCount.
  ///
  /// In zh, this message translates to:
  /// **'{n} 样货'**
  String rfqLineCount(int n);

  /// No description provided for @rfqCounterWaiting.
  ///
  /// In zh, this message translates to:
  /// **'还价等您回'**
  String get rfqCounterWaiting;

  /// No description provided for @rfqMyRankShort.
  ///
  /// In zh, this message translates to:
  /// **'第 {n} 名'**
  String rfqMyRankShort(int n);

  /// No description provided for @rfqHasDraft.
  ///
  /// In zh, this message translates to:
  /// **'草稿没送出'**
  String get rfqHasDraft;

  /// No description provided for @rfqWon.
  ///
  /// In zh, this message translates to:
  /// **'中标'**
  String get rfqWon;

  /// No description provided for @rfqLost.
  ///
  /// In zh, this message translates to:
  /// **'没中'**
  String get rfqLost;

  /// No description provided for @rfqDeliverTo.
  ///
  /// In zh, this message translates to:
  /// **'送到 {area}'**
  String rfqDeliverTo(String area);

  /// No description provided for @rfqYouDeclined.
  ///
  /// In zh, this message translates to:
  /// **'您说了这张不报价。'**
  String get rfqYouDeclined;

  /// No description provided for @rfqClosesIn.
  ///
  /// In zh, this message translates to:
  /// **'离截止还有'**
  String get rfqClosesIn;

  /// No description provided for @rfqSealedSellerHint.
  ///
  /// In zh, this message translates to:
  /// **'密封报价：截止之前公司看不到任何一家的价钱，截止前可以改。'**
  String get rfqSealedSellerHint;

  /// No description provided for @rfqNeededBy.
  ///
  /// In zh, this message translates to:
  /// **'{date} 要用'**
  String rfqNeededBy(String date);

  /// No description provided for @rfqCreditWanted.
  ///
  /// In zh, this message translates to:
  /// **'公司想记账 {n} 天'**
  String rfqCreditWanted(int n);

  /// No description provided for @rfqYourPrices.
  ///
  /// In zh, this message translates to:
  /// **'填您的价钱'**
  String get rfqYourPrices;

  /// No description provided for @rfqItems.
  ///
  /// In zh, this message translates to:
  /// **'要的货'**
  String get rfqItems;

  /// No description provided for @rfqAiCheck.
  ///
  /// In zh, this message translates to:
  /// **'AI 先帮您填好了，请每一行核对一下再送出。'**
  String get rfqAiCheck;

  /// No description provided for @rfqShippingFee.
  ///
  /// In zh, this message translates to:
  /// **'运费'**
  String get rfqShippingFee;

  /// No description provided for @rfqLeadDays.
  ///
  /// In zh, this message translates to:
  /// **'几天送到'**
  String get rfqLeadDays;

  /// No description provided for @rfqGoods.
  ///
  /// In zh, this message translates to:
  /// **'货价'**
  String get rfqGoods;

  /// No description provided for @rfqYourTotal.
  ///
  /// In zh, this message translates to:
  /// **'您的总价'**
  String get rfqYourTotal;

  /// No description provided for @rfqHistory.
  ///
  /// In zh, this message translates to:
  /// **'报过的价'**
  String get rfqHistory;

  /// No description provided for @rfqRevision.
  ///
  /// In zh, this message translates to:
  /// **'第 {n} 次'**
  String rfqRevision(int n);

  /// No description provided for @rfqViaCounter.
  ///
  /// In zh, this message translates to:
  /// **'接受还价'**
  String get rfqViaCounter;

  /// No description provided for @rfqWanted.
  ///
  /// In zh, this message translates to:
  /// **'要 {qty}'**
  String rfqWanted(String qty);

  /// No description provided for @rfqPricePer.
  ///
  /// In zh, this message translates to:
  /// **'每{unit}的价钱'**
  String rfqPricePer(String unit);

  /// No description provided for @rfqLineTotal.
  ///
  /// In zh, this message translates to:
  /// **'这一行 {total}'**
  String rfqLineTotal(String total);

  /// No description provided for @rfqNoSupply.
  ///
  /// In zh, this message translates to:
  /// **'没有这样货'**
  String get rfqNoSupply;

  /// No description provided for @rfqPriceEach.
  ///
  /// In zh, this message translates to:
  /// **'{price} / {unit}'**
  String rfqPriceEach(String price, String unit);

  /// No description provided for @rfqUpload.
  ///
  /// In zh, this message translates to:
  /// **'上传报价单'**
  String get rfqUpload;

  /// No description provided for @rfqSubmit.
  ///
  /// In zh, this message translates to:
  /// **'送出报价'**
  String get rfqSubmit;

  /// No description provided for @rfqSubmitAgain.
  ///
  /// In zh, this message translates to:
  /// **'送出新的报价'**
  String get rfqSubmitAgain;

  /// No description provided for @rfqBidSent.
  ///
  /// In zh, this message translates to:
  /// **'报价送出了'**
  String get rfqBidSent;

  /// No description provided for @rfqUploadTitle.
  ///
  /// In zh, this message translates to:
  /// **'上传报价单'**
  String get rfqUploadTitle;

  /// No description provided for @rfqUploadHint.
  ///
  /// In zh, this message translates to:
  /// **'照片、PDF、Excel 都可以。AI 会先把价钱填进表格，您看过才送出。'**
  String get rfqUploadHint;

  /// No description provided for @rfqUploadCamera.
  ///
  /// In zh, this message translates to:
  /// **'拍照'**
  String get rfqUploadCamera;

  /// No description provided for @rfqUploadGallery.
  ///
  /// In zh, this message translates to:
  /// **'从相册选'**
  String get rfqUploadGallery;

  /// No description provided for @rfqUploadFile.
  ///
  /// In zh, this message translates to:
  /// **'选文件（PDF / Excel）'**
  String get rfqUploadFile;

  /// No description provided for @rfqAiDone.
  ///
  /// In zh, this message translates to:
  /// **'AI 填好了，请核对'**
  String get rfqAiDone;

  /// No description provided for @rfqAiNotConfigured.
  ///
  /// In zh, this message translates to:
  /// **'AI 读报价单还没开通，请自己填价钱'**
  String get rfqAiNotConfigured;

  /// No description provided for @rfqAiFailed.
  ///
  /// In zh, this message translates to:
  /// **'这次读不出来，请自己填价钱或再试一次'**
  String get rfqAiFailed;

  /// No description provided for @rfqAiBadFile.
  ///
  /// In zh, this message translates to:
  /// **'这个档案读不了（只收照片、PDF、Excel，10 MB 以内）'**
  String get rfqAiBadFile;

  /// No description provided for @rfqWithdrawTitle.
  ///
  /// In zh, this message translates to:
  /// **'撤回报价？'**
  String get rfqWithdrawTitle;

  /// No description provided for @rfqWithdrawBody.
  ///
  /// In zh, this message translates to:
  /// **'撤回之后公司就看不到您的报价了。截止之前可以再报。'**
  String get rfqWithdrawBody;

  /// No description provided for @rfqWithdraw.
  ///
  /// In zh, this message translates to:
  /// **'撤回报价'**
  String get rfqWithdraw;

  /// No description provided for @rfqWithdrawn.
  ///
  /// In zh, this message translates to:
  /// **'报价撤回了'**
  String get rfqWithdrawn;

  /// No description provided for @rfqDeclineTitle.
  ///
  /// In zh, this message translates to:
  /// **'这张不报价？'**
  String get rfqDeclineTitle;

  /// No description provided for @rfqDeclineBody.
  ///
  /// In zh, this message translates to:
  /// **'公司会知道您这次不报。'**
  String get rfqDeclineBody;

  /// No description provided for @rfqDecline.
  ///
  /// In zh, this message translates to:
  /// **'不报价'**
  String get rfqDecline;

  /// No description provided for @rfqDeclined.
  ///
  /// In zh, this message translates to:
  /// **'记下了：这张不报价'**
  String get rfqDeclined;

  /// No description provided for @rfqCounterTitle.
  ///
  /// In zh, this message translates to:
  /// **'公司还价了'**
  String get rfqCounterTitle;

  /// No description provided for @rfqCounterNewTotal.
  ///
  /// In zh, this message translates to:
  /// **'接受的话总价是'**
  String get rfqCounterNewTotal;

  /// No description provided for @rfqCounterExpires.
  ///
  /// In zh, this message translates to:
  /// **'还可以回的时间'**
  String get rfqCounterExpires;

  /// No description provided for @rfqCounterAccept.
  ///
  /// In zh, this message translates to:
  /// **'接受'**
  String get rfqCounterAccept;

  /// No description provided for @rfqCounterReject.
  ///
  /// In zh, this message translates to:
  /// **'不接受'**
  String get rfqCounterReject;

  /// No description provided for @rfqCounterAcceptTitle.
  ///
  /// In zh, this message translates to:
  /// **'接受还价？'**
  String get rfqCounterAcceptTitle;

  /// No description provided for @rfqCounterAcceptBody.
  ///
  /// In zh, this message translates to:
  /// **'您的报价会改成总价 {total}。'**
  String rfqCounterAcceptBody(String total);

  /// No description provided for @rfqCounterAccepted.
  ///
  /// In zh, this message translates to:
  /// **'接受了，报价已经更新'**
  String get rfqCounterAccepted;

  /// No description provided for @rfqCounterRejectTitle.
  ///
  /// In zh, this message translates to:
  /// **'不接受还价'**
  String get rfqCounterRejectTitle;

  /// No description provided for @rfqCounterRejectHint.
  ///
  /// In zh, this message translates to:
  /// **'原因，例如：已经是底价了'**
  String get rfqCounterRejectHint;

  /// No description provided for @rfqCounterRejected.
  ///
  /// In zh, this message translates to:
  /// **'已回复不接受，原来的报价照旧'**
  String get rfqCounterRejected;

  /// No description provided for @rfqCounterSentTag.
  ///
  /// In zh, this message translates to:
  /// **'还价等回复'**
  String get rfqCounterSentTag;

  /// No description provided for @rfqAuctionStartsIn.
  ///
  /// In zh, this message translates to:
  /// **'离竞价开始还有'**
  String get rfqAuctionStartsIn;

  /// No description provided for @rfqAuctionEndsIn.
  ///
  /// In zh, this message translates to:
  /// **'离竞价结束还有'**
  String get rfqAuctionEndsIn;

  /// No description provided for @rfqAuctionEnded.
  ///
  /// In zh, this message translates to:
  /// **'竞价结束了，等公司选'**
  String get rfqAuctionEnded;

  /// No description provided for @rfqMyRank.
  ///
  /// In zh, this message translates to:
  /// **'我的名次'**
  String get rfqMyRank;

  /// No description provided for @rfqNoBidYet.
  ///
  /// In zh, this message translates to:
  /// **'还没出价'**
  String get rfqNoBidYet;

  /// No description provided for @rfqBestNow.
  ///
  /// In zh, this message translates to:
  /// **'现在最低总价'**
  String get rfqBestNow;

  /// No description provided for @rfqMyBid.
  ///
  /// In zh, this message translates to:
  /// **'我的出价'**
  String get rfqMyBid;

  /// No description provided for @rfqNextMax.
  ///
  /// In zh, this message translates to:
  /// **'下一次最多可以出 {amount}'**
  String rfqNextMax(String amount);

  /// No description provided for @rfqRuleDrop.
  ///
  /// In zh, this message translates to:
  /// **'每次至少降 {pct}%。'**
  String rfqRuleDrop(String pct);

  /// No description provided for @rfqRuleBeatBest.
  ///
  /// In zh, this message translates to:
  /// **'还要比现在最低的低。'**
  String get rfqRuleBeatBest;

  /// No description provided for @rfqRuleExtend.
  ///
  /// In zh, this message translates to:
  /// **'最后 {n} 分钟有人出价会延长 {n} 分钟。'**
  String rfqRuleExtend(int n);

  /// No description provided for @rfqBidFirst.
  ///
  /// In zh, this message translates to:
  /// **'出价'**
  String get rfqBidFirst;

  /// No description provided for @rfqBidLower.
  ///
  /// In zh, this message translates to:
  /// **'出更低的价'**
  String get rfqBidLower;

  /// No description provided for @rfqBidConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'出价 {total}？'**
  String rfqBidConfirmTitle(String total);

  /// No description provided for @rfqBidConfirmBody.
  ///
  /// In zh, this message translates to:
  /// **'出了价就不能撤回，只能再出更低的。'**
  String get rfqBidConfirmBody;

  /// No description provided for @rfqBidPlaced.
  ///
  /// In zh, this message translates to:
  /// **'出价了'**
  String get rfqBidPlaced;

  /// No description provided for @rfqBidPlacedRank.
  ///
  /// In zh, this message translates to:
  /// **'出价了，现在第 {n} 名'**
  String rfqBidPlacedRank(int n);

  /// No description provided for @rfqBidExtended.
  ///
  /// In zh, this message translates to:
  /// **'结束时间延长了。'**
  String get rfqBidExtended;

  /// No description provided for @rfqErrTooHigh.
  ///
  /// In zh, this message translates to:
  /// **'价钱要再低一点：最多 {amount}'**
  String rfqErrTooHigh(String amount);

  /// No description provided for @rfqErrNotLowest.
  ///
  /// In zh, this message translates to:
  /// **'要比现在最低的总价还低才可以'**
  String get rfqErrNotLowest;

  /// No description provided for @rfqErrIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'还有行没填价钱（没有的货请按「没有这样货」）'**
  String get rfqErrIncomplete;

  /// No description provided for @rfqErrAuctionLines.
  ///
  /// In zh, this message translates to:
  /// **'竞价每一行都要填价钱'**
  String get rfqErrAuctionLines;

  /// No description provided for @rfqErrNotLive.
  ///
  /// In zh, this message translates to:
  /// **'竞价不在进行中'**
  String get rfqErrNotLive;

  /// No description provided for @rfqErrClosed.
  ///
  /// In zh, this message translates to:
  /// **'这张询价已经截止了'**
  String get rfqErrClosed;

  /// No description provided for @rfqErrCounter.
  ///
  /// In zh, this message translates to:
  /// **'这份还价已经不能回了'**
  String get rfqErrCounter;

  /// No description provided for @rfqResultWon.
  ///
  /// In zh, this message translates to:
  /// **'您中标了！采购单 {po} 已经在您的订单里。'**
  String rfqResultWon(String po);

  /// No description provided for @rfqResultWonLines.
  ///
  /// In zh, this message translates to:
  /// **'您中了第 {lines} 行。采购单 {po} 已经在您的订单里。'**
  String rfqResultWonLines(String lines, String po);

  /// No description provided for @rfqResultLost.
  ///
  /// In zh, this message translates to:
  /// **'这次公司选了别家。谢谢您的报价。'**
  String get rfqResultLost;

  /// No description provided for @rfqResultCancelled.
  ///
  /// In zh, this message translates to:
  /// **'公司取消了这张询价。'**
  String get rfqResultCancelled;

  /// No description provided for @rfqOpenOrder.
  ///
  /// In zh, this message translates to:
  /// **'看订单'**
  String get rfqOpenOrder;

  /// No description provided for @rfqCompanyTile.
  ///
  /// In zh, this message translates to:
  /// **'询价（{n}）'**
  String rfqCompanyTile(int n);

  /// No description provided for @rfqCompanyTileToAward.
  ///
  /// In zh, this message translates to:
  /// **'{n} 张截止了，等选中标'**
  String rfqCompanyTileToAward(int n);

  /// No description provided for @rfqCompanyTileHint.
  ///
  /// In zh, this message translates to:
  /// **'看报价的进度和结果'**
  String get rfqCompanyTileHint;

  /// No description provided for @rfqCompanyTitle.
  ///
  /// In zh, this message translates to:
  /// **'询价'**
  String get rfqCompanyTitle;

  /// No description provided for @rfqCompanyWebHint.
  ///
  /// In zh, this message translates to:
  /// **'这里看进度和结果。开询价、比较报价、选中标请用电脑的公司采购网页。'**
  String get rfqCompanyWebHint;

  /// No description provided for @rfqCompanyEmpty.
  ///
  /// In zh, this message translates to:
  /// **'还没有询价'**
  String get rfqCompanyEmpty;

  /// No description provided for @rfqQuotesOf.
  ///
  /// In zh, this message translates to:
  /// **'{n} / {m} 家报了价'**
  String rfqQuotesOf(int n, int m);

  /// No description provided for @rfqAwardPending.
  ///
  /// In zh, this message translates to:
  /// **'中标等审批'**
  String get rfqAwardPending;

  /// No description provided for @rfqAwardApproved.
  ///
  /// In zh, this message translates to:
  /// **'已选中标：{names}，共 {total}。'**
  String rfqAwardApproved(String names, String total);

  /// No description provided for @rfqAwardRejected.
  ///
  /// In zh, this message translates to:
  /// **'中标申请单 {pr} 没有批准，要重新选。'**
  String rfqAwardRejected(String pr);

  /// No description provided for @rfqAwardWaiting.
  ///
  /// In zh, this message translates to:
  /// **'中标申请单 {pr}（{total}）在等审批。'**
  String rfqAwardWaiting(String pr, String total);

  /// No description provided for @rfqOpenRequisition.
  ///
  /// In zh, this message translates to:
  /// **'去审批'**
  String get rfqOpenRequisition;

  /// No description provided for @rfqInvited.
  ///
  /// In zh, this message translates to:
  /// **'邀请了几家'**
  String get rfqInvited;

  /// No description provided for @rfqQuoted.
  ///
  /// In zh, this message translates to:
  /// **'报了价'**
  String get rfqQuoted;

  /// No description provided for @rfqDeclinedCount.
  ///
  /// In zh, this message translates to:
  /// **'说不报'**
  String get rfqDeclinedCount;

  /// No description provided for @rfqClosedOn.
  ///
  /// In zh, this message translates to:
  /// **'截止时间'**
  String get rfqClosedOn;

  /// No description provided for @rfqNeededByLabel.
  ///
  /// In zh, this message translates to:
  /// **'哪天要用'**
  String get rfqNeededByLabel;

  /// No description provided for @rfqSealedCompanyHint.
  ///
  /// In zh, this message translates to:
  /// **'密封报价：截止之前看不到价钱。'**
  String get rfqSealedCompanyHint;

  /// No description provided for @rfqPricesAdminOnly.
  ///
  /// In zh, this message translates to:
  /// **'价钱只有公司管理员和财务看得到。'**
  String get rfqPricesAdminOnly;

  /// No description provided for @rfqAwardedTo.
  ///
  /// In zh, this message translates to:
  /// **'给 {name}'**
  String rfqAwardedTo(String name);

  /// No description provided for @rfqSuppliers.
  ///
  /// In zh, this message translates to:
  /// **'批发商'**
  String get rfqSuppliers;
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
