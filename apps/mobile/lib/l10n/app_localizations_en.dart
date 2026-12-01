// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class L10nEn extends L10n {
  L10nEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'JB Wholesale';

  @override
  String get retry => 'Try again';

  @override
  String get cancel => 'Cancel';

  @override
  String get ok => 'OK';

  @override
  String get save => 'Save';

  @override
  String get next => 'Next';

  @override
  String get back => 'Back';

  @override
  String get optional => 'Optional';

  @override
  String get errNetwork => 'No internet connection. Please check and try again.';

  @override
  String get errUnknown => 'Something went wrong. Please try again.';

  @override
  String get errAuth => 'The code is wrong or has expired. Please try again.';

  @override
  String get errNotAllowed => 'You are not allowed to do this.';

  @override
  String get errPriceChanged => 'A wholesaler just changed a price. Please check the total again.';

  @override
  String get errCartHasProblems => 'Your cart has problems. Please fix the parts in red first.';

  @override
  String get errCartEmpty => 'Your cart is empty.';

  @override
  String get errUnlockCooldown => 'You can\'t swap your chosen wholesalers yet.';

  @override
  String get errTooManyWholesalers => 'You chose too many wholesalers for the free plan.';

  @override
  String get errWholesalerNotAvailable => 'This wholesaler doesn\'t deliver to your area now.';

  @override
  String get errInvalidTransition => 'This order has changed. Please refresh.';

  @override
  String get errOrderNotDelivered => 'You can rate the order after it\'s delivered.';

  @override
  String get errNoPreviousOrder => 'You haven\'t ordered before.';

  @override
  String get languagePageTitle => '请选择语言 · Choose language · Pilih bahasa';

  @override
  String get loginTitle => 'Log in with your phone number';

  @override
  String get loginSubtitle => 'We will send a code to your phone';

  @override
  String get phoneLabel => 'Phone number';

  @override
  String get phoneInvalid => 'That doesn\'t look like a mobile number. Please check again.';

  @override
  String get sendCode => 'Send code';

  @override
  String get otpTitle => 'Enter the code';

  @override
  String otpSentTo(String phone) {
    return 'We sent a code to $phone';
  }

  @override
  String get otpLogin => 'Log in';

  @override
  String get otpResend => 'Send again';

  @override
  String otpResendIn(int seconds) {
    return 'Send again in ${seconds}s';
  }

  @override
  String get changePhone => 'Change number';

  @override
  String get registerTitle => 'Set up your shop';

  @override
  String get shopNameQuestion => 'What is your shop called?';

  @override
  String get shopNameHint => 'e.g. Ah Ming Kopitiam';

  @override
  String get shopTypeQuestion => 'What kind of shop is it?';

  @override
  String get shopTypeRestaurant => 'Restaurant';

  @override
  String get shopTypeDrinkStall => 'Drinks stall';

  @override
  String get shopTypeGrocery => 'Grocery';

  @override
  String get shopTypeOther => 'Other';

  @override
  String get zoneQuestion => 'Which area is your shop in?';

  @override
  String get addressQuestion => 'Shop address (for delivery)';

  @override
  String get addressHint => 'e.g. 12, Jalan Molek 1/2, Taman Molek';

  @override
  String get registerFinish => 'Start';

  @override
  String get homeReorder => 'Same as last time';

  @override
  String homeReorderLast(String date, String total) {
    return 'Last time: $date, $total';
  }

  @override
  String get homeShop => 'Shop';

  @override
  String get homeOrders => 'My orders';

  @override
  String homeActiveOrders(int count) {
    return '$count in progress';
  }

  @override
  String homeCart(int count) {
    return 'Cart ($count items)';
  }

  @override
  String trialBanner(int days) {
    return '$days days of free trial left. You can see all prices.';
  }

  @override
  String freeBanner(int count) {
    return 'Free plan: choose $count wholesalers to see their prices';
  }

  @override
  String get chooseWholesalers => 'Choose wholesalers';

  @override
  String get settings => 'Settings';

  @override
  String get browseTitle => 'Shop';

  @override
  String get browseByProduct => 'By product';

  @override
  String get browseByWholesaler => 'By wholesaler';

  @override
  String get searchHint => 'Search, e.g. cup';

  @override
  String get noResults => 'Nothing found';

  @override
  String categoryItemCount(int count) {
    return '$count items';
  }

  @override
  String sellerCount(int count) {
    return '$count sellers';
  }

  @override
  String cheapestPerUnit(String sen) {
    return 'From $sen sen each';
  }

  @override
  String get compareTitle => 'Compare prices';

  @override
  String perUnit(String sen) {
    return '$sen sen each';
  }

  @override
  String pricePerSellUnit(String price, String unit) {
    return '$price / $unit';
  }

  @override
  String packQty(String unit, int qty) {
    return '$qty pcs per $unit';
  }

  @override
  String get priceLocked => 'Price hidden';

  @override
  String rating(String avg, int count) {
    return '$avg ($count reviews)';
  }

  @override
  String get noRatings => 'No reviews yet';

  @override
  String leadTime(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Arrives in $days days',
      one: 'Arrives tomorrow',
      zero: 'Arrives today',
    );
    return '$_temp0';
  }

  @override
  String minOrderQty(int qty, String unit) {
    return 'Min $qty $unit';
  }

  @override
  String shippingFee(String fee) {
    return 'Delivery $fee';
  }

  @override
  String freeShippingOver(String amount) {
    return 'Free delivery over $amount';
  }

  @override
  String minOrderAmount(String amount) {
    return 'Min order $amount';
  }

  @override
  String get outOfStock => 'Out of stock';

  @override
  String get lowStock => 'Low stock';

  @override
  String get founding => 'Founding member';

  @override
  String get addToCart => 'Add to cart';

  @override
  String inCart(int qty) {
    return '$qty in cart';
  }

  @override
  String get updateCart => 'Update cart';

  @override
  String get removeFromCart => 'Remove';

  @override
  String get addedToCart => 'Added to cart';

  @override
  String get lockedHint => 'On the free plan you only see prices from the wholesalers you chose';

  @override
  String get chooseThisWholesaler => 'Add this wholesaler to my free list';

  @override
  String get freeSlotsFull => 'Your free list is full. Go to \"Choose wholesalers\" to swap.';

  @override
  String get unitCarton => 'carton';

  @override
  String get unitPack => 'pack';

  @override
  String get unitBag => 'bag';

  @override
  String get unitRoll => 'roll';

  @override
  String get unitBundle => 'bundle';

  @override
  String get unitBox => 'box';

  @override
  String get unitPiece => 'piece';

  @override
  String get unitDozen => 'dozen';

  @override
  String get unitKg => 'kg';

  @override
  String productCount(int count) {
    return '$count products';
  }

  @override
  String deliveryDays(String days) {
    return 'Delivers: $days';
  }

  @override
  String get weekdayShort1 => 'Mon';

  @override
  String get weekdayShort2 => 'Tue';

  @override
  String get weekdayShort3 => 'Wed';

  @override
  String get weekdayShort4 => 'Thu';

  @override
  String get weekdayShort5 => 'Fri';

  @override
  String get weekdayShort6 => 'Sat';

  @override
  String get weekdayShort7 => 'Sun';

  @override
  String get paymentCod => 'Cash on delivery';

  @override
  String get paymentTransfer => 'Bank transfer';

  @override
  String get paymentCredit => 'Monthly credit';

  @override
  String get cartTitle => 'Cart';

  @override
  String get cartEmpty => 'Your cart is empty';

  @override
  String get goodsSubtotal => 'Goods';

  @override
  String get shipping => 'Delivery';

  @override
  String get freeShipping => 'Free';

  @override
  String get total => 'Total';

  @override
  String shortOfFreeShipping(String amount) {
    return 'Add $amount more for free delivery';
  }

  @override
  String shortOfMinOrder(String amount) {
    return '$amount more to reach the minimum order';
  }

  @override
  String expectedDelivery(String date) {
    return 'Arrives $date';
  }

  @override
  String get problemProductUnavailable => 'This item is no longer sold. Please remove it.';

  @override
  String get problemNotDelivering => 'This wholesaler doesn\'t deliver to your area now';

  @override
  String get problemWholesalerLocked =>
      'You can\'t see this wholesaler\'s prices on the free plan, so you can\'t order';

  @override
  String get problemOutOfStock => 'Out of stock. Please remove it.';

  @override
  String problemBelowMinQty(int qty) {
    return 'Minimum $qty';
  }

  @override
  String get goToConfirm => 'Next: review order';

  @override
  String get fixProblemsFirst => 'Please fix the problems in red first';

  @override
  String get confirmTitle => 'Review order';

  @override
  String ordersWillSplit(int count) {
    return 'This becomes $count orders. Each wholesaler delivers on their own.';
  }

  @override
  String get noteLabel => 'Note';

  @override
  String placeOrder(String total) {
    return 'Place order $total';
  }

  @override
  String get priceChangedTitle => 'Prices changed';

  @override
  String get reorderPriceChanges => 'These items changed price:';

  @override
  String get reorderSkipped => 'These items are no longer available and were removed:';

  @override
  String priceChangeLine(String name, String oldPrice, String newPrice) {
    return '$name: $oldPrice → $newPrice';
  }

  @override
  String get orderPlacedTitle => 'Order placed!';

  @override
  String get orderPlacedBody => 'We\'ll let you know when the wholesaler confirms';

  @override
  String get viewOrders => 'See my orders';

  @override
  String get backHome => 'Back to home';

  @override
  String get ordersTitle => 'My orders';

  @override
  String get noOrders => 'No orders yet';

  @override
  String get statusPending => 'Waiting';

  @override
  String get statusConfirmed => 'Confirmed';

  @override
  String get statusOutOfStock => 'Out of stock';

  @override
  String get statusDelivering => 'On the way';

  @override
  String get statusDelivered => 'Delivered';

  @override
  String get statusCancelled => 'Cancelled';

  @override
  String itemCount(int count) {
    return '$count items';
  }

  @override
  String outOfStockCount(int count) {
    return '$count out of stock';
  }

  @override
  String orderTitle(String orderNo) {
    return 'Order $orderNo';
  }

  @override
  String orderedAt(String date) {
    return 'Ordered: $date';
  }

  @override
  String get callWholesaler => 'Call wholesaler';

  @override
  String get markReceived => 'I got it';

  @override
  String get markReceivedConfirm => 'Confirm you have received the goods?';

  @override
  String get cancelOrder => 'Cancel order';

  @override
  String get cancelOrderConfirm => 'Cancel this order?';

  @override
  String get cancelReasonHint => 'Reason (optional)';

  @override
  String cancelledReason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get writeReview => 'Rate this wholesaler';

  @override
  String get editReview => 'Edit review';

  @override
  String get yourReview => 'Your review';

  @override
  String get itemOutOfStockLabel => 'Out of stock (not charged)';

  @override
  String paymentTerms(String terms) {
    return 'Payment: $terms';
  }

  @override
  String get reviewTitle => 'Rate';

  @override
  String get reviewQuestion => 'How was this wholesaler?';

  @override
  String get tagOnTime => 'On time';

  @override
  String get tagGoodQuality => 'Good quality';

  @override
  String get tagWellPacked => 'Well packed';

  @override
  String get tagGoodPrice => 'Good price';

  @override
  String get tagFriendly => 'Friendly';

  @override
  String get tagLate => 'Late';

  @override
  String get tagWrongItems => 'Wrong items';

  @override
  String get tagDamaged => 'Damaged';

  @override
  String get tagMissingItems => 'Items missing';

  @override
  String get reviewCommentHint => 'Anything to add? (optional)';

  @override
  String get submitReview => 'Submit';

  @override
  String get reviewThanks => 'Thank you for your review!';

  @override
  String get freeWholesalersTitle => 'Free price access';

  @override
  String freeWholesalersBody(int count) {
    return 'On the free plan you can choose $count wholesalers. You see their full prices and can order from them.';
  }

  @override
  String freeWholesalersCooldown(String date) {
    return 'You can swap your chosen wholesalers on $date';
  }

  @override
  String selectedCount(int selected, int max) {
    return 'Chosen $selected/$max';
  }

  @override
  String get fullAccessNoNeed => 'You can see all prices now. No need to choose.';

  @override
  String get saved => 'Saved';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get myShop => 'My shop';

  @override
  String get subscription => 'Subscription';

  @override
  String subTrial(String date) {
    return 'Free trial until $date';
  }

  @override
  String subActive(String date) {
    return 'Subscribed. Next renewal $date';
  }

  @override
  String subPastDue(String date) {
    return 'Your subscription has ended. Renew before $date to keep your price.';
  }

  @override
  String get subFree => 'Free plan';

  @override
  String lockedPrice(String price) {
    return 'Your monthly fee is locked at $price as long as you keep renewing';
  }

  @override
  String get subscribeComingSoon => 'Paid plans are coming soon';

  @override
  String get logout => 'Log out';

  @override
  String get logoutConfirm => 'Log out now?';

  @override
  String get sellerComingSoon => 'Wholesaler features are being built and will be ready soon';

  @override
  String get sellerPending => 'Your wholesaler details are waiting for review';

  @override
  String get adminUseWeb => 'Customer service: please use the web admin';

  @override
  String get pushChannelName => 'Order notifications';

  @override
  String get pushChannelDescription => 'New orders, order updates and the daily delivery summary';

  @override
  String get pushAskTitle => 'Turn on notifications?';

  @override
  String get pushAskSellerBody => 'Your phone will ring when a new order comes in, so you won\'t miss any.';

  @override
  String get pushAskBuyerBody =>
      'We\'ll let you know as soon as the wholesaler confirms, runs out of stock or sends out your order.';

  @override
  String get pushAskAllow => 'Turn on';

  @override
  String get pushAskLater => 'Not now';

  @override
  String get pushDenied => 'Notifications are off. You can turn them on in your phone\'s Settings > Notifications.';

  @override
  String get sellerErrUnsupportedFile =>
      'We can\'t read this kind of file. Please take a photo, or choose an Excel, PDF or CSV file.';

  @override
  String get sellerErrFileTooLarge => 'The file is too big (10 MB max).';

  @override
  String get sellerErrAiFailed => 'The AI couldn\'t read this price list. Please take a clearer photo and try again.';

  @override
  String get sellerErrImportTimeout => 'The AI is still reading. Please check again in a few minutes.';

  @override
  String get sellerErrImportDone => 'This price list has already been handled.';

  @override
  String sellerErrRowIncomplete(int row) {
    return 'Row $row is missing a name, unit, pack size or price.';
  }

  @override
  String sellerErrRowInvalidProduct(int row) {
    return 'Row $row is matched to the wrong product. Please choose again.';
  }

  @override
  String sellerErrDuplicateProduct(int row) {
    return 'Row $row updates the same product as another row. Please change one of them.';
  }

  @override
  String get sellerErrItemNotInOrder => 'That item is not in this order. Please open the order again.';

  @override
  String get sellerErrNotFound => 'Not found. It may have been removed.';

  @override
  String sellerHomeNewOrders(int count) {
    return 'New orders ($count)';
  }

  @override
  String get sellerNoNewOrders => 'No new orders';

  @override
  String sellerOldestWaiting(String duration) {
    return 'The oldest has waited $duration';
  }

  @override
  String sellerWaiting(String duration) {
    return 'Waiting $duration';
  }

  @override
  String sellerMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count minutes', one: '1 minute');
    return '$_temp0';
  }

  @override
  String sellerHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count hours', one: '1 hour');
    return '$_temp0';
  }

  @override
  String sellerDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count days', one: '1 day');
    return '$_temp0';
  }

  @override
  String sellerHomeToday(int count) {
    return 'Deliver today ($count)';
  }

  @override
  String sellerTodayTotal(String total) {
    return 'Total $total';
  }

  @override
  String get sellerNothingToday => 'Nothing to deliver today';

  @override
  String get sellerHomeProducts => 'Products & prices';

  @override
  String sellerProductsActive(int count) {
    return '$count on sale';
  }

  @override
  String sellerProductsOutOfStock(int count) {
    return '$count out of stock';
  }

  @override
  String sellerProductsLowStock(int count) {
    return '$count running low';
  }

  @override
  String sellerProductsDraft(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count drafts', one: '1 draft');
    return '$_temp0';
  }

  @override
  String get sellerHomeImport => 'Upload price list';

  @override
  String get sellerImportNone => 'Take a photo or pick an Excel file. AI makes your product list.';

  @override
  String get sellerImportProcessing => 'AI is reading your price list…';

  @override
  String get sellerImportReview => 'AI is done. Check it and put it on sale.';

  @override
  String get sellerImportFailed => 'The last one couldn\'t be read. Please upload again.';

  @override
  String sellerImportApplied(String date) {
    return 'Put on sale on $date';
  }

  @override
  String get sellerPendingBanner =>
      'We\'re checking your details. Buyers can\'t see you until then, but you can add products and prices now.';

  @override
  String get sellerSuspendedBanner =>
      'Your account is on hold, so buyers can\'t see you now. Please contact customer service.';

  @override
  String get sellerOrdersTitle => 'Orders';

  @override
  String get sellerTabPending => 'New';

  @override
  String get sellerTabToday => 'Today';

  @override
  String get sellerTabAll => 'All';

  @override
  String sellerTabWithCount(String label, int count) {
    return '$label ($count)';
  }

  @override
  String sellerTodayCount(int count, String total) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count orders', one: '1 order');
    return '$_temp0, total $total';
  }

  @override
  String get sellerOpenSummary => 'Delivery list (picking, print)';

  @override
  String sellerDeliverOn(String date) {
    return 'Deliver: $date';
  }

  @override
  String sellerBuyerNote(String note) {
    return 'Buyer\'s note: $note';
  }

  @override
  String get sellerCall => 'Call';

  @override
  String get sellerWhatsapp => 'WhatsApp';

  @override
  String sellerWhatsappHello(String orderNo) {
    return 'Hi, about your order $orderNo:';
  }

  @override
  String get sellerCannotOpen => 'Couldn\'t open it. Is the app installed on this phone?';

  @override
  String sellerContact(String name) {
    return 'Contact: $name';
  }

  @override
  String get sellerConfirm => 'Confirm';

  @override
  String get sellerOutOfStock => 'Out of stock';

  @override
  String get sellerChecklistTitle => 'Anything out of stock?';

  @override
  String get sellerChecklistHint =>
      'Tick what you don\'t have. Those won\'t be charged. If you have everything, just confirm.';

  @override
  String get sellerConfirmAllInStock => 'All in stock, confirm';

  @override
  String sellerConfirmWithOos(int count) {
    return 'Confirm ($count out of stock)';
  }

  @override
  String get sellerConfirmAllOos => 'Everything is out of stock';

  @override
  String get sellerOosConfirmTitle => 'Is the whole order out of stock?';

  @override
  String get sellerOosConfirmBody => 'The buyer will be told, and this order won\'t be delivered.';

  @override
  String get sellerOosConfirmButton => 'Mark out of stock';

  @override
  String get sellerConfirmedMsg => 'Confirmed. The buyer will be told.';

  @override
  String get sellerOosMsg => 'Marked out of stock. The buyer will be told.';

  @override
  String get sellerStartDelivery => 'Start delivery';

  @override
  String get sellerMarkDelivered => 'Delivered';

  @override
  String get sellerDeliveredConfirm => 'Has the order been delivered?';

  @override
  String get sellerDeliveringMsg => 'On the way. The buyer will be told.';

  @override
  String get sellerDeliveredMsg => 'Delivered. Thank you!';

  @override
  String get sellerMyBusiness => 'My business';

  @override
  String get sellerNotifyTitle => 'How should we tell you about new orders?';

  @override
  String get sellerNotifyAuto => 'Automatic (recommended)';

  @override
  String get sellerNotifyAutoHint => 'App notification if the app is on your phone, otherwise WhatsApp';

  @override
  String get sellerNotifyPush => 'App notification';

  @override
  String get sellerNotifyWhatsapp => 'WhatsApp';

  @override
  String sellerNotifyWhatsappTo(String phone) {
    return 'Sent to $phone';
  }

  @override
  String get sellerNotifyNoWhatsapp => 'No WhatsApp number yet. Customer service can add it for you.';

  @override
  String get sellerWhatsappOptIn => 'Get orders on WhatsApp';

  @override
  String get sellerWhatsappOptInHint => 'If this is off, we won\'t send you WhatsApp messages';

  @override
  String get sellerNotifyOwnerOnly => 'Only the owner can change this. Customer service can also change it for you.';

  @override
  String get pushSettingsTitle => 'Notifications on this phone';

  @override
  String get pushStatusOn => 'On. Your phone will ring for new orders.';

  @override
  String get pushStatusOff => 'Notifications are not on yet';

  @override
  String get pushNotSupported => 'This phone can\'t get app notifications. You can get orders on WhatsApp instead.';

  @override
  String get sellerSummaryTitle => 'Delivery list';

  @override
  String sellerSummaryHeading(String date) {
    return 'Delivery list $date';
  }

  @override
  String get sellerSummaryPrevDay => 'Previous day';

  @override
  String get sellerSummaryNextDay => 'Next day';

  @override
  String sellerSummaryPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count orders are not confirmed yet',
      one: '1 order is not confirmed yet',
    );
    return '$_temp0';
  }

  @override
  String get sellerSummaryGoConfirm => 'Go to confirm';

  @override
  String get sellerSummaryPicking => 'Picking list';

  @override
  String get sellerSummaryPickingHint => 'All orders added up. Out-of-stock items are not included.';

  @override
  String sellerSummaryQty(int qty, String unit) {
    return '$qty $unit';
  }

  @override
  String get sellerSummaryEmpty => 'Nothing to deliver on this day';

  @override
  String get sellerSummaryOrders => 'Orders (by area, then shop)';

  @override
  String get sellerSummaryOtherArea => 'Other areas';

  @override
  String get sellerSummaryPrint => 'Print';

  @override
  String get sellerSummaryShare => 'Share with driver';

  @override
  String sellerSummaryPhone(String phone) {
    return 'Phone: $phone';
  }

  @override
  String sellerSummaryAddress(String address) {
    return 'Address: $address';
  }

  @override
  String get sellerSummaryOosMark => '(out of stock)';

  @override
  String get sellerSummarySignature => 'Received by:';

  @override
  String sellerSummaryPage(int page, int total) {
    return 'Page $page of $total';
  }

  @override
  String get sellerSummaryColItem => 'Item';

  @override
  String get sellerSummaryColQty => 'Qty';

  @override
  String get sellerSummaryColPack => 'Pack size';

  @override
  String get sellerSummaryPrintFailed => 'Couldn\'t print. Please try again.';

  @override
  String get sellerSummaryShareFailed => 'Couldn\'t share. Please try again.';

  @override
  String get sellerProductsSearch => 'Search products';

  @override
  String get sellerFilterAll => 'All';

  @override
  String get sellerFilterOutOfStock => 'Out of stock';

  @override
  String get sellerFilterDraft => 'Drafts';

  @override
  String get sellerStockIn => 'In stock';

  @override
  String get sellerStockLow => 'Running low';

  @override
  String get sellerStockOut => 'Out of stock';

  @override
  String get sellerStatusDraft => 'Draft';

  @override
  String get sellerStatusArchived => 'Off sale';

  @override
  String get sellerProductsEmpty =>
      'No products yet. Tap \"Add product\", or upload a price list and let the AI make them for you.';

  @override
  String get sellerProductsNoMatch => 'No matching products';

  @override
  String get sellerAddProduct => 'Add product';

  @override
  String get sellerEditProduct => 'Edit product';

  @override
  String get sellerFieldName => 'Product name';

  @override
  String get sellerFieldNameHint => 'e.g. 16oz PP cup 95mm';

  @override
  String get sellerFieldUnit => 'What unit do you sell in?';

  @override
  String sellerFieldPackQty(String unit) {
    return 'How many pieces in 1 $unit?';
  }

  @override
  String sellerFieldPrice(String unit) {
    return 'Price for 1 $unit';
  }

  @override
  String get sellerFieldPriceHint => 'e.g. 12.50';

  @override
  String sellerFieldMinQty(String unit) {
    return 'Minimum order ($unit)';
  }

  @override
  String get sellerFieldStock => 'Stock';

  @override
  String get sellerFieldStatus => 'Can buyers see it?';

  @override
  String get sellerOnSale => 'On sale';

  @override
  String get sellerOffSale => 'Off sale';

  @override
  String get sellerDraftHint => 'This is a draft, so buyers can\'t see it yet. Choose \"On sale\" and save.';

  @override
  String get sellerOffSaleHint => 'Buyers won\'t see it. You can put it back on sale any time.';

  @override
  String get sellerErrName => 'Please enter the product name';

  @override
  String get sellerErrPrice => 'Please enter a price, e.g. 12.50';

  @override
  String get sellerErrPackQty => 'At least 1';

  @override
  String get sellerErrForm => 'Some details are missing. Please check the parts in red.';

  @override
  String get sellerPhoto => 'Photo (optional)';

  @override
  String get sellerPhotoTake => 'Take photo';

  @override
  String get sellerPhotoPick => 'Choose photo';

  @override
  String get sellerPhotoRemove => 'Remove photo';

  @override
  String get sellerErrPhotoFile => 'Photos must be JPG, PNG or WebP, up to 5 MB';

  @override
  String get sellerErrNoPermission => 'Please allow this app to use the camera and photos in your phone\'s Settings';

  @override
  String get sellerImportIntro =>
      'Take a photo of your price list, or choose an Excel or PDF file. The AI turns it into products, and nothing goes on sale until you check it.';

  @override
  String get sellerImportCamera => 'Take a photo';

  @override
  String get sellerImportCameraHint => 'Snap the printed price list clearly';

  @override
  String get sellerImportGallery => 'Choose a photo';

  @override
  String get sellerImportGalleryHint => 'A photo or screenshot on your phone';

  @override
  String get sellerImportFile => 'Choose a file (Excel, PDF)';

  @override
  String get sellerImportFileHint => 'Excel, PDF or CSV, up to 10 MB';

  @override
  String get sellerImportUploading => 'Uploading…';

  @override
  String get sellerImportUploaded => 'Uploaded';

  @override
  String get sellerImportWaitHint =>
      'This usually takes 1 to 3 minutes. You can leave this page. The home screen will tell you when it\'s ready.';

  @override
  String get sellerImportStillReading => 'Still reading. Long price lists take a bit longer…';

  @override
  String get sellerImportFailedTitle => 'The AI couldn\'t read this price list';

  @override
  String get sellerImportRetry => 'Upload again';

  @override
  String get sellerBackHome => 'Back to home';

  @override
  String get sellerErrHeic =>
      'This is an iPhone HEIC photo, which the AI can\'t read. Tap \"Choose a photo\" and pick it again. The app will turn it into a JPG.';

  @override
  String get sellerImportErrRefused =>
      'The AI wouldn\'t read this file. Please make sure it\'s a price list and try again.';

  @override
  String get sellerImportErrTruncated =>
      'The price list is too long for the AI to finish. Please split it into a few photos or files and upload them one at a time.';

  @override
  String get sellerReviewTitle => 'Check price list';

  @override
  String sellerReviewSummary(int total, int create, int update, int skip) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '$total rows', one: '1 row');
    return '$_temp0: $create new, $update to update, $skip skipped';
  }

  @override
  String sellerReviewUnsure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The AI isn\'t sure about $count rows. Please check the yellow ones.',
      one: 'The AI isn\'t sure about 1 row. Please check the yellow one.',
    );
    return '$_temp0';
  }

  @override
  String get sellerReviewHint => 'For each row, choose New, Update or Skip. Tap Edit to fix anything wrong.';

  @override
  String sellerReviewRow(int row) {
    return 'Row $row';
  }

  @override
  String get sellerReviewCheck => 'Please check';

  @override
  String get sellerReviewNoName => '(no name)';

  @override
  String get sellerReviewNoPrice => 'No price';

  @override
  String sellerReviewRaw(String text) {
    return 'Original: $text';
  }

  @override
  String sellerReviewMatched(String name) {
    return 'Will update: $name';
  }

  @override
  String sellerReviewPriceNow(String price) {
    return 'now $price';
  }

  @override
  String get sellerReviewNoMatch =>
      'None of your products match, so it will be added as new. To change the price of one of your products, tap \"Update\" and choose it.';

  @override
  String get sellerReviewNoRows => 'The AI found no products in this price list';

  @override
  String get sellerActionCreate => 'New';

  @override
  String get sellerActionUpdate => 'Update';

  @override
  String get sellerActionSkip => 'Skip';

  @override
  String sellerReviewMissing(String fields) {
    return 'Missing: $fields';
  }

  @override
  String get sellerMissingName => 'name';

  @override
  String get sellerMissingUnit => 'unit';

  @override
  String get sellerMissingPack => 'pack size';

  @override
  String get sellerMissingPrice => 'price';

  @override
  String get sellerMissingMatch => 'which product to update';

  @override
  String get sellerReviewEdit => 'Edit';

  @override
  String sellerReviewEditTitle(int row) {
    return 'Edit row $row';
  }

  @override
  String sellerApply(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Put $count items on sale',
      one: 'Put 1 item on sale',
    );
    return '$_temp0';
  }

  @override
  String sellerApplyDone(int created, int updated) {
    return 'Done: $created added, $updated updated';
  }

  @override
  String get sellerReviewApplied => 'This price list is already on sale';

  @override
  String get sellerReviewGoProducts => 'See products';

  @override
  String get sellerReviewWait => 'Wait for the AI';

  @override
  String get sellerImportUploadOther => 'Upload a different one';

  @override
  String get sellerImportCheckFailed => 'We couldn\'t check this price list';

  @override
  String get sellerImportRecovered => 'We found the price list you just picked. Uploading it now.';

  @override
  String get sellerImportErrService =>
      'The AI service is having a problem right now. Please upload again in a few minutes.';

  @override
  String get sellerImportErrTimeout =>
      'The AI took too long. If the price list is long, split it into a few parts. If not, please try again in a few minutes.';

  @override
  String get sellerErrPhotoTooLarge =>
      'The photo is too big (7 MB max). Please take it again with \"Take a photo\", or choose a smaller photo.';

  @override
  String get sellerErrLoginExpired => 'Your login has expired. Please log out in Settings and log in again.';

  @override
  String get sellerReviewChooseProduct => 'Which product should this update?';

  @override
  String get sellerReviewChangeProduct => 'Choose another product';

  @override
  String get sellerReviewClearMatch => 'None of these (add as new)';

  @override
  String sellerReviewUsedByRow(int row) {
    return 'Already matched to row $row';
  }

  @override
  String sellerReviewWillRelist(String status) {
    return 'Now \"$status\". It will go on sale to buyers.';
  }

  @override
  String sellerReviewPackChange(String before, String after) {
    return 'Packing will change: $before → $after';
  }

  @override
  String sellerUnitPlural(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'carton': 'cartons',
      'pack': 'packs',
      'bag': 'bags',
      'roll': 'rolls',
      'bundle': 'bundles',
      'box': 'boxes',
      'dozen': 'dozen',
      'kg': 'kg',
      'other': 'pieces',
    });
    return '$_temp0';
  }

  @override
  String sellerErrTooManyImports(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'You\'ve uploaded a lot just now. Please wait $minutes minutes before uploading the next one.',
      one: 'You\'ve uploaded a lot just now. Please wait 1 minute before uploading the next one.',
    );
    return '$_temp0';
  }

  @override
  String get sellerErrSuspended =>
      'Your account is on hold, so you can\'t upload price lists now. Please contact customer service.';

  @override
  String get sellerErrQuotaUnavailable =>
      'The system is too busy right now and hasn\'t started reading this one. Please upload it again in a few minutes.';

  @override
  String get sellerImportErrNoProductsFile =>
      'The AI couldn\'t find product names and prices in this file. Please check it\'s a price list (with product names and prices), then upload it again.';

  @override
  String get sellerReviewProductUnknown => 'Couldn\'t load which product this will update. Pull down to load it again.';

  @override
  String sellerReviewIncomplete(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rows are not filled in yet (in red). Fill them in, or choose \"Skip\".',
      one: '1 row is not filled in yet (in red). Fill it in, or choose \"Skip\".',
    );
    return '$_temp0';
  }

  @override
  String get voiceHold => 'Hold to order by voice';

  @override
  String get voiceHoldHint =>
      'Hold the button and say what you need (Mandarin, Cantonese, Hokkien, Malay or English), then let go';

  @override
  String voiceRecording(int seconds) {
    return 'Recording ${seconds}s… let go to send';
  }

  @override
  String get voiceListening => 'The AI is listening…';

  @override
  String get voiceTooShort => 'Too short. Hold the button and say it again';

  @override
  String get voiceNoPermission => 'Please allow the microphone to order by voice';

  @override
  String get voiceDraftTitle => 'Check your voice order';

  @override
  String get voiceHeard => 'What we heard:';

  @override
  String voiceYouSaid(String said) {
    return 'You said: \"$said\"';
  }

  @override
  String get voiceUnsure => 'The AI is not sure. Please check this line';

  @override
  String get voiceUnmatched => 'We could not match these:';

  @override
  String get voiceFind => 'Find item';

  @override
  String get voiceSwap => 'Change';

  @override
  String get voiceRemove => 'Remove';

  @override
  String get voiceAddItem => 'Add an item';

  @override
  String get voiceNoItems => 'No items yet. Tap \"Add an item\", or go back and say it again.';

  @override
  String voiceSubmit(String total) {
    return 'Place order $total';
  }

  @override
  String get voiceDiscard => 'Discard';

  @override
  String get voiceDiscardConfirm => 'Discard this voice order?';

  @override
  String get voiceDiscarded => 'Discarded';

  @override
  String get voiceDone => 'This order has been placed';

  @override
  String get voiceRejected => 'This voice order was discarded';

  @override
  String voicePendingDrafts(int count) {
    return 'You have $count voice order(s) to check';
  }

  @override
  String get voicePickTitle => 'Choose an item';

  @override
  String get voiceSearch => 'Search item name';

  @override
  String get voicePickEmpty => 'Nothing found. Try another name';

  @override
  String voiceErrTooMany(int minutes) {
    return 'Too many voice orders just now. Please wait $minutes minute(s)';
  }

  @override
  String get voiceErrNoSpeech => 'We could not hear anything. Hold the phone closer and try again';

  @override
  String get voiceErrTooLong => 'Too long. Please keep it under one minute';

  @override
  String get voiceErrUnavailable => 'Voice ordering is not available right now. Please order the usual way';

  @override
  String get voiceErrNotUnderstood => 'The AI could not understand. Please try again, or order the usual way';

  @override
  String get voiceErrRecordAgain => 'Something was wrong with the recording. Please record again';

  @override
  String get voiceErrNoProducts => 'There are no items you can order yet';

  @override
  String get voiceErrNotPending => 'This voice order has already been handled';

  @override
  String get voiceErrNotFound => 'This voice order was not found';

  @override
  String get voiceErrInvalidProduct => 'This item cannot be ordered now. Please choose another';

  @override
  String get subDetails => 'Subscription details';

  @override
  String billTrial(int days) {
    return 'Free trial: $days days left';
  }

  @override
  String get billActive => 'Subscribed. You can see all prices.';

  @override
  String get billPastDue => 'Your subscription has ended';

  @override
  String billUntil(String date, int days) {
    return 'Until $date ($days days left)';
  }

  @override
  String billGraceUntil(String date) {
    return 'Renew before $date to keep your price';
  }

  @override
  String billCurrentPrice(String price) {
    return 'Current monthly fee $price';
  }

  @override
  String get payChooseMonths => 'How many months?';

  @override
  String payMonths(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n months', one: '1 month');
    return '$_temp0';
  }

  @override
  String get payTotal => 'Total';

  @override
  String payButton(String amount) {
    return 'Pay $amount';
  }

  @override
  String get payMethodsNote => 'FPX online banking, DuitNow, Touch \'n Go, GrabPay, ShopeePay, Boost';

  @override
  String get payCheck => 'I have paid, check now';

  @override
  String get payOpenFailed => 'Could not open the payment page. Please try again.';

  @override
  String payDone(String amount) {
    return 'Payment of $amount received. Thank you!';
  }

  @override
  String get payNotYet => 'Payment not received yet. If you have paid, check again in a moment.';

  @override
  String get payHistory => 'Payments';

  @override
  String get payMethodFpx => 'FPX';

  @override
  String get payMethodDuitnow => 'DuitNow';

  @override
  String get payMethodEwallet => 'E-wallet';

  @override
  String get payMethodCard => 'Card';

  @override
  String get payMethodOther => 'Other';

  @override
  String get payErrNotReady => 'Online payment is not available yet. Please contact us.';

  @override
  String get payErrNothingDue => 'This has already been paid';

  @override
  String get payErrFoundingFull => 'Founding member places are full';

  @override
  String get payErrTooMany => 'Too many attempts. Please wait and try again.';

  @override
  String get payErrGateway => 'The payment system is busy. Please try again later.';

  @override
  String get sellerBillingTitle => 'Fees and invoices';

  @override
  String get sellerBillingHint => 'Commission invoices, founding listing fee';

  @override
  String sellerBillingOutstanding(String amount) {
    return '$amount commission unpaid';
  }

  @override
  String sellerCommissionRate(String rate) {
    return 'Your commission: $rate per order';
  }

  @override
  String get sellerCommissionRule =>
      'Only delivered goods count, not shipping. Out-of-stock and cancelled orders are not charged. You get last month\'s invoice on the 1st.';

  @override
  String get sellerThisMonthOrders => 'Delivered orders';

  @override
  String get sellerThisMonthGoods => 'Goods (excl. shipping)';

  @override
  String get sellerThisMonthCommission => 'Commission this month so far';

  @override
  String get sellerInvoices => 'Monthly invoices';

  @override
  String get sellerNoInvoices => 'No invoices yet';

  @override
  String get listingFeeTitle => 'Founding member listing fee';

  @override
  String get listingFeePaid => 'Paid. Thank you!';

  @override
  String listingFeePaidNo(int no) {
    return 'Founding member no. $no, listing fee paid';
  }

  @override
  String listingFeeDue(String fee, int no) {
    return 'You are founding member no. $no. Listing fee $fee (one time).';
  }

  @override
  String listingFeeJoin(String fee, int seats) {
    return 'Pay $fee (one time) to become a founding member with a lower commission. $seats places left.';
  }

  @override
  String get listingFeeFull => 'Founding member places are full';

  @override
  String get invoiceTitle => 'Commission invoice';

  @override
  String get invoicePdf => 'Print / save PDF';

  @override
  String get invoiceDraft => 'Draft';

  @override
  String get invoiceIssued => 'Unpaid';

  @override
  String get invoiceOverdue => 'Overdue';

  @override
  String get invoicePaid => 'Paid';

  @override
  String get invoiceVoid => 'Void';

  @override
  String invoiceDue(String date) {
    return 'due $date';
  }

  @override
  String invoicePaidOn(String date) {
    return 'paid $date';
  }

  @override
  String get invoiceCommission => 'Commission';

  @override
  String get invoiceLines => 'Orders';

  @override
  String invoiceLineText(String goods, String rate) {
    return 'Goods $goods x $rate';
  }

  @override
  String get invoiceColOrder => 'Order';

  @override
  String get invoiceColShop => 'Shop';

  @override
  String get invoiceColGoods => 'Goods';

  @override
  String get invoiceColRate => 'Rate';

  @override
  String get sellerOrdersLoadMore => 'Show older orders';

  @override
  String sellerShopWhatsapp(String phone) {
    return 'WhatsApp: $phone';
  }

  @override
  String get sellerReviewAppliedRows =>
      'This price list is already listed. The rows below can no longer be changed. To change a price, go to “Products & prices”.';

  @override
  String get plErrEmptyFile => 'This file is empty (0 KB). Please save it again and upload, or take a photo instead.';

  @override
  String get plErrFileNotFound => 'The uploaded file is missing, so the AI could not get it. Please upload it again.';

  @override
  String get plErrInvalidFilePath =>
      'The file was saved in the wrong place and the system cannot read it. Please upload again; if it still fails, contact support.';

  @override
  String get plErrDownloadFailed =>
      'The system could not fetch your file just now. Please upload again in a few minutes.';

  @override
  String get plErrSpreadsheetUnreadable =>
      'This Excel file cannot be opened (it may be damaged or password-protected). Open it on a computer, save it as .xlsx and upload again, or upload a photo.';

  @override
  String get plErrEmptySpreadsheet =>
      'This spreadsheet has no data in it. Check that you picked the right file and that the price list is in the sheet, then upload again.';

  @override
  String get plErrTooManyRows =>
      'This spreadsheet is too long (about 1,200 products at most). Please split it into a few files and upload them one by one.';

  @override
  String get plErrAiInvalidOutput =>
      'The AI\'s result came out garbled. Please upload again; for photos, take it straight and clear.';

  @override
  String get plErrNoProductsPhoto =>
      'The AI could not find product names and prices in the photo. Take a clear photo of the whole price list (no glare, not too far), then try again.';

  @override
  String get plErrAiBusy => 'The AI is very busy right now. Please wait 5 minutes and upload again.';

  @override
  String get plErrAiUnavailable =>
      'The AI service is down for now. Please upload again in half an hour; if it is urgent, add products yourself in “Products & prices”.';

  @override
  String get plErrAiFailed => 'The AI hit an error while reading, so this list was not finished. Please upload again.';

  @override
  String get plErrAiAuthFailed =>
      'There is a setup problem with the AI service (not your fault). Please contact support and upload again after we fix it.';

  @override
  String get plErrAiRequestRejected =>
      'The AI would not accept this file (too many pages or an unusual format). Please upload a photo, or save it as PDF and try again.';

  @override
  String get plErrAiNotConfigured =>
      'Price-list AI is not switched on yet. Please add products yourself in “Products & prices”, or ask support to add them.';

  @override
  String get plErrDbError => 'The system had a problem saving the data. Please upload again in a few minutes.';

  @override
  String get plErrInternal =>
      'Something went wrong in our system and this list was not read. Please upload again; if it keeps happening, contact support.';

  @override
  String get plErrStartFailed =>
      'This price list never started being read (the AI could not be reached). Please upload again.';

  @override
  String get plErrNetwork =>
      'The internet dropped during upload, so the AI did not start. Check your connection and upload again.';

  @override
  String get plErrInvalidImportId =>
      'This price list\'s number is not valid. Go back to the home page and upload again.';

  @override
  String get plErrImportNotFound => 'This price list cannot be found (it may have been deleted). Please upload again.';

  @override
  String get plErrImportNotProcessing =>
      'This price list has already been read. Check the result on the home page, or upload a new one.';

  @override
  String get plErrConfigMissing => 'The price-list feature is not set up yet (not your fault). Please contact support.';

  @override
  String get plErrMethodNotAllowed => 'Your app version is too old. Please update the app and upload again.';

  @override
  String get companySectionTitle => 'My companies';

  @override
  String companyMemberOf(String roles) {
    return 'You are a member: $roles';
  }

  @override
  String get companyComingSoon =>
      'Approvals and requisitions are under \"Company purchasing\"; receiving comes in the next version.';

  @override
  String get companyPlanManaged => 'Your company manages its plan';

  @override
  String get companySuspended => 'Company suspended';

  @override
  String get companyRoleAdmin => 'Admin';

  @override
  String get companyRoleApprover => 'Approver';

  @override
  String get companyRoleFinance => 'Finance';

  @override
  String get companyRoleRequester => 'Requester';

  @override
  String get navHome => 'Home';

  @override
  String get navBrowse => 'Browse';

  @override
  String get navCart => 'Cart';

  @override
  String get navOrders => 'Orders';

  @override
  String get navMe => 'Account';

  @override
  String get homeFrequent => 'Frequently bought';

  @override
  String get homeRecentOrders => 'Recent orders';

  @override
  String get seeAll => 'See all';

  @override
  String lastOrdered(int qty, String unit) {
    return 'Last: $qty $unit';
  }

  @override
  String get colItem => 'Item';

  @override
  String get colQty => 'Qty';

  @override
  String get colAmount => 'Amount';

  @override
  String get cheapestTag => 'Lowest price';

  @override
  String get addShort => 'Add';

  @override
  String get companyProcurement => 'Company purchasing';

  @override
  String get companyOpenProcurement => 'Open company purchasing (approvals, requisitions)';

  @override
  String companyPendingCount(int count) {
    return '$count requisition(s) waiting for your approval';
  }

  @override
  String get companyApprovals => 'Waiting for my approval';

  @override
  String get companyApprovalsEmpty => 'Nothing is waiting for your approval';

  @override
  String get companyMyRequisitions => 'My requisitions';

  @override
  String companyMyRequisitionsOf(String name) {
    return 'My requisitions ($name)';
  }

  @override
  String get companyMyRequisitionsEmpty => 'No requisitions yet';

  @override
  String get companyNewRequisition => 'New requisition';

  @override
  String get companyNewRequisitionHint => 'Pick items → add to requisition → submit';

  @override
  String get companyPickSite => 'Deliver to which site?';

  @override
  String get companyRequisition => 'Requisition';

  @override
  String companyFlagsHigh(int count) {
    return '$count to check';
  }

  @override
  String get companyReqDraft => 'Draft';

  @override
  String get companyReqPending => 'Awaiting approval';

  @override
  String get companyReqReturned => 'Returned';

  @override
  String get companyReqRejected => 'Rejected';

  @override
  String get companyReqApproved => 'Approved';

  @override
  String get companyReqPartiallyOrdered => 'Partly ordered';

  @override
  String get companyReqOrdered => 'Ordered';

  @override
  String get companyReqClosed => 'Closed';

  @override
  String get companyReqCancelled => 'Cancelled';

  @override
  String get companySevHigh => 'High';

  @override
  String get companySevMedium => 'Medium';

  @override
  String get companySevLow => 'Note';

  @override
  String get companyAssistant => 'Approval assistant';

  @override
  String get companyAssistantHint => 'Found by fixed system rules. The decision is yours.';

  @override
  String get companyNoFlags => 'Nothing to check was found';

  @override
  String get companyFlagSplit => 'Possible split';

  @override
  String companyFlagSplitBody(int count, String combined, String limit) {
    return '$count related requisition(s) within 72 hours; together $combined, above the approval limit of $limit.';
  }

  @override
  String get companyFlagOverBudget => 'Over budget';

  @override
  String companyFlagOverBudgetBody(String amount, String over) {
    return 'This month\'s budget is $amount; this would exceed it by $over.';
  }

  @override
  String get companyFlagAboveBenchmark => 'Price above market';

  @override
  String companyFlagAboveBenchmarkBody(String price, String median, String pct) {
    return '$price sen each; market $median sen; $pct% higher.';
  }

  @override
  String get companyFlagAboveLastPaid => 'Dearer than last time';

  @override
  String companyFlagAboveLastPaidBody(String price, String last, String pct) {
    return '$price sen each; last time $last sen; $pct% higher.';
  }

  @override
  String get companyFlagCheaper => 'Cheaper elsewhere';

  @override
  String companyFlagCheaperBody(String supplier, String best, String pct) {
    return '$supplier: $best sen each, $pct% cheaper.';
  }

  @override
  String get companyFlagUnusualQty => 'Unusually large quantity';

  @override
  String companyFlagUnusualQtyBody(int qty, int median) {
    return '$qty pieces this time; usually $median.';
  }

  @override
  String get companyFlagNewSupplier => 'New supplier';

  @override
  String companyFlagNewSupplierBody(String supplier) {
    return 'The company has not bought from $supplier before.';
  }

  @override
  String get companyFlagFreeText => 'Lines without a price';

  @override
  String companyFlagFreeTextBody(int count) {
    return '$count line(s) have no price and need a quotation first.';
  }

  @override
  String companyAiSuggests(String what) {
    return 'AI suggests: $what';
  }

  @override
  String get companyAiApprove => 'approve';

  @override
  String get companyAiReview => 'take a closer look';

  @override
  String get companyAiReject => 'do not approve';

  @override
  String get companyAiYouDecide => 'A suggestion only; you decide';

  @override
  String get companyAiWriting => 'AI is writing the summary…';

  @override
  String get companyAiUnavailable => 'No AI summary right now (the findings above still apply)';

  @override
  String get companyProbUnavailable => 'No longer available';

  @override
  String get companyProbNotDelivering => 'Does not deliver here';

  @override
  String get companyProbLocked => 'Price hidden';

  @override
  String get companyProbOutOfStock => 'Out of stock';

  @override
  String get companyProbMinQty => 'Below minimum quantity';

  @override
  String get companyProbMinOrder => 'Below minimum order';

  @override
  String get companyProbOther => 'Problem';

  @override
  String get companyAdd => 'Add';

  @override
  String get companyAdded => 'Added to requisition';

  @override
  String get companyBrowseEmpty => 'No items found';

  @override
  String get companyPriceHidden => 'Price hidden';

  @override
  String companyMinQty(int qty, String unit) {
    return 'Min. $qty $unit';
  }

  @override
  String companyOpenDraft(int count) {
    return 'View requisition ($count added)';
  }

  @override
  String get companyApprove => 'Approve';

  @override
  String get companyReturn => 'Return';

  @override
  String get companyReject => 'Reject';

  @override
  String companyApproveTitle(String amount) {
    return 'Approve this $amount requisition?';
  }

  @override
  String get companyApproveHighWarning =>
      'This requisition has high-severity findings. Please read the assistant above first.';

  @override
  String get companyApproved => 'Approved';

  @override
  String get companyReturnTitle => 'Return to the requester for changes?';

  @override
  String get companyRejectTitle => 'Reject this requisition?';

  @override
  String get companyReturnHelp => 'The requester can fix it and submit again.';

  @override
  String get companyRejectHelp => 'This ends the requisition.';

  @override
  String get companyReason => 'Reason';

  @override
  String get companyReasonRequired => 'Please give a reason';

  @override
  String get companyReturned => 'Returned';

  @override
  String get companyRejected => 'Rejected';

  @override
  String companyReturnedBecause(String reason) {
    return 'Returned for changes: $reason';
  }

  @override
  String companyRejectedBecause(String reason) {
    return 'Rejected: $reason';
  }

  @override
  String get companySubmit => 'Submit for approval';

  @override
  String get companySubmitted => 'Submitted for approval';

  @override
  String get companySubmittedAuto => 'Small amount: approved automatically';

  @override
  String get companyTotal => 'Total (incl. delivery)';

  @override
  String get companyCancelShort => 'Discard';

  @override
  String get companyCancelTitle => 'Cancel this requisition?';

  @override
  String get companyCancelConfirm => 'Cancel requisition';

  @override
  String get companyCancelled => 'Cancelled';

  @override
  String companyRequestedBy(String name) {
    return 'Requested by $name';
  }

  @override
  String companyNeededBy(String date) {
    return 'Needed by $date';
  }

  @override
  String companyStepOf(int step, int total) {
    return 'Approval step $step of $total';
  }

  @override
  String companyLines(int count) {
    return 'Items ($count)';
  }

  @override
  String get companyNoPrice => 'No price; needs a quotation';

  @override
  String companyGroupShort(String supplier, String amount) {
    return '$supplier: $amount short of the minimum order';
  }

  @override
  String get companyAddMore => 'Add more items';

  @override
  String get companyApprovalSteps => 'Approval';

  @override
  String companyStepLine(int n, String who) {
    return 'Step $n: $who';
  }

  @override
  String get companyStepAuto => 'Approved automatically by rule';

  @override
  String get companyPurchaseOrders => 'Purchase orders';

  @override
  String companySellerPo(String no, String company) {
    return 'PO $no · $company';
  }

  @override
  String get companySellerPoCod => 'Company purchase order: cash on delivery';

  @override
  String companySellerPoCredit(int days) {
    return 'Company purchase order: $days days credit';
  }

  @override
  String get companyErrStepDecided => 'This step has already been decided';

  @override
  String get companyErrOwn => 'You cannot approve your own requisition';

  @override
  String get companyErrState => 'This requisition has changed; pull to refresh';

  @override
  String get companyErrNoApprover => 'Nobody can approve this; ask your company admin to check the approval rules';

  @override
  String get companyErrProblems => 'Some items have problems (see the red tags); fix them first';

  @override
  String get companyErrPlan => 'Your company\'s plan is not active; please ask your company admin';

  @override
  String get companyErrUsePo => 'This is a company purchase order; it cannot be cancelled or received here';

  @override
  String get companySend => 'Send';

  @override
  String get companyTermsCod => 'Cash on delivery';

  @override
  String companyTermsCredit(int days) {
    return '$days days credit';
  }

  @override
  String companyReceiving(int n) {
    return 'Receive goods ($n)';
  }

  @override
  String get companyReceivingHint => 'Tap when goods arrive to count them';

  @override
  String get companyReceivingNone => 'No purchase orders waiting to be received';

  @override
  String get companyReceivingTitle => 'Receive goods';

  @override
  String get companyReceivingEmpty => 'Nothing to receive. Orders appear here once the supplier confirms them.';

  @override
  String get companyPoPartly => 'Partly received';

  @override
  String get companyPoToReceive => 'To receive';

  @override
  String get companyPoSupplierDelivered => 'Supplier says delivered';

  @override
  String get companyPoOnTheWay => 'On the way';

  @override
  String get companyReceiveNotAllowed => 'This order cannot be received now (not confirmed yet, or already complete).';

  @override
  String get companyScanDo => 'Photograph delivery order (AI pre-fills)';

  @override
  String get companyAiReading => 'AI is reading…';

  @override
  String companyAiFilled(int n) {
    return 'AI filled in $n line(s). Check the quantities before you confirm.';
  }

  @override
  String companyAiFilledUnmatched(int n, int m) {
    return 'AI filled in $n line(s); $m line(s) on the delivery order are not on this order. Please check.';
  }

  @override
  String get companyAiNotConfigured => 'AI is not set up yet; please enter the quantities yourself';

  @override
  String get companyAiFailed => 'AI could not read it; please enter the quantities yourself';

  @override
  String get companyReceiveLines => 'What arrived this time';

  @override
  String get companyReceiveAll => 'All arrived';

  @override
  String get companyReceiveDone => 'Already received';

  @override
  String companyLineInfo(int qty, String unit, int remaining) {
    return 'Ordered $qty $unit · $remaining to come';
  }

  @override
  String get companyArrived => 'Arrived';

  @override
  String get companyRecvRejected => 'Rejected';

  @override
  String get companyRejectDamaged => 'Damaged';

  @override
  String get companyRejectWrongItem => 'Wrong item';

  @override
  String get companyRejectExpired => 'Expired';

  @override
  String get companyRejectQuality => 'Poor quality';

  @override
  String get companyRejectOther => 'Other';

  @override
  String get companyRejectNeedReason => 'Choose a reason for rejected items';

  @override
  String companyLineAccepted(int n) {
    return '$n received';
  }

  @override
  String companyLineAcceptedRejected(int n, int m) {
    return '$n received, $m rejected';
  }

  @override
  String companyDoNo(String no) {
    return 'Delivery order no.: $no';
  }

  @override
  String get companyConfirmReceipt => 'Confirm receipt';

  @override
  String get companyReceivedPartly => 'Recorded. Receive the rest when it arrives';

  @override
  String get companyReceivedAll => 'Everything received';

  @override
  String get companyErrOverReceipt => 'That is more than was ordered';

  @override
  String get companyErrPoState => 'This order has changed; pull down to refresh';

  @override
  String get companyErrNothingToInvoice => 'Nothing left to invoice';

  @override
  String get companyErrDuplicateInvoiceNo => 'That invoice number is already used';

  @override
  String get companyErrInvoiceState => 'This invoice has changed; please refresh';

  @override
  String get companyErrInvoiceNo => 'Enter the invoice number first';

  @override
  String get companySellerProcurement => 'Company purchasing';

  @override
  String get companySellerProcurementHint => 'Invoices, statements and credit for company customers';

  @override
  String companySellerToInvoice(int n) {
    return 'To invoice ($n)';
  }

  @override
  String get companySellerToInvoiceEmpty =>
      'Nothing to invoice. Orders appear here after the company receives the goods.';

  @override
  String companySellerCreditCount(int n) {
    return '$n credit request(s)';
  }

  @override
  String companySellerPaymentCount(int n) {
    return '$n payment(s) to confirm';
  }

  @override
  String companySellerStatementCount(int n) {
    return '$n statement(s)';
  }

  @override
  String get companySellerUninvoicedHint => 'Goods the company has received that are not invoiced yet';

  @override
  String get companySellerInvoiceFromGrn => 'Invoice the received quantities';

  @override
  String get companySellerInvoicePhoto => 'Photograph my invoice';

  @override
  String get companySellerCreditRequests => 'Credit requests';

  @override
  String companyCreditAsk(int days, String limit) {
    return 'Asks for $days days credit, limit $limit';
  }

  @override
  String get companyCreditNoLimit => 'no limit';

  @override
  String companyCreditNow(String terms, String amount) {
    return 'Now: $terms; owes $amount';
  }

  @override
  String companyCreditNowCod(String amount) {
    return 'Now: cash on delivery; owes $amount';
  }

  @override
  String get companyCreditAgree => 'Agree';

  @override
  String get companyCreditDecline => 'Decline';

  @override
  String companyCreditAgreeTitle(String name) {
    return 'Give $name credit?';
  }

  @override
  String companyCreditAgreeBody(int days, String limit) {
    return '$days days credit, limit $limit. Applies to new purchase orders. The platform does not handle the money; collecting payment is between you and the company.';
  }

  @override
  String companyCreditDeclineTitle(String name) {
    return 'Decline the request from $name?';
  }

  @override
  String get companyCreditDeclineBody => 'The current terms stay.';

  @override
  String get companyCreditAgreed => 'Agreed. The company has been told';

  @override
  String get companyCreditDeclined => 'Declined';

  @override
  String get companySellerPayments => 'Payments to confirm';

  @override
  String companyPayInfo(String date, String reference) {
    return '$date · ref $reference';
  }

  @override
  String get companyPayConfirm => 'Received';

  @override
  String get companyPayNotReceived => 'Not received';

  @override
  String companyPayConfirmTitle(String amount) {
    return 'Confirm you received $amount?';
  }

  @override
  String companyPayConfirmBody(String name) {
    return 'Paid by $name. Check your bank account first. It is applied to the earliest due invoices.';
  }

  @override
  String get companyPayConfirmedDone => 'Confirmed';

  @override
  String get companyPayDisputeTitle => 'Did not receive this payment?';

  @override
  String get companyPayDisputeHint => 'Say why, e.g. not in the account yet';

  @override
  String get companyPayDisputedDone => 'The company has been told';

  @override
  String get companyPayRecorded => 'To confirm';

  @override
  String get companyPayConfirmed => 'Confirmed';

  @override
  String get companyPayDisputed => 'Not received';

  @override
  String get companySellerStatements => 'Monthly statements';

  @override
  String companyStatementInvoices(int n) {
    return '$n invoice(s)';
  }

  @override
  String get companyStatementTotal => 'Total';

  @override
  String get companyStatementPaid => 'Paid';

  @override
  String get companyStatementDue => 'Outstanding';

  @override
  String get companySellerInvoices => 'Invoices';

  @override
  String get companySellerInvoicesEmpty => 'No invoices yet';

  @override
  String get companySellerPaymentRecords => 'Payment records';

  @override
  String get companySellerPaymentsEmpty => 'No payments recorded yet';

  @override
  String get companySellerNoMoney =>
      'The platform does not handle the money: companies pay you directly and this is only a record.';

  @override
  String get companyInvTitle => 'Invoice';

  @override
  String get companyInvNoNumber => '(no number yet)';

  @override
  String get companyInvDraft => 'Draft';

  @override
  String get companyInvSubmitted => 'Sent';

  @override
  String get companyInvMatched => 'Matches; waiting for approval';

  @override
  String get companyInvException => 'Does not match; company is checking';

  @override
  String get companyInvApproved => 'Approved';

  @override
  String get companyInvDisputed => 'Company has a question';

  @override
  String get companyInvPaid => 'Paid';

  @override
  String get companyInvVoid => 'Void';

  @override
  String get companyMatchOk => 'Matches';

  @override
  String get companyMatchPrice => 'Price higher than the order';

  @override
  String get companyMatchQty => 'More than the company received';

  @override
  String get companyMatchNotReceived => 'Not received by the company yet';

  @override
  String get companyMatchNotOrdered => 'Not on the purchase order';

  @override
  String get companyInvDraftHint => 'Check it, change the number to your own invoice number, then send it.';

  @override
  String get companyInvExceptionHint =>
      'It differs from the purchase order or what the company received. Their finance team will check; to change it, void it and issue a new one.';

  @override
  String companyInvDisputeHint(String reason) {
    return 'The company asks: $reason. Please void it and issue a new one.';
  }

  @override
  String get companyInvChangeNo => 'Change no.';

  @override
  String get companyInvNoTitle => 'Invoice number';

  @override
  String get companyInvNoHint => 'Your own invoice number';

  @override
  String get companyInvLines => 'Invoice lines';

  @override
  String companyInvLineQty(int qty, String price) {
    return '$qty × $price';
  }

  @override
  String get companyInvGoods => 'Goods';

  @override
  String get companyInvShipping => 'Delivery';

  @override
  String get companyInvTax => 'Tax';

  @override
  String get companyInvTotal => 'Total';

  @override
  String get companyInvDate => 'Invoice date';

  @override
  String get companyInvDue => 'Due date';

  @override
  String companyInvDueOn(String date) {
    return 'due $date';
  }

  @override
  String get companyInvPaidAmount => 'Paid';

  @override
  String get companyInvSubmit => 'Send invoice';

  @override
  String get companyInvSubmittedDone => 'Invoice sent';

  @override
  String get companyInvVoidTitle => 'Void this invoice?';

  @override
  String get companyInvVoidHint => 'Reason, e.g. wrong quantity';

  @override
  String get companyInvVoided => 'Invoice voided';

  @override
  String get companyInvTerms => 'Payment terms';

  @override
  String get rfqKindQuotation => 'Open quotes';

  @override
  String get rfqKindSealed => 'Sealed quotes';

  @override
  String get rfqKindAuction => 'Timed auction';

  @override
  String get rfqStDraft => 'Draft';

  @override
  String get rfqStScheduled => 'Not started';

  @override
  String get rfqStOpen => 'Open';

  @override
  String get rfqStClosed => 'Closed';

  @override
  String get rfqStAwarded => 'Awarded';

  @override
  String get rfqStCancelled => 'Cancelled';

  @override
  String get rfqInvInvited => 'Invited';

  @override
  String get rfqInvViewed => 'Viewed';

  @override
  String get rfqInvDeclined => 'Declined';

  @override
  String get rfqInvQuoted => 'Quoted';

  @override
  String rfqLeftDays(int d, int h) {
    return '${d}d ${h}h';
  }

  @override
  String rfqLeftHours(int h, int m) {
    return '${h}h ${m}m';
  }

  @override
  String get rfqLeftDone => 'Closed';

  @override
  String rfqQty(int qty, String unit) {
    return '$qty $unit';
  }

  @override
  String rfqQtyPack(int qty, String unit, int pack) {
    return '$qty $unit ($pack per $unit)';
  }

  @override
  String rfqSellerTile(int n) {
    return 'Quote requests ($n)';
  }

  @override
  String rfqSellerTileCounters(int n) {
    return '$n counter-offer(s) waiting for you';
  }

  @override
  String get rfqSellerTileHint => 'Companies are asking you to quote. Tap to enter prices';

  @override
  String get rfqSellerTileNone => 'Nothing to do now. Tap to see past quotes';

  @override
  String get rfqSellerTitle => 'Quote requests';

  @override
  String get rfqTabOpen => 'To do';

  @override
  String get rfqTabSubmitted => 'Quoted';

  @override
  String get rfqTabClosed => 'Ended';

  @override
  String get rfqSellerEmptyOpen => 'No requests waiting for your quote';

  @override
  String get rfqSellerEmptySubmitted => 'No quotes awaiting a result';

  @override
  String get rfqSellerEmptyClosed => 'No finished requests yet';

  @override
  String rfqStartsAt(String time) {
    return 'Starts $time';
  }

  @override
  String rfqClosesAt(String time) {
    return 'Closes $time';
  }

  @override
  String rfqClosedAt(String time) {
    return 'Closed $time';
  }

  @override
  String rfqLineCount(int n) {
    return '$n item(s)';
  }

  @override
  String get rfqCounterWaiting => 'Counter-offer waiting';

  @override
  String rfqMyRankShort(int n) {
    return 'Rank $n';
  }

  @override
  String get rfqHasDraft => 'Draft not sent';

  @override
  String get rfqWon => 'Won';

  @override
  String get rfqLost => 'Not chosen';

  @override
  String rfqDeliverTo(String area) {
    return 'Deliver to $area';
  }

  @override
  String get rfqYouDeclined => 'You declined to quote for this request.';

  @override
  String get rfqClosesIn => 'Closes in';

  @override
  String get rfqSealedSellerHint =>
      'Sealed quotes: the company cannot see any price before the deadline. You can change yours until then.';

  @override
  String rfqNeededBy(String date) {
    return 'Needed by $date';
  }

  @override
  String rfqCreditWanted(int n) {
    return 'The company would like $n-day credit';
  }

  @override
  String get rfqYourPrices => 'Enter your prices';

  @override
  String get rfqItems => 'Items wanted';

  @override
  String get rfqAiCheck => 'AI filled this in for you. Please check every line before sending.';

  @override
  String get rfqShippingFee => 'Delivery fee';

  @override
  String get rfqLeadDays => 'Days to deliver';

  @override
  String get rfqGoods => 'Goods';

  @override
  String get rfqYourTotal => 'Your total';

  @override
  String get rfqHistory => 'Your quotes so far';

  @override
  String rfqRevision(int n) {
    return 'Quote $n';
  }

  @override
  String get rfqViaCounter => 'counter accepted';

  @override
  String rfqWanted(String qty) {
    return 'Wanted: $qty';
  }

  @override
  String rfqPricePer(String unit) {
    return 'Price per $unit';
  }

  @override
  String rfqLineTotal(String total) {
    return 'Line total $total';
  }

  @override
  String get rfqNoSupply => 'Cannot supply';

  @override
  String rfqPriceEach(String price, String unit) {
    return '$price / $unit';
  }

  @override
  String get rfqUpload => 'Upload quotation';

  @override
  String get rfqSubmit => 'Send quote';

  @override
  String get rfqSubmitAgain => 'Send new quote';

  @override
  String get rfqBidSent => 'Quote sent';

  @override
  String get rfqUploadTitle => 'Upload your quotation';

  @override
  String get rfqUploadHint =>
      'A photo, PDF or Excel file all work. AI fills in the prices first; nothing is sent until you check and send.';

  @override
  String get rfqUploadCamera => 'Take a photo';

  @override
  String get rfqUploadGallery => 'Choose from gallery';

  @override
  String get rfqUploadFile => 'Choose a file (PDF / Excel)';

  @override
  String get rfqAiDone => 'AI has filled it in. Please check';

  @override
  String get rfqAiNotConfigured => 'AI reading is not set up yet. Please enter the prices yourself';

  @override
  String get rfqAiFailed => 'Could not read it this time. Enter the prices yourself or try again';

  @override
  String get rfqAiBadFile => 'This file cannot be read (photos, PDF or Excel only, up to 10 MB)';

  @override
  String get rfqWithdrawTitle => 'Withdraw your quote?';

  @override
  String get rfqWithdrawBody => 'The company will no longer see your quote. You can quote again before the deadline.';

  @override
  String get rfqWithdraw => 'Withdraw quote';

  @override
  String get rfqWithdrawn => 'Quote withdrawn';

  @override
  String get rfqDeclineTitle => 'Not quoting for this one?';

  @override
  String get rfqDeclineBody => 'The company will be told you are not quoting this time.';

  @override
  String get rfqDecline => 'Not quoting';

  @override
  String get rfqDeclined => 'Noted: not quoting';

  @override
  String get rfqCounterTitle => 'The company sent a counter-offer';

  @override
  String get rfqCounterNewTotal => 'Total if you accept';

  @override
  String get rfqCounterExpires => 'Time left to reply';

  @override
  String get rfqCounterAccept => 'Accept';

  @override
  String get rfqCounterReject => 'Decline';

  @override
  String get rfqCounterAcceptTitle => 'Accept the counter-offer?';

  @override
  String rfqCounterAcceptBody(String total) {
    return 'Your quote will change to a total of $total.';
  }

  @override
  String get rfqCounterAccepted => 'Accepted — your quote is updated';

  @override
  String get rfqCounterRejectTitle => 'Decline the counter-offer';

  @override
  String get rfqCounterRejectHint => 'Reason, e.g. this is already our best price';

  @override
  String get rfqCounterRejected => 'Declined — your original quote stands';

  @override
  String get rfqCounterSentTag => 'Counter pending';

  @override
  String get rfqAuctionStartsIn => 'Auction starts in';

  @override
  String get rfqAuctionEndsIn => 'Auction ends in';

  @override
  String get rfqAuctionEnded => 'Auction ended. Waiting for the company to choose';

  @override
  String get rfqMyRank => 'My rank';

  @override
  String get rfqNoBidYet => 'No bid yet';

  @override
  String get rfqBestNow => 'Lowest total now';

  @override
  String get rfqMyBid => 'My bid';

  @override
  String rfqNextMax(String amount) {
    return 'Your next bid can be at most $amount';
  }

  @override
  String rfqRuleDrop(String pct) {
    return 'Each bid must drop at least $pct%.';
  }

  @override
  String get rfqRuleBeatBest => 'It must also beat the lowest bid.';

  @override
  String rfqRuleExtend(int n) {
    return 'A bid in the last $n min extends the auction by $n min.';
  }

  @override
  String get rfqBidFirst => 'Place bid';

  @override
  String get rfqBidLower => 'Bid lower';

  @override
  String rfqBidConfirmTitle(String total) {
    return 'Bid $total?';
  }

  @override
  String get rfqBidConfirmBody => 'A bid cannot be withdrawn — you can only bid lower.';

  @override
  String get rfqBidPlaced => 'Bid placed';

  @override
  String rfqBidPlacedRank(int n) {
    return 'Bid placed — you are now rank $n';
  }

  @override
  String get rfqBidExtended => 'The end time was extended.';

  @override
  String rfqErrTooHigh(String amount) {
    return 'Your price must be lower: at most $amount';
  }

  @override
  String get rfqErrNotLowest => 'Your total must be lower than the current lowest';

  @override
  String get rfqErrIncomplete => 'Some lines have no price (mark items you cannot supply)';

  @override
  String get rfqErrAuctionLines => 'Every line needs a price in an auction';

  @override
  String get rfqErrNotLive => 'The auction is not running';

  @override
  String get rfqErrClosed => 'This request has closed';

  @override
  String get rfqErrCounter => 'This counter-offer can no longer be answered';

  @override
  String rfqResultWon(String po) {
    return 'You won! Purchase order $po is in your orders.';
  }

  @override
  String rfqResultWonLines(String lines, String po) {
    return 'You won line(s) $lines. Purchase order $po is in your orders.';
  }

  @override
  String get rfqResultLost => 'The company chose another supplier this time. Thank you for quoting.';

  @override
  String get rfqResultCancelled => 'The company cancelled this request.';

  @override
  String get rfqOpenOrder => 'Open order';

  @override
  String rfqCompanyTile(int n) {
    return 'RFQs ($n)';
  }

  @override
  String rfqCompanyTileToAward(int n) {
    return '$n closed, waiting to be awarded';
  }

  @override
  String get rfqCompanyTileHint => 'See quote progress and results';

  @override
  String get rfqCompanyTitle => 'RFQs';

  @override
  String get rfqCompanyWebHint =>
      'This shows progress and results. Create RFQs, compare quotes and award on the procurement website.';

  @override
  String get rfqCompanyEmpty => 'No RFQs yet';

  @override
  String rfqQuotesOf(int n, int m) {
    return '$n of $m quoted';
  }

  @override
  String get rfqAwardPending => 'Award awaiting approval';

  @override
  String rfqAwardApproved(String names, String total) {
    return 'Awarded to $names, $total in total.';
  }

  @override
  String rfqAwardRejected(String pr) {
    return 'Award requisition $pr was not approved; a new choice is needed.';
  }

  @override
  String rfqAwardWaiting(String pr, String total) {
    return 'Award requisition $pr ($total) is awaiting approval.';
  }

  @override
  String get rfqOpenRequisition => 'Open';

  @override
  String get rfqInvited => 'Wholesalers invited';

  @override
  String get rfqQuoted => 'Quoted';

  @override
  String get rfqDeclinedCount => 'Declined';

  @override
  String get rfqClosedOn => 'Closed at';

  @override
  String get rfqNeededByLabel => 'Needed by';

  @override
  String get rfqSealedCompanyHint => 'Sealed quotes: prices are hidden until the deadline.';

  @override
  String get rfqPricesAdminOnly => 'Prices are visible to company admins and finance only.';

  @override
  String rfqAwardedTo(String name) {
    return 'Awarded to $name';
  }

  @override
  String get rfqSuppliers => 'Wholesalers';
}
