// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class L10nEn extends L10n {
  L10nEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'JB Wholesale · Procurement';

  @override
  String get language => 'Language';

  @override
  String get signOut => 'Sign out';

  @override
  String get retry => 'Try again';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get saved => 'Saved';

  @override
  String get confirm => 'OK';

  @override
  String get edit => 'Edit';

  @override
  String get back => 'Back';

  @override
  String copied(String text) {
    return 'Copied: $text';
  }

  @override
  String get demoBanner => 'Demo mode: sample data, nothing is saved to the server';

  @override
  String get errNetwork => 'Cannot reach the server, please check your connection';

  @override
  String get errAuth => 'Wrong code, or your login has expired';

  @override
  String get errNotAllowed => 'Not allowed (your role cannot do this)';

  @override
  String get errRoleMismatch => 'A wholesaler account cannot be a company member';

  @override
  String get errCompanyNotFound => 'Company not found';

  @override
  String get errCompanySuspended => 'The company is suspended, please contact our support';

  @override
  String get errPlanInactive => 'The company plan is inactive, please pay first';

  @override
  String get errPlanFeature => 'Your plan does not include this feature';

  @override
  String errPlanLimitSites(String max) {
    return 'Your plan allows up to $max sites, please upgrade';
  }

  @override
  String errPlanLimitUsers(String max) {
    return 'Your plan allows up to $max users (members + invites), please upgrade';
  }

  @override
  String get errLastAdmin => 'The company needs at least one admin';

  @override
  String get errSiteOpenDocuments => 'This site still has open orders and cannot be archived';

  @override
  String get errNotFound => 'Not found (someone may have changed it)';

  @override
  String get errAlreadyMember => 'This number is already a member';

  @override
  String get errSsmRegistered => 'This SSM number is already registered';

  @override
  String get errInvalidZone => 'Please choose a delivery zone';

  @override
  String get errInvalidValue => 'Something is not valid, please check';

  @override
  String get errNothingDue => 'Nothing to pay';

  @override
  String get errPaymentNotConfigured => 'Online payment is not available yet, please pay by bank transfer';

  @override
  String get errGateway => 'The payment gateway is unavailable, please try again later';

  @override
  String get errTooManyPayments => 'Too many payment pages, please wait';

  @override
  String get errUseRequisition => 'Company sites order through requisitions';

  @override
  String errUnknown(String code) {
    return 'Something went wrong ($code)';
  }

  @override
  String get loginTitle => 'Procurement sign in';

  @override
  String get loginSubtitle =>
      'Sign in with your phone number and a code. Company members and new companies (register after signing in) are welcome.';

  @override
  String get phoneLabel => 'Phone number';

  @override
  String get phoneInvalid => 'Please enter a Malaysian mobile number, e.g. 012-345 6789';

  @override
  String get sendCode => 'Send code';

  @override
  String get otpTitle => 'Enter the code';

  @override
  String otpSentTo(String phone) {
    return 'Code sent to $phone';
  }

  @override
  String get otpLogin => 'Sign in';

  @override
  String get otpResend => 'Resend';

  @override
  String otpResendIn(int seconds) {
    return 'Resend in ${seconds}s';
  }

  @override
  String get changePhone => 'Change number';

  @override
  String get loadingContext => 'Loading…';

  @override
  String get deniedTitle => 'This is a wholesaler account';

  @override
  String get deniedBody => 'The procurement web app is for company staff. Wholesalers please use the mobile app.';

  @override
  String get regTitle => 'Register a company';

  @override
  String get regSubtitle =>
      'You are not a member of any company yet. Register one (you become its admin), or ask your company admin to invite your phone number.';

  @override
  String get regAnotherSubtitle => 'Register another company (you become its admin).';

  @override
  String get regName => 'Company name';

  @override
  String get regType => 'Company type';

  @override
  String get regRegion => 'Region';

  @override
  String get regSsm => 'SSM number (optional)';

  @override
  String get regSsmHelp => 'A company can register once and gets one trial';

  @override
  String get regBillingEmail => 'Billing email';

  @override
  String get regFirstSite => 'First site';

  @override
  String get regFirstSiteHelp => 'Where goods are delivered (you can add more later)';

  @override
  String get regNameRequired => 'Please enter the company name';

  @override
  String get regZoneRequired => 'Please choose the site delivery zone';

  @override
  String get regSubmit => 'Register company';

  @override
  String get regTrialNote =>
      'New companies get a 30-day trial with all Pro features. A phone number or SSM that already had a trial pays the first period first.';

  @override
  String get registerAnother => 'Register another company';

  @override
  String get switchCompany => 'Switch company';

  @override
  String get navHome => 'Home';

  @override
  String get navBrowse => 'Compare prices';

  @override
  String get navSites => 'Sites';

  @override
  String get navMembers => 'Members';

  @override
  String get navBilling => 'Plan & billing';

  @override
  String get navInbox => 'Inbox';

  @override
  String get navCompany => 'Company profile';

  @override
  String homeRoles(String roles) {
    return 'My roles: $roles';
  }

  @override
  String get homeSuspended =>
      'The company is suspended: changes are blocked and sites cannot see prices. Please contact support.';

  @override
  String homeTrial(String date) {
    return 'On trial until $date';
  }

  @override
  String homeActive(String plan, String date) {
    return '$plan, active until $date';
  }

  @override
  String homePastDue(String date) {
    return 'Invoice overdue, grace period until $date';
  }

  @override
  String get homeLapsed => 'Plan inactive: sites cannot see prices, please pay';

  @override
  String get homeManagePlan => 'Plan & billing';

  @override
  String get homePlanManaged => 'The plan is managed by your company admin / finance';

  @override
  String get homePendingApprovals => 'Waiting for my approval';

  @override
  String get homeComingSoon => 'Requisitions and approvals coming soon';

  @override
  String homeOpenInvites(int count) {
    return '$count invites pending';
  }

  @override
  String get homeUnread => 'Unread notifications';

  @override
  String get homeQuickActions => 'Shortcuts';

  @override
  String get homeMySites => 'My sites';

  @override
  String get browseHint =>
      'Pick a site: delivery zone and shipping follow that site. The same item from several wholesalers is grouped and sorted by price per piece.';

  @override
  String get browseSite => 'Site';

  @override
  String get browseSearch => 'Search items or wholesalers';

  @override
  String get browseNoSite => 'No sites yet: add a site to compare prices';

  @override
  String get browseEmpty => 'No items deliver to this site';

  @override
  String get browsePricesHidden => 'The company plan is inactive: prices are hidden. Please pay first.';

  @override
  String browseCompareCount(String name, int count) {
    return '$name ($count offers)';
  }

  @override
  String browsePack(String unit, int count) {
    return '$count pcs / $unit';
  }

  @override
  String get browsePriceHidden => 'Price hidden';

  @override
  String browsePerPiece(String sen) {
    return '$sen sen each';
  }

  @override
  String browseMinQty(int qty) {
    return 'Min. $qty';
  }

  @override
  String browseShipping(String fee, int days) {
    return 'Shipping $fee, $days days';
  }

  @override
  String get browseOutOfStock => 'Out of stock';

  @override
  String get browseCheapest => 'Cheapest';

  @override
  String get sitesHint => 'Each site has its own delivery zone, address and shipping fees.';

  @override
  String sitesLimit(int count, int max) {
    return '($count of $max)';
  }

  @override
  String get sitesAdd => 'Add site';

  @override
  String get sitesEdit => 'Edit site';

  @override
  String get sitesAdded => 'Site added';

  @override
  String get sitesArchive => 'Archive';

  @override
  String get sitesArchived => 'Site archived';

  @override
  String get sitesArchivedTag => 'Archived';

  @override
  String sitesArchiveTitle(String name) {
    return 'Archive \"$name\"?';
  }

  @override
  String get sitesArchiveBody => 'The site can no longer order (history is kept) and stops counting towards your plan.';

  @override
  String get sitesEmpty => 'You have no sites yet';

  @override
  String get sitesEmptyAdmin => 'No sites yet, tap \"Add site\"';

  @override
  String get siteName => 'Site name';

  @override
  String get siteZone => 'Delivery zone';

  @override
  String get siteAddress => 'Address';

  @override
  String get siteContact => 'Contact person';

  @override
  String get sitePhone => 'Site phone';

  @override
  String get siteCode => 'Site code (e.g. KL01)';

  @override
  String get siteCostCenter => 'Cost centre';

  @override
  String get siteRequired => 'Please enter a site name and zone';

  @override
  String get membersHint => 'Roles decide what people can do; members without all sites only manage the chosen sites.';

  @override
  String membersLimit(int max) {
    return '(plan allows $max users)';
  }

  @override
  String get membersTitle => 'Members';

  @override
  String get membersInvite => 'Invite member';

  @override
  String membersEdit(String name) {
    return 'Edit $name';
  }

  @override
  String get membersInvited =>
      'Invited: the number joins automatically after signing in (existing accounts are added now)';

  @override
  String get membersRoles => 'Roles (choose one or more)';

  @override
  String get membersAllSites => 'All sites';

  @override
  String get membersAllSitesForced => 'Admin and finance always see all sites';

  @override
  String get membersActive => 'Active';

  @override
  String get membersInactive => 'Inactive';

  @override
  String get membersRemove => 'Remove';

  @override
  String membersRemoveTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get membersRemoveBody => 'They will no longer see this company. Their past records are kept.';

  @override
  String get membersRemoved => 'Removed';

  @override
  String get membersInvites => 'Pending invites';

  @override
  String get membersNoInvites => 'None';

  @override
  String get membersInviteExpired => 'Expired';

  @override
  String membersInviteUntil(String time) {
    return 'Valid until $time';
  }

  @override
  String get membersCancelInvite => 'Cancel invite';

  @override
  String get membersInviteCancelled => 'Invite cancelled';

  @override
  String get membersInviteHelp =>
      'Invites last 14 days. The person joins automatically when they sign in with that phone number.';

  @override
  String get membersSendInvite => 'Send invite';

  @override
  String get membersRoleRequired => 'Choose at least one role';

  @override
  String get membersSiteRequired => 'Choose the sites, or turn on \"All sites\"';

  @override
  String get roleAdmin => 'Admin';

  @override
  String get roleApprover => 'Approver';

  @override
  String get roleFinance => 'Finance';

  @override
  String get roleRequester => 'Requester';

  @override
  String get roleAdminHelp => 'Company profile, sites, members, plan; sees everything';

  @override
  String get roleApproverHelp => 'Approves requisitions for their sites';

  @override
  String get roleFinanceHelp => 'Invoices, payments, matching; sees everything';

  @override
  String get roleRequesterHelp => 'Raises requisitions and receives goods (own sites)';

  @override
  String get typeCorporate => 'Corporate';

  @override
  String get typeFactory => 'Factory';

  @override
  String get typeHotel => 'Hotel';

  @override
  String get typeRestaurantChain => 'Restaurant chain';

  @override
  String get typeGlc => 'GLC';

  @override
  String get typeOther => 'Other';

  @override
  String get subTrialing => 'On trial';

  @override
  String get subActive => 'Active';

  @override
  String get subPastDue => 'Overdue';

  @override
  String get subLapsed => 'Inactive';

  @override
  String get subNone => 'No plan';

  @override
  String get cycleMonthly => 'Monthly';

  @override
  String get cycleAnnual => 'Annual';

  @override
  String get perMonth => '/ month';

  @override
  String get perYear => '/ year';

  @override
  String get planTrial => 'Trial';

  @override
  String get planStarter => 'Starter';

  @override
  String get planPro => 'Pro';

  @override
  String get planEnterprise => 'Enterprise';

  @override
  String get featRequisitions => 'Requisitions & approvals';

  @override
  String get featMultiTier => 'Multi-level approvals';

  @override
  String get featBudgets => 'Budgets';

  @override
  String get featRfq => 'Requests for quotation';

  @override
  String get featReverseAuction => 'Reverse auctions';

  @override
  String get featAiInsights => 'AI approval assistant';

  @override
  String get featAiSpend => 'AI spend analysis';

  @override
  String get featStatements => 'Statements & matching';

  @override
  String get billingHint =>
      'Prices are locked to your account: renew on time and the price stays. Plan changes start next period.';

  @override
  String get billingCurrent => 'Current plan';

  @override
  String get billingCustomPrice => 'Custom price';

  @override
  String get billingUntil => 'Until';

  @override
  String get billingLocked => 'Locked price';

  @override
  String get billingLimits => 'Limits';

  @override
  String billingLimitsValue(String sites, String users) {
    return '$sites sites · $users users';
  }

  @override
  String get billingNext => 'Next period';

  @override
  String get billingNoAccess => 'Not active: sites cannot see prices. Pay the invoice to restore.';

  @override
  String get billingPlans => 'Plans';

  @override
  String get billingQuote => 'Quoted (contact us)';

  @override
  String get billingContactUs => 'For Enterprise please contact us; our team sets it up';

  @override
  String get billingChoose => 'Choose';

  @override
  String billingChooseTitle(String plan) {
    return 'Switch to $plan?';
  }

  @override
  String billingChooseBody(String price, String per) {
    return 'From next period, $price $per (price locked today).';
  }

  @override
  String get billingPlanChanged => 'Plan updated';

  @override
  String get billingCurrentTag => 'Current';

  @override
  String get billingNextTag => 'Next period';

  @override
  String get billingInvoices => 'Invoices';

  @override
  String get billingNoInvoices => 'No invoices yet';

  @override
  String billingDue(String date) {
    return 'Due $date';
  }

  @override
  String billingPaidAt(String time) {
    return 'Paid $time';
  }

  @override
  String get billingPay => 'Pay';

  @override
  String billingPayTitle(String no) {
    return 'Pay invoice $no';
  }

  @override
  String billingPayAmount(String amount) {
    return 'Amount $amount (calculated by the server)';
  }

  @override
  String get billingPayOpened => 'The payment page opened in a new tab (FPX, DuitNow, card). Come back here when done.';

  @override
  String get billingPayOpenThis => 'Please open this payment page (FPX, DuitNow, card):';

  @override
  String get billingPaidRefresh => 'I have paid, refresh';

  @override
  String get billingBankNote => 'You can also pay by bank transfer (quote the invoice number); our team marks it paid.';

  @override
  String get billingPayments => 'Payments';

  @override
  String get billingNoPayments => 'No payments yet';

  @override
  String get invIssued => 'Due';

  @override
  String get invOverdue => 'Overdue';

  @override
  String get invPaid => 'Paid';

  @override
  String get invVoid => 'Void';

  @override
  String get payPending => 'Pending';

  @override
  String get payPaid => 'Paid';

  @override
  String get payFailed => 'Failed';

  @override
  String get payRefunded => 'Refunded';

  @override
  String get inboxHint => 'Your notifications (whether or not the push arrived)';

  @override
  String get inboxEmpty => 'No notifications';

  @override
  String get inboxMarkAll => 'Mark all read';

  @override
  String get inboxAllRead => 'All marked read';

  @override
  String get inboxUnread => 'New';

  @override
  String get inboxGeneric => 'Notification';

  @override
  String inboxInvoiceIssued(String no) {
    return 'Plan invoice $no';
  }

  @override
  String inboxInvoiceIssuedBody(String amount, String date) {
    return 'Amount $amount, due $date';
  }

  @override
  String inboxInvoiceOverdue(String no) {
    return 'Plan invoice $no is overdue';
  }

  @override
  String inboxInvoiceOverdueBody(String amount, String date) {
    return 'Amount $amount, grace period until $date';
  }

  @override
  String get inboxTrialEnding => 'Trial ending soon';

  @override
  String inboxTrialEndingBody(String date) {
    return 'Ends $date, please choose a plan';
  }

  @override
  String inboxTrialEndingChosen(String date) {
    return 'Ends $date, your chosen plan continues after';
  }

  @override
  String inboxPaid(String amount) {
    return 'Payment received $amount';
  }

  @override
  String inboxPaidBody(String no) {
    return 'Invoice $no paid, thank you!';
  }

  @override
  String get companyHint => 'Details used for invoices and e-Invoice.';

  @override
  String get companyReadOnly => 'Only admins can change this.';

  @override
  String get companyLegalName => 'Legal name (as in SSM)';

  @override
  String get companyTin => 'Tax ID (TIN)';

  @override
  String get companySst => 'SST number';

  @override
  String get companyBillingContact => 'Billing contact';

  @override
  String get companyBillingAddress => 'Billing address';

  @override
  String get companyPhone => 'Company phone';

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
  String get colCode => 'Code';

  @override
  String get colStatus => 'Status';

  @override
  String get colRoles => 'Roles';

  @override
  String get colSites => 'Sites';

  @override
  String get colInvoice => 'Invoice no.';

  @override
  String get colAmount => 'Amount';

  @override
  String get colDue => 'Due / paid';

  @override
  String get colTime => 'Time';

  @override
  String get colMethod => 'Method';

  @override
  String get colExpires => 'Valid until';

  @override
  String get colSupplier => 'Supplier · product';

  @override
  String get colPack => 'Pack';

  @override
  String get colPrice => 'Price';

  @override
  String get colPerPiece => 'Per piece';

  @override
  String get colMinQty => 'Min. order';

  @override
  String get colShipping => 'Delivery';

  @override
  String get statusInUse => 'Active';

  @override
  String get homeOverview => 'Overview';

  @override
  String get navRequisitions => 'Requisitions';

  @override
  String get navApprovals => 'Approvals';

  @override
  String get navPurchaseOrders => 'Purchase orders';

  @override
  String get navRules => 'Approval rules';

  @override
  String get navBudgets => 'Budgets';

  @override
  String get open => 'Open';

  @override
  String get remove => 'Remove';

  @override
  String get filterAll => 'All';

  @override
  String get filterMine => 'Mine';

  @override
  String get filterEnded => 'Rejected / cancelled';

  @override
  String get colSite => 'Site';

  @override
  String get colRequester => 'Requester';

  @override
  String get colItem => 'Item';

  @override
  String get colQty => 'Qty';

  @override
  String get colRequisition => 'Requisition';

  @override
  String get colSubmitted => 'Submitted';

  @override
  String get colPoNo => 'PO no.';

  @override
  String get colIssued => 'Sent';

  @override
  String get homeNotApprover => 'You are not an approver';

  @override
  String get homeMyRequisitions => 'My open requisitions';

  @override
  String get homeOpenPos => 'Purchase orders on the way';

  @override
  String get browseAdd => 'Add to requisition';

  @override
  String browseAdded(String name) {
    return 'Added to requisition: $name';
  }

  @override
  String get browseOpenDraft => 'View';

  @override
  String get reqDraft => 'Draft';

  @override
  String get reqPending => 'Awaiting approval';

  @override
  String get reqReturned => 'Returned';

  @override
  String get reqRejected => 'Rejected';

  @override
  String get reqApproved => 'Approved';

  @override
  String get reqPartiallyOrdered => 'Partly ordered';

  @override
  String get reqOrdered => 'Ordered';

  @override
  String get reqClosed => 'Closed';

  @override
  String get reqCancelled => 'Cancelled';

  @override
  String reqPendingStep(int step, int total) {
    return 'Awaiting approval (step $step of $total)';
  }

  @override
  String get poIssued => 'Sent, awaiting supplier';

  @override
  String get poAcknowledged => 'Confirmed by supplier';

  @override
  String get poPartiallyReceived => 'Partly received';

  @override
  String get poReceived => 'Received';

  @override
  String get poClosed => 'Closed';

  @override
  String get poCancelled => 'Cancelled';

  @override
  String poSupplier(String status) {
    return 'Supplier: $status';
  }

  @override
  String get orderPending => 'Pending';

  @override
  String get orderConfirmed => 'Confirmed';

  @override
  String get orderOutOfStock => 'Out of stock';

  @override
  String get orderDelivering => 'Out for delivery';

  @override
  String get orderDelivered => 'Delivered';

  @override
  String get orderCancelled => 'Cancelled';

  @override
  String get lineOpen => 'Not ordered yet';

  @override
  String get lineSourcing => 'Needs quotation';

  @override
  String get lineOrdered => 'Ordered';

  @override
  String get lineCancelled => 'Cancelled';

  @override
  String get lineNoSupplier => 'No supplier yet';

  @override
  String get lineNoPrice => 'No price';

  @override
  String get lineFreeText => 'Not in catalogue';

  @override
  String lineNo(int n) {
    return 'Line $n';
  }

  @override
  String get sevHigh => 'High';

  @override
  String get sevMedium => 'Medium';

  @override
  String get sevLow => 'Note';

  @override
  String get decPending => 'Pending';

  @override
  String get decApproved => 'Approved';

  @override
  String get decRejected => 'Rejected';

  @override
  String get decReturned => 'Returned';

  @override
  String get decSkipped => 'Skipped';

  @override
  String get probUnavailable => 'No longer available';

  @override
  String get probNotDelivering => 'Does not deliver here';

  @override
  String get probLocked => 'Price hidden';

  @override
  String get probOutOfStock => 'Out of stock';

  @override
  String get probBelowMinQty => 'Below minimum quantity';

  @override
  String probBelowMinQtyN(int qty) {
    return 'Min. $qty';
  }

  @override
  String get probBelowMinOrder => 'Below minimum order';

  @override
  String get probUnknown => 'Problem';

  @override
  String get requisitionsHint =>
      'Staff raise requisitions; once approved under your rules they become purchase orders to suppliers.';

  @override
  String get requisitionsEmpty => 'No requisitions';

  @override
  String get requisitionsEmptyNew => 'No requisitions. Press \"New requisition\", or add items from the Compare page.';

  @override
  String get reqNew => 'New requisition';

  @override
  String get reqNewHelp =>
      'Choose the site to deliver to. Then pick items on the Compare page, or add items not in the catalogue.';

  @override
  String get reqDeliverTo => 'Deliver to';

  @override
  String get reqTitleLabel => 'Title (optional)';

  @override
  String reqLineCount(int count) {
    return '$count lines';
  }

  @override
  String get reqNotSubmitted => 'Not submitted';

  @override
  String flagsHigh(int count) {
    return '$count to check';
  }

  @override
  String flagsSome(int count) {
    return '$count notes';
  }

  @override
  String get goApprove => 'Review';

  @override
  String get approvalsHint =>
      'Requisitions waiting for you, oldest first. Open one to see what the system found, then decide.';

  @override
  String get approvalsEmpty => 'Nothing is waiting for your approval';

  @override
  String reqSubtitle(String site, String requester) {
    return '$site · requested by $requester';
  }

  @override
  String reqWaitingFor(int step, int total, String who) {
    return 'Step $step of $total · waiting for: $who';
  }

  @override
  String get reqHasProblems => 'Some lines have problems (see the red tags); fix them before submitting';

  @override
  String get reqEmpty => 'Nothing here yet: pick items or add one not in the catalogue';

  @override
  String get reqApprovedIssue => 'Approved; purchase orders can be sent';

  @override
  String get reqPartiallyHint =>
      'Some lines are not ordered yet (awaiting quotation, or the supplier could not be ordered)';

  @override
  String reqInclShipping(String amount) {
    return 'incl. delivery $amount';
  }

  @override
  String get reqSubmit => 'Submit for approval';

  @override
  String reqSubmittedPending(int steps) {
    return 'Submitted; $steps approval step(s)';
  }

  @override
  String get reqSubmittedAuto => 'Small amount with nothing to check: approved automatically';

  @override
  String get approve => 'Approve';

  @override
  String get returnForChanges => 'Return for changes';

  @override
  String get reject => 'Reject';

  @override
  String get issuePo => 'Send purchase orders';

  @override
  String get cancelReq => 'Cancel requisition';

  @override
  String approveTitle(String no) {
    return 'Approve $no?';
  }

  @override
  String get approveComment => 'Comment (optional)';

  @override
  String get approveHighWarning => 'This requisition has high-severity findings. Please read the assistant first.';

  @override
  String get approved => 'Approved';

  @override
  String returnTitle(String no) {
    return 'Return $no?';
  }

  @override
  String rejectTitle(String no) {
    return 'Reject $no?';
  }

  @override
  String get reasonLabel => 'Reason';

  @override
  String get reasonRequired => 'Please give a reason';

  @override
  String get returnHelp => 'The requester is notified and can fix and resubmit.';

  @override
  String get rejectHelp => 'This ends the requisition; the requester is notified.';

  @override
  String get returned => 'Returned';

  @override
  String get rejected => 'Rejected';

  @override
  String returnedBecause(String reason) {
    return 'Returned for changes: $reason';
  }

  @override
  String rejectedBecause(String reason) {
    return 'Rejected: $reason';
  }

  @override
  String cancelReqTitle(String no) {
    return 'Cancel $no?';
  }

  @override
  String get cancelReqBody => 'This cannot be undone.';

  @override
  String get reqCancelledDone => 'Cancelled';

  @override
  String issueDone(int count) {
    return 'Sent $count purchase order(s).';
  }

  @override
  String issueSkipped(String supplier, String reason) {
    return '$supplier was not ordered ($reason).';
  }

  @override
  String get issueReapproval => 'Prices went up beyond the approved total: sent back for approval.';

  @override
  String get reqNeededBy => 'Needed by';

  @override
  String get reqNeededByNone => 'Not set';

  @override
  String get reqSubmittedAt => 'Submitted';

  @override
  String get reqRule => 'Rule';

  @override
  String get reqNote => 'Note';

  @override
  String get reqLines => 'Items';

  @override
  String get reqNoLines => 'No items yet';

  @override
  String get reqAddProduct => 'Pick items';

  @override
  String get reqAddFreeText => 'Add item not in catalogue';

  @override
  String get reqEditHeader => 'Edit title, date and note';

  @override
  String reqUnpriced(int count) {
    return '$count line(s) have no price: not in the total; a quotation is needed after approval.';
  }

  @override
  String reqGroupShort(String supplier, String amount) {
    return '$supplier: $amount short of the minimum order';
  }

  @override
  String get qtyLess => 'One less (removes the last one)';

  @override
  String get qtyMore => 'One more';

  @override
  String get freeTextHelp =>
      'Describe items you cannot find on the platform. The estimate is optional: you ask for quotations after approval.';

  @override
  String get freeTextDesc => 'What you need (brand, spec)';

  @override
  String get freeTextUnit => 'Unit';

  @override
  String get freeTextPrice => 'Estimated price per unit (optional)';

  @override
  String get freeTextNeedDesc => 'Please describe the item';

  @override
  String get freeTextNeedQty => 'Quantity must be 1 to 100000';

  @override
  String get freeTextBadPrice => 'Price not understood (e.g. 12.50)';

  @override
  String get approvalSteps => 'Approval';

  @override
  String stepLine(int n, String who) {
    return 'Step $n: $who';
  }

  @override
  String stepNo(int n) {
    return 'Step $n';
  }

  @override
  String get stepCurrent => 'Waiting at this step';

  @override
  String get stepWaiting => 'Not yet';

  @override
  String get stepAuto => 'Approved automatically by rule';

  @override
  String get timeline => 'History';

  @override
  String get actorSystem => 'System';

  @override
  String get evCreate => 'Draft created';

  @override
  String get evSubmit => 'Submitted for approval';

  @override
  String get evSubmitAuto => 'Submitted and approved automatically';

  @override
  String get evApprove => 'Step approved';

  @override
  String get evApproveFinal => 'Approved';

  @override
  String get evReturn => 'Returned for changes';

  @override
  String get evReject => 'Rejected';

  @override
  String get evCancel => 'Cancelled';

  @override
  String get evIssue => 'Purchase orders sent';

  @override
  String get evReapproval => 'Prices went up; approval restarted';

  @override
  String get assistantTitle => 'Approval assistant';

  @override
  String get assistantHint => 'Found by fixed system rules. The decision is yours.';

  @override
  String get assistantNoFlags => 'Nothing to check was found';

  @override
  String get assistantAutoBlocked =>
      'The amount is within auto-approval, but a high-severity finding means a person must approve.';

  @override
  String budgetAfterLeft(String amount, String left) {
    return 'This month\'s budget $amount; $left left after this';
  }

  @override
  String budgetAfterOver(String amount, String over) {
    return 'This month\'s budget $amount; this would exceed it by $over';
  }

  @override
  String get flagSplit => 'Possible split';

  @override
  String flagSplitBody(int count, String list, String combined, String limit) {
    return '$count related requisition(s) within 72 hours: $list. Together $combined, above the approval limit of $limit.';
  }

  @override
  String get flagOverBudget => 'Over budget';

  @override
  String flagOverBudgetBody(String amount, String used, String over) {
    return 'Budget $amount, used or committed $used; this would exceed it by $over.';
  }

  @override
  String get flagAboveBenchmark => 'Price above market';

  @override
  String flagAboveBenchmarkBody(String price, String median, String pct) {
    return '$price sen each; market median $median sen; $pct% higher.';
  }

  @override
  String get flagAboveLastPaid => 'Dearer than last time';

  @override
  String flagAboveLastPaidBody(String price, String date, String last, String pct) {
    return '$price sen each; last paid $last sen on $date; $pct% higher.';
  }

  @override
  String get flagCheaper => 'Cheaper elsewhere';

  @override
  String flagCheaperBody(String supplier, String best, String chosen, String pct) {
    return '$supplier lists $best sen each, $pct% below the chosen $chosen sen.';
  }

  @override
  String get flagUnusualQty => 'Unusually large quantity';

  @override
  String flagUnusualQtyBody(int qty, int count, int median) {
    return '$qty pieces this time; usually $median (median of $count orders).';
  }

  @override
  String get flagNewSupplier => 'New supplier';

  @override
  String flagNewSupplierBody(String supplier) {
    return 'The company has not bought from $supplier before.';
  }

  @override
  String get flagFreeText => 'Lines without a price';

  @override
  String flagFreeTextBody(int count) {
    return '$count line(s) have no price and need a quotation first.';
  }

  @override
  String get aiTitle => 'AI summary';

  @override
  String aiSuggests(String what) {
    return 'AI suggests: $what';
  }

  @override
  String get aiApprove => 'approve';

  @override
  String get aiReview => 'take a closer look';

  @override
  String get aiReject => 'do not approve';

  @override
  String get aiYouDecide => 'A suggestion only; you decide';

  @override
  String get aiWriting => 'AI is writing the summary…';

  @override
  String get aiPending => 'AI is still writing. Check again shortly.';

  @override
  String get aiAgain => 'Analyse again';

  @override
  String get aiNotConfigured => 'AI summary is not set up yet (the findings above still apply)';

  @override
  String get aiTooMany => 'Too many AI summaries; try again later';

  @override
  String get aiFailed => 'The AI summary failed; try again later (the findings above still apply)';

  @override
  String get aiNotInPlan => 'Your plan does not include AI summaries (the findings above are still shown)';

  @override
  String get purchaseOrdersHint =>
      'After approval each supplier gets one purchase order. On their side it is a normal order to confirm and deliver.';

  @override
  String get purchaseOrdersEmpty => 'No purchase orders';

  @override
  String poSubtitle(String supplier, String site) {
    return '$supplier → $site';
  }

  @override
  String get poCancel => 'Cancel purchase order';

  @override
  String poCancelTitle(String no) {
    return 'Cancel $no?';
  }

  @override
  String get poCancelHelp =>
      'The supplier is told it is cancelled. The lines go back to \"not ordered\" so you can order elsewhere.';

  @override
  String get poCancelDone => 'Purchase order cancelled';

  @override
  String get poOrderNo => 'Order no.';

  @override
  String get poIssuedBy => 'Sent by';

  @override
  String get poTerms => 'Payment';

  @override
  String get poCod => 'Cash on delivery';

  @override
  String poCreditDays(int days) {
    return '$days days credit';
  }

  @override
  String get poExpected => 'Expected delivery';

  @override
  String get poSupplierDelivered => 'Supplier marked delivered';

  @override
  String get poClosedOos => 'Supplier out of stock';

  @override
  String get poReceivingLater => 'Receiving, invoices and matching come in the next release.';

  @override
  String get poProgress => 'Supplier progress';

  @override
  String get rulesHint =>
      'When a requisition is submitted, the first rule (top to bottom) whose conditions all match decides who approves. If none match: one step, by an approver.';

  @override
  String get rulesEmpty => 'No rules yet: every requisition needs one approval by an approver.';

  @override
  String get rulesFooter =>
      'Requesters cannot approve their own requisitions; one person can approve only one step per requisition. Nothing is auto-approved when there is a high-severity finding.';

  @override
  String get rulesSingleTier => 'Your plan allows one step per rule.';

  @override
  String get rulesSaved => 'Rules saved';

  @override
  String get ruleAdd => 'Add rule';

  @override
  String get ruleEdit => 'Edit rule';

  @override
  String get ruleOrder => 'Order';

  @override
  String get ruleName => 'Rule name';

  @override
  String get ruleWhen => 'When it applies';

  @override
  String get ruleWho => 'Who approves';

  @override
  String get ruleAny => 'All requisitions';

  @override
  String ruleUpTo(String max) {
    return 'Up to $max';
  }

  @override
  String ruleFrom(String min) {
    return 'From $min';
  }

  @override
  String ruleBetween(String min, String max) {
    return '$min to $max';
  }

  @override
  String get ruleOverBudget => 'Only when over budget';

  @override
  String get ruleAuto => 'Auto-approve';

  @override
  String ruleDeleteTitle(String name) {
    return 'Remove rule \"$name\"?';
  }

  @override
  String get rulePriority => 'Order';

  @override
  String get rulePriorityHelp => 'Lower numbers are checked first.';

  @override
  String get ruleMin => 'Total from (optional)';

  @override
  String get ruleMax => 'Total up to (optional)';

  @override
  String get ruleSites => 'Only these sites (none = all)';

  @override
  String get ruleCategories => 'Only requisitions with these categories (none = all)';

  @override
  String get ruleOverBudgetOnly => 'Use this rule only when over budget';

  @override
  String get ruleNeedsBudgetPlan => 'Your plan does not include budgets';

  @override
  String get ruleAutoSwitch => 'Approve automatically (nobody needs to approve)';

  @override
  String get ruleAutoHelp =>
      'Not applied when there is a high-severity finding (such as a split); an approver decides instead.';

  @override
  String ruleStepRole(String role) {
    return 'Role: $role';
  }

  @override
  String get ruleAddStep => 'Add a step';

  @override
  String get ruleActive => 'Rule is active';

  @override
  String get ruleNeedName => 'Please name the rule';

  @override
  String get ruleBadAmount => 'Amount not understood, or \"from\" is above \"up to\"';

  @override
  String get ruleNeedStep => 'At least one step is needed';

  @override
  String get budgetsHint =>
      'Give a site or category a monthly figure. Delivered and committed spend (approved but not ordered, or ordered but not delivered) counts as used; the assistant flags requisitions that would exceed it.';

  @override
  String get budgetsNotInPlan => 'Your plan does not include budgets.';

  @override
  String get budgetsEmpty => 'No budgets this month';

  @override
  String get budgetsSaved => 'Budgets saved';

  @override
  String get budgetsFooter =>
      'Amounts are goods value without delivery. For now \"delivered\" follows the supplier marking it delivered; the next release uses goods receipts.';

  @override
  String get budgetAdd => 'Add budget';

  @override
  String budgetMonth(String month) {
    return 'Budgets for $month';
  }

  @override
  String get budgetScope => 'Covers';

  @override
  String get budgetAmount => 'Budget';

  @override
  String get budgetReceived => 'Delivered';

  @override
  String get budgetCommitted => 'Committed';

  @override
  String get budgetRemaining => 'Remaining';

  @override
  String get budgetAllSites => 'All sites';

  @override
  String get budgetAllCategories => 'All categories';

  @override
  String get budgetCategory => 'Category';

  @override
  String budgetOverBy(String amount) {
    return 'Over by $amount';
  }

  @override
  String get budgetEditTitle => 'Change budget (RM)';

  @override
  String get budgetDeleteTitle => 'Remove this budget?';

  @override
  String get budgetBadAmount => 'Amount not understood (e.g. 5000)';

  @override
  String get budgetDuplicate => 'This site and category already has a budget';

  @override
  String inboxPrSubmitted(String no) {
    return 'Requisition $no needs your approval';
  }

  @override
  String inboxPrSubmittedBody(String requester, String site, String amount) {
    return '$requester ($site) requested $amount';
  }

  @override
  String inboxPrApproved(String no) {
    return 'Requisition $no approved';
  }

  @override
  String inboxPrReturned(String no) {
    return 'Requisition $no returned for changes';
  }

  @override
  String inboxPrRejected(String no) {
    return 'Requisition $no not approved';
  }

  @override
  String inboxPrReason(String by, String reason) {
    return '$by: $reason';
  }

  @override
  String inboxPoIssued(String no) {
    return 'Purchase orders sent for $no';
  }

  @override
  String inboxPoBlocked(String no) {
    return 'Requisition $no: purchase order not sent';
  }

  @override
  String get inboxPoBlockedReapproval => 'Prices went up; it needs approval again';

  @override
  String inboxPoBlockedSupplier(String supplier, String po) {
    return '$supplier is out of stock; $po was cancelled';
  }

  @override
  String get inboxPoBlockedSkipped => 'A supplier could not be ordered; open the requisition';

  @override
  String get errStateChanged => 'This document has changed; please refresh';

  @override
  String get errReqEmpty => 'The requisition is empty';

  @override
  String get errReqProblems => 'Some lines have problems; fix them first';

  @override
  String get errPriceChanged => 'Prices just changed; please check the total again';

  @override
  String errNoApprover(String step) {
    return 'Nobody can approve step $step; ask an admin to check the rules and members';
  }

  @override
  String get errStepDecided => 'This step has already been decided';

  @override
  String get errApproveOwn => 'You cannot approve your own requisition';

  @override
  String get errApprovedStep => 'You already approved another step of this requisition';

  @override
  String get errNeedReason => 'Please give a reason';

  @override
  String get errInvalidRules => 'Something in the rules is not valid; please check';

  @override
  String get errLocked => 'This supplier\'s prices are hidden (company plan inactive?)';

  @override
  String get errUsePo => 'This order belongs to a purchase order; cancel it there';

  @override
  String get navReceiving => 'Receiving';

  @override
  String get navInvoices => 'Invoices';

  @override
  String get navSuppliers => 'Suppliers & credit';

  @override
  String get navStatements => 'Statements';

  @override
  String get recvHint =>
      'Purchase orders the supplier has confirmed. Record what arrived here: you can receive in several deliveries and reject damaged or wrong items.';

  @override
  String get recvFilterOpen => 'To receive';

  @override
  String get recvFilterDone => 'Received';

  @override
  String get recvEmpty => 'No purchase orders waiting to be received';

  @override
  String get recvEmptyDone => 'No received purchase orders yet';

  @override
  String get recvColReceived => 'Received';

  @override
  String recvProgress(String received, String total) {
    return '$received of $total';
  }

  @override
  String get recvReceive => 'Receive';

  @override
  String recvTitle(String no) {
    return 'Receive $no';
  }

  @override
  String get recvNotAllowed =>
      'This purchase order cannot be received now (not confirmed yet, already complete, or not your site).';

  @override
  String get recvLinesTitle => 'What arrived this time';

  @override
  String get recvAllArrived => 'Everything arrived';

  @override
  String get recvDoNo => 'Delivery order no. (optional)';

  @override
  String get recvNote => 'Note (optional)';

  @override
  String get recvConfirm => 'Confirm receipt';

  @override
  String get recvFinal => 'Cannot be changed once posted; ask an admin to void it if it is wrong.';

  @override
  String get recvNeedReason => 'Choose a reason for rejected items';

  @override
  String get recvDone => 'Receipt recorded';

  @override
  String recvLineInfo(int qty, String unit, int received, int remaining) {
    return 'Ordered $qty $unit · arrived $received · $remaining to come';
  }

  @override
  String get recvArrived => 'Arrived';

  @override
  String get recvRejected => 'Rejected';

  @override
  String get recvReason => 'Reason';

  @override
  String recvVoidTitle(String no) {
    return 'Void receipt $no?';
  }

  @override
  String get recvVoidHelp =>
      'The quantities go back so you can receive again. Quantities already on an approved invoice cannot be voided.';

  @override
  String get recvVoidDone => 'Receipt voided';

  @override
  String get recvReceipts => 'Receipts';

  @override
  String get recvColGrn => 'Receipt no.';

  @override
  String get recvColWhen => 'When';

  @override
  String get recvColBy => 'Received by';

  @override
  String get recvColItems => 'Items';

  @override
  String get recvVoided => 'Voided';

  @override
  String get recvAuto => 'Automatic';

  @override
  String recvLineRejected(String name, int accepted, int rejected, String reason) {
    return '$name: $accepted accepted, $rejected rejected ($reason)';
  }

  @override
  String recvLineAccepted(String name, int n) {
    return '$name: $n accepted';
  }

  @override
  String get recvVoid => 'Void';

  @override
  String get rejectDamaged => 'Damaged';

  @override
  String get rejectWrongItem => 'Wrong item';

  @override
  String get rejectExpired => 'Expired';

  @override
  String get rejectQuality => 'Quality problem';

  @override
  String get rejectOther => 'Other';

  @override
  String get invHint =>
      'Supplier invoices. Each line has been checked against the purchase order and what was received: approve the ones that match, look closely at the ones that do not.';

  @override
  String get invEmpty => 'No invoices';

  @override
  String get invColNo => 'Invoice no.';

  @override
  String get invColMatch => 'Match';

  @override
  String get invColDue => 'Due date';

  @override
  String invExceptionLines(int n) {
    return '$n line(s) differ';
  }

  @override
  String invApproveTitle(String no) {
    return 'Approve invoice $no?';
  }

  @override
  String get invApproveExceptionHelp =>
      'This invoice differs from the purchase order or the goods received. Write why you are approving it (for example: supplier delivered the rest).';

  @override
  String invApproveBody(String amount, String date) {
    return 'Amount $amount, due $date. Once approved it goes on the monthly statement.';
  }

  @override
  String get invApprove => 'Approve';

  @override
  String get invApproved => 'Invoice approved';

  @override
  String invDisputeTitle(String no) {
    return 'Query invoice $no?';
  }

  @override
  String get invDisputeHelp => 'Say what is wrong. The supplier is notified and has to void and reissue it.';

  @override
  String get invDisputed => 'Supplier notified';

  @override
  String get invDispute => 'Query';

  @override
  String invTitle(String no) {
    return 'Invoice $no';
  }

  @override
  String invSubtitle(String supplier, String po) {
    return '$supplier · purchase order $po';
  }

  @override
  String invBreakdown(String goods, String shipping, String tax) {
    return 'Goods $goods + delivery $shipping + tax $tax';
  }

  @override
  String get invDate => 'Invoice date';

  @override
  String get invApprovedBy => 'Approved by';

  @override
  String get invExceptionNote => 'Approval note';

  @override
  String get invDisputeReason => 'Query';

  @override
  String get invVoidReason => 'Void reason';

  @override
  String get invMatchTitle => '3-way match: order / received / invoice';

  @override
  String get invColOrdered => 'Ordered';

  @override
  String get invColReceived => 'Received';

  @override
  String get invColInvoiced => 'Invoiced';

  @override
  String get invColPoPrice => 'Order price';

  @override
  String get invColPrice => 'Invoice price';

  @override
  String get invColResult => 'Result';

  @override
  String invShippingOver(String invoiced, String allowed) {
    return 'Delivery charged $invoiced, but only $allowed of the order\'s delivery fee is left to invoice.';
  }

  @override
  String get invMatchFooter =>
      'The number in brackets is what other invoices already billed. A line only differs when it is outside the company\'s tolerance.';

  @override
  String get invStDraft => 'Draft';

  @override
  String get invStSubmitted => 'Submitted';

  @override
  String get invStMatched => 'Matched';

  @override
  String get invStException => 'Does not match';

  @override
  String get invStApproved => 'Approved';

  @override
  String get invStDisputed => 'Queried';

  @override
  String get invStPaid => 'Paid';

  @override
  String get invStVoid => 'Voided';

  @override
  String get matchMatched => 'Matches';

  @override
  String get matchPrice => 'Price too high';

  @override
  String get matchQty => 'More than received';

  @override
  String get matchNotReceived => 'Not received yet';

  @override
  String get matchNotOrdered => 'Not on the order';

  @override
  String get creditHint =>
      'Every supplier you have ordered from: cash on delivery or credit days. Credit terms apply only after the supplier agrees; the platform never handles the money.';

  @override
  String get creditEmpty => 'You have not ordered from any supplier yet';

  @override
  String get creditColTerms => 'Payment terms';

  @override
  String get creditColLimit => 'Credit limit';

  @override
  String get creditColUsed => 'Outstanding';

  @override
  String get creditColPending => 'Request';

  @override
  String creditPoCount(int n) {
    return '$n purchase order(s)';
  }

  @override
  String get creditNoLimit => 'No limit';

  @override
  String creditPending(int days, String limit) {
    return 'Waiting: $days days, limit $limit';
  }

  @override
  String get creditDeclined => 'Supplier declined';

  @override
  String get creditRevokedState => 'Credit withdrawn';

  @override
  String get creditChange => 'Change terms';

  @override
  String get creditRequest => 'Request credit';

  @override
  String get creditRevoke => 'Withdraw';

  @override
  String get creditFooter =>
      'Outstanding = approved invoices not fully paid + purchase orders sent but not invoiced yet. New purchase orders are held when the limit would be exceeded.';

  @override
  String get creditRequested => 'Request sent to the supplier';

  @override
  String creditRevokeTitle(String name) {
    return 'Withdraw credit terms with $name?';
  }

  @override
  String get creditRevokeBody => 'New purchase orders become cash on delivery; ones already sent keep their terms.';

  @override
  String get creditRevoked => 'Credit terms withdrawn';

  @override
  String creditRequestTitle(String name) {
    return 'Request credit from $name';
  }

  @override
  String get creditRequestHelp =>
      'Current terms stay until the supplier agrees. The supplier may change the days and the limit.';

  @override
  String creditDaysOption(int days) {
    return '$days days';
  }

  @override
  String get creditLimitLabel => 'Credit limit (optional)';

  @override
  String get creditLimitHelp => 'Empty = no limit';

  @override
  String get creditSend => 'Send request';

  @override
  String get stmtHint =>
      'One per supplier each month: approved invoices not yet fully paid. You pay the supplier directly; this is only a record, and a payment counts once the supplier confirms it.';

  @override
  String get stmtEmpty => 'No statements yet (issued on the 1st for the previous month)';

  @override
  String get stmtColNo => 'Statement no.';

  @override
  String get stmtColMonth => 'Month';

  @override
  String get stmtColTotal => 'Total';

  @override
  String get stmtColDue => 'Outstanding';

  @override
  String get stmtSettled => 'Settled';

  @override
  String get stmtOpen => 'Outstanding';

  @override
  String stmtSubtitle(String supplier, String month) {
    return '$supplier · $month';
  }

  @override
  String stmtTotals(String total, String paid) {
    return 'Total $total, paid $paid';
  }

  @override
  String get stmtInvoices => 'Invoices on this statement';

  @override
  String get payTitle => 'Payment records';

  @override
  String get payEmpty => 'No payments recorded yet';

  @override
  String get payColDate => 'Paid on';

  @override
  String get payColReference => 'Reference';

  @override
  String payUnallocated(String amount) {
    return '$amount overpaid';
  }

  @override
  String get payFooter =>
      'The platform never handles the money. After the supplier confirms receipt, the amount is applied to the earliest due invoices first.';

  @override
  String get payRecorded => 'Recorded; waiting for the supplier to confirm';

  @override
  String get payRecord => 'Record payment';

  @override
  String payRecordTitle(String name) {
    return 'Record a payment to $name';
  }

  @override
  String get payRecordHelp =>
      'Pay the supplier by bank transfer first, then record it here. It counts once the supplier confirms.';

  @override
  String get payReferenceHelp => 'For example the bank transfer reference';

  @override
  String get payStRecorded => 'Waiting for supplier';

  @override
  String get payStConfirmed => 'Confirmed by supplier';

  @override
  String get payStDisputed => 'Supplier has not received it';

  @override
  String get poColReceived => 'Recv / rej';

  @override
  String get poColInvoiced => 'Invoiced';

  @override
  String get poCloseShort => 'Cancel the rest';

  @override
  String poCloseShortTitle(String no) {
    return '$no: cancel what has not arrived?';
  }

  @override
  String get poCloseShortHelp =>
      'Stop waiting for what has not arrived and treat the order as complete. The supplier is notified.';

  @override
  String get poCloseShortDone => 'Purchase order completed';

  @override
  String get poClose => 'Close order';

  @override
  String poCloseTitle(String no) {
    return 'Close $no?';
  }

  @override
  String get poCloseHelp =>
      'Stop waiting for invoices on a completed order (for example the supplier will not invoice). Give a reason.';

  @override
  String get poCloseDone => 'Purchase order closed';

  @override
  String get poInvoices => 'Invoices';

  @override
  String get poShortClosed => 'Rest cancelled';

  @override
  String poReceivedValue(String amount) {
    return 'Received $amount';
  }

  @override
  String get poLinesFooter =>
      'Recv / rej are the quantities accepted and rejected on receipts; Invoiced is what the supplier has billed.';

  @override
  String get homeToReceive => 'To receive';

  @override
  String get homeInvoicesToReview => 'Invoices to review';

  @override
  String get homeStatementsDue => 'Statements outstanding';

  @override
  String inboxInvoiceSubmitted(String no) {
    return 'Invoice $no needs approval';
  }

  @override
  String inboxInvoiceBody(String supplier, String amount, String po) {
    return '$supplier, $amount, purchase order $po';
  }

  @override
  String inboxInvoiceException(String no) {
    return 'Invoice $no does not match';
  }

  @override
  String inboxInvoiceDue(String no) {
    return 'Invoice $no is due soon';
  }

  @override
  String inboxInvoiceDueBody(String supplier, String amount, String date) {
    return '$supplier: $amount outstanding, due $date';
  }

  @override
  String inboxStatement(String no) {
    return 'Statement $no';
  }

  @override
  String inboxStatementBody(String supplier, String amount) {
    return '$supplier: $amount outstanding';
  }

  @override
  String inboxCreditDecided(String supplier) {
    return '$supplier replied to your credit request';
  }

  @override
  String inboxCreditApproved(int days) {
    return 'Agreed: $days days';
  }

  @override
  String get inboxCreditDeclined => 'Declined; the previous terms stay';

  @override
  String get inboxCreditRevoked => 'Credit terms withdrawn';

  @override
  String inboxPaymentConfirmed(String supplier, String amount) {
    return '$supplier confirmed $amount';
  }

  @override
  String inboxPaymentDisputed(String supplier, String amount) {
    return '$supplier has not received $amount';
  }

  @override
  String inboxAutoReceived(String po) {
    return '$po was marked received automatically';
  }

  @override
  String inboxAutoReceivedBody(String site) {
    return '$site did not record a receipt in time';
  }

  @override
  String get errOverReceipt => 'That is more than was ordered; please check the quantities';

  @override
  String get errNothingToInvoice => 'Nothing left to invoice';

  @override
  String get errDuplicateInvoiceNo => 'That invoice number is already used';

  @override
  String get errInvoiceState => 'This invoice has changed; please refresh';

  @override
  String get errInvalidDays => 'Days must be 7, 14, 30, 45 or 60';

  @override
  String get errInvalidAmount => 'The amount is not valid';

  @override
  String get navRfqs => 'RFQs';

  @override
  String get rfqsHint =>
      'For items not in the catalogue or large volumes: invite wholesalers to quote or bid, compare side by side, then award into purchase orders.';

  @override
  String get rfqNew => 'New RFQ';

  @override
  String get rfqsEmpty => 'No RFQs yet';

  @override
  String get colRfq => 'RFQ';

  @override
  String get colQuotes => 'Quotes';

  @override
  String get colDeadline => 'Closes';

  @override
  String rfqQuoteCount(int n, int m) {
    return '$n of $m';
  }

  @override
  String rfqStartsAt(String time) {
    return 'Starts $time';
  }

  @override
  String get rfqAwardPending => 'Award awaiting approval';

  @override
  String get rfqStDraft => 'Draft';

  @override
  String get rfqStScheduled => 'Scheduled';

  @override
  String get rfqStOpen => 'Open';

  @override
  String get rfqStClosed => 'Closed';

  @override
  String get rfqStAwarded => 'Awarded';

  @override
  String get rfqStCancelled => 'Cancelled';

  @override
  String get rfqKindQuotation => 'Open quotes';

  @override
  String get rfqKindSealed => 'Sealed quotes';

  @override
  String get rfqKindAuction => 'Timed auction';

  @override
  String get rfqKindQuotationHelp => 'You see each quote as soon as it arrives, and can counter or award at any time.';

  @override
  String get rfqKindSealedHelp =>
      'Nobody can see any price before the deadline (only how many have quoted). All quotes open together at the deadline.';

  @override
  String get rfqKindAuctionHelp =>
      'For a fixed time wholesalers bid against each other: each bid must be lower than the last and they see their own rank. Award after it ends.';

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
  String get rfqEditTitle => 'Edit draft RFQ';

  @override
  String get rfqEditHint =>
      'Save as a draft first, then invite wholesalers and publish. It cannot be edited after publishing.';

  @override
  String get rfqSecBasics => 'Basics';

  @override
  String get rfqFieldTitle => 'Title';

  @override
  String get rfqFieldSite => 'Deliver to site';

  @override
  String get rfqFieldNeededBy => 'Needed by';

  @override
  String get rfqFieldKind => 'Method';

  @override
  String get rfqAuctionNeedsPlan => 'Timed auctions need the Pro plan or above.';

  @override
  String get rfqSecAuction => 'Auction time and rules';

  @override
  String get rfqSecDeadline => 'Deadline';

  @override
  String get rfqFieldDeadline => 'Quotes close at';

  @override
  String get rfqFieldStarts => 'Auction starts';

  @override
  String get rfqFieldEnds => 'Auction ends';

  @override
  String get rfqFieldDecrement => 'Minimum drop (%)';

  @override
  String get rfqFieldExtend => 'Extend if bid in last (min)';

  @override
  String get rfqRuleOwn => 'Must beat own last bid';

  @override
  String get rfqRuleBest => 'Must beat the lowest bid';

  @override
  String get rfqShowRank => 'Show each wholesaler their own rank';

  @override
  String get rfqShowBest => 'Show the current lowest total';

  @override
  String get rfqShowBestHelp => 'Amount only — never who bid it.';

  @override
  String get rfqTimeHelp => 'Malaysia time, in the form 2026-12-05 17:00.';

  @override
  String get rfqSecLines => 'Items wanted';

  @override
  String get rfqLinesHelp => 'One item per line. Clear specifications get accurate quotes.';

  @override
  String get rfqLineDescription => 'Item';

  @override
  String get rfqLineSpec => 'Specification (optional)';

  @override
  String get rfqLineQty => 'Qty';

  @override
  String get rfqLineUnit => 'Unit';

  @override
  String get rfqLinePack => 'Pieces per unit';

  @override
  String get rfqLineTarget => 'Target price (RM)';

  @override
  String get rfqLineRemove => 'Remove line';

  @override
  String get rfqLineAdd => 'Add line';

  @override
  String get rfqTargetHelp => 'The target price is visible only inside your company — wholesalers never see it.';

  @override
  String get rfqSecTerms => 'Terms';

  @override
  String get rfqFieldCredit => 'Credit days wanted';

  @override
  String get rfqFieldNotes => 'Notes for wholesalers';

  @override
  String get rfqSaveDraft => 'Save draft';

  @override
  String get rfqSaveHelp => 'After saving, invite wholesalers and then publish.';

  @override
  String get rfqSaved => 'Draft saved';

  @override
  String rfqErrLine(int n) {
    return 'Line $n: item name and quantity are required';
  }

  @override
  String get rfqErrTitle => 'Please enter a title';

  @override
  String get rfqErrSite => 'Please choose a site';

  @override
  String get rfqErrDate => 'Date format is wrong (e.g. 2026-12-09)';

  @override
  String get rfqErrDateTime => 'Time format is wrong (e.g. 2026-12-05 17:00)';

  @override
  String get rfqPublishTitle => 'Publish this RFQ?';

  @override
  String rfqPublishBody(int n) {
    return '$n wholesaler(s) will be notified. It cannot be edited after publishing.';
  }

  @override
  String get rfqPublish => 'Publish';

  @override
  String get rfqPublished => 'Published — wholesalers notified';

  @override
  String get rfqCloseTitle => 'Close now?';

  @override
  String get rfqCloseBody => 'Wholesalers cannot quote after it is closed.';

  @override
  String get rfqCloseNow => 'Close now';

  @override
  String get rfqClosedDone => 'Closed';

  @override
  String get rfqReopenTitle => 'Reopen for another round';

  @override
  String get rfqReopenHelp => 'Give a new deadline (Malaysia time). Up to 3 rounds.';

  @override
  String get rfqReopened => 'Reopened — wholesalers notified';

  @override
  String get rfqReopen => 'Reopen';

  @override
  String rfqCancelTitle(String no) {
    return 'Cancel $no?';
  }

  @override
  String get rfqCancelHelp => 'Wholesalers who quoted will be notified.';

  @override
  String get rfqCancelled => 'RFQ cancelled';

  @override
  String get rfqCancel => 'Cancel RFQ';

  @override
  String get rfqInvitesSaved => 'Invite list saved';

  @override
  String get rfqCounterSent => 'Counter-offer sent';

  @override
  String get rfqAwardTitle => 'Award now?';

  @override
  String rfqAwardBody(int lines, int suppliers, String total) {
    return '$lines line(s) to $suppliers wholesaler(s), $total in total. An award requisition goes through company approval; purchase orders are issued once approved.';
  }

  @override
  String get rfqAward => 'Award';

  @override
  String rfqAwardAuto(String pr) {
    return '$pr was approved automatically; purchase orders issued';
  }

  @override
  String rfqAwardSent(String pr) {
    return '$pr sent for approval';
  }

  @override
  String get rfqEdit => 'Edit draft';

  @override
  String get rfqInvite => 'Invite wholesalers';

  @override
  String rfqDays(int n) {
    return '$n days';
  }

  @override
  String get rfqRound => 'Round';

  @override
  String get rfqFromPr => 'From requisition';

  @override
  String get rfqCreatedBy => 'Created by';

  @override
  String get rfqClosesIn => 'Closes in';

  @override
  String get rfqDraftHelp => 'This is still a draft: invite wholesalers, then publish.';

  @override
  String rfqCancelReason(String reason) {
    return 'Cancelled: $reason';
  }

  @override
  String rfqSealedBanner(int n) {
    return 'Sealed: prices stay hidden until the deadline. $n quote(s) received so far.';
  }

  @override
  String rfqBasicBanner(int n, int m) {
    return '$n of $m invited have quoted. Prices are visible to company admins and finance only.';
  }

  @override
  String get rfqAwardedTo => 'Awarded to';

  @override
  String rfqQty(int qty, String unit) {
    return '$qty $unit';
  }

  @override
  String rfqQtyPack(int qty, String unit, int pack) {
    return '$qty $unit ($pack per $unit)';
  }

  @override
  String get rfqSecInvites => 'Invited wholesalers';

  @override
  String get rfqInvitesEmpty => 'Nobody invited yet';

  @override
  String get rfqColQuote => 'Quote total';

  @override
  String get rfqColTerms => 'Delivery / payment';

  @override
  String get rfqQuotedHidden => 'Quoted (hidden until close)';

  @override
  String rfqTermsLead(int n) {
    return '$n-day delivery';
  }

  @override
  String rfqTermsCredit(int n) {
    return '$n-day credit';
  }

  @override
  String get rfqCod => 'Cash on delivery';

  @override
  String get rfqSecTimeline => 'Timeline';

  @override
  String get rfqEvCreated => 'RFQ created';

  @override
  String get rfqEvPublished => 'Published';

  @override
  String get rfqEvInvited => 'Invited';

  @override
  String get rfqEvBid => 'Quote received';

  @override
  String get rfqEvWithdrawn => 'Quote withdrawn';

  @override
  String get rfqEvDeclined => 'Declined to quote';

  @override
  String get rfqEvCounterSent => 'Counter-offer sent';

  @override
  String get rfqEvCounterAccepted => 'Counter-offer accepted';

  @override
  String get rfqEvCounterRejected => 'Counter-offer declined';

  @override
  String get rfqEvCounterExpired => 'Counter-offer expired';

  @override
  String get rfqEvAuctionStarted => 'Auction started';

  @override
  String get rfqEvAuctionBid => 'Bid placed';

  @override
  String get rfqEvExtended => 'Extended automatically';

  @override
  String get rfqEvClosed => 'Closed';

  @override
  String get rfqEvReopened => 'Reopened';

  @override
  String get rfqEvCancelled => 'Cancelled';

  @override
  String get rfqEvAwardProposed => 'Award proposed';

  @override
  String get rfqEvAwarded => 'Awarded, purchase orders issued';

  @override
  String get rfqEvAwardRejected => 'Award not approved';

  @override
  String rfqAwardApproved(String names, String total) {
    return 'Awarded to $names, $total in total.';
  }

  @override
  String rfqAwardRejected(String pr) {
    return 'Award requisition $pr was not approved. You can choose again.';
  }

  @override
  String rfqAwardWaiting(String pr, String names, String total) {
    return 'Award requisition $pr is awaiting approval: $names, $total in total.';
  }

  @override
  String get rfqMonitorTitle => 'Live auction board';

  @override
  String get rfqLive => 'Live';

  @override
  String get rfqStartsIn => 'Starts in';

  @override
  String get rfqEndsIn => 'Ends in';

  @override
  String get rfqEnded => 'Ended';

  @override
  String get rfqBestTotal => 'Lowest total now';

  @override
  String get rfqBidders => 'Wholesalers bidding';

  @override
  String get rfqBidCount => 'Bids placed';

  @override
  String get rfqExtensions => 'Extensions';

  @override
  String rfqAuctionRules(String pct, int minutes, String rule) {
    return 'Each bid must drop at least $pct%; a bid in the last $minutes min extends the auction by $minutes min; $rule.';
  }

  @override
  String get rfqRanking => 'Current ranking';

  @override
  String get rfqNoBidsYet => 'No bids yet';

  @override
  String get rfqBidLog => 'Latest bids';

  @override
  String get rfqCannotSupply => 'Cannot supply';

  @override
  String get rfqLowest => 'Lowest';

  @override
  String rfqLineTotal(String total) {
    return 'Line $total';
  }

  @override
  String rfqPerPiece(String sen) {
    return '$sen sen each';
  }

  @override
  String rfqAlt(String desc) {
    return 'Substitute: $desc';
  }

  @override
  String get rfqBidAwarded => 'Awarded';

  @override
  String get rfqBidNotAwarded => 'Not awarded';

  @override
  String get rfqSourceBuyer => 'Entered by buyer';

  @override
  String get rfqSourceCounter => 'After counter';

  @override
  String get rfqCounterWaiting => 'Counter pending';

  @override
  String get rfqGoods => 'Goods';

  @override
  String get rfqShipping => 'Delivery';

  @override
  String get rfqTotal => 'Total';

  @override
  String get rfqLeadTime => 'Lead time';

  @override
  String get rfqCreditTerms => 'Payment';

  @override
  String get rfqSecCompare => 'Quote comparison';

  @override
  String get rfqCompareHelp =>
      'Tap a cell to choose who supplies each line (lines can go to different wholesalers), or use a shortcut below.';

  @override
  String get rfqCompareReadOnly => 'The lowest price on each line is marked.';

  @override
  String rfqBestSingle(String total) {
    return 'Cheapest single supplier $total';
  }

  @override
  String rfqBestSplit(String total) {
    return 'Cheapest per line $total';
  }

  @override
  String get rfqPickHint => 'Nothing chosen yet';

  @override
  String rfqPicked(int n, int m, String total) {
    return '$n of $m lines chosen, $total incl. delivery';
  }

  @override
  String get rfqAwardHelp =>
      'Awards go through company approval; if the RFQ came from an approved requisition and stays within the approved amount it is approved automatically.';

  @override
  String rfqTargetIs(String price) {
    return 'Target $price';
  }

  @override
  String get rfqCounter => 'Counter-offer';

  @override
  String rfqCounterLeft(int n) {
    return 'Counter ($n left)';
  }

  @override
  String get rfqCounterNone => 'No counters left';

  @override
  String get rfqInviteTitle => 'Invite wholesalers';

  @override
  String get rfqInviteHelp =>
      'Wholesalers who deliver to this area and sell these items come first. Only approved wholesalers can be invited.';

  @override
  String get rfqInviteHelpLive =>
      'Already published: you can add more but not remove. New invitees are notified right away.';

  @override
  String get rfqSuggestDelivers => 'Delivers here';

  @override
  String get rfqSuggestNoDelivery => 'Does not usually deliver here';

  @override
  String rfqSuggestMatched(int n) {
    return 'Sells $n item(s)';
  }

  @override
  String get rfqSuggestBought => 'Bought before';

  @override
  String rfqInviteSave(int n) {
    return 'Invite these $n';
  }

  @override
  String rfqCounterTitle(String name) {
    return 'Counter-offer to $name';
  }

  @override
  String get rfqCounterHelp =>
      'Fill in only the lines you want changed. They can accept (it becomes their new quote) or decline; it expires after 48 hours.';

  @override
  String rfqCounterNow(String price) {
    return 'Quoted $price';
  }

  @override
  String get rfqCounterPrice => 'Your price';

  @override
  String get rfqCounterMessage => 'Message (optional)';

  @override
  String get rfqCounterNeedPrice => 'Enter a price for at least one line';

  @override
  String get rfqCounterSend => 'Send counter-offer';

  @override
  String get rfqFromRequisition => 'Start RFQ';

  @override
  String get rfqFromRequisitionDone => 'RFQ draft created';

  @override
  String get reqFromRfq => 'RFQ award';

  @override
  String get errRfqNotOpen => 'This RFQ has already closed';

  @override
  String get errRfqState => 'This RFQ has changed. Please refresh';

  @override
  String get errRfqSealed => 'Sealed: not visible before the deadline';

  @override
  String get errAuctionNeedsTwo => 'An auction needs at least two wholesalers';

  @override
  String get errAuctionWindow => 'The auction must start in the future and last 15 minutes to 7 days';

  @override
  String get errQuoteDeadline => 'The deadline must be in the future';

  @override
  String get errRfqInvites => 'No wholesalers invited yet';

  @override
  String get errRfqLines => 'At least one item line is needed';

  @override
  String get errCounterLimit => 'No counter-offers left for this wholesaler';

  @override
  String get errCounterNotAllowed => 'A counter-offer is not possible right now';

  @override
  String get errInvalidAward =>
      'The chosen quote can no longer be awarded (it may have changed or been withdrawn). Please refresh';

  @override
  String get errNoSourcingLines => 'This requisition has no lines waiting to be sourced';

  @override
  String inboxRfqBid(String no) {
    return '$no: quote received';
  }

  @override
  String inboxRfqBidBody(String name, String total) {
    return '$name quoted $total';
  }

  @override
  String inboxRfqBidSealed(String name) {
    return '$name has quoted (opens at the deadline)';
  }

  @override
  String inboxRfqCounterAccepted(String name, String total) {
    return '$name accepted your counter-offer: $total';
  }

  @override
  String inboxRfqCounterRejected(String name) {
    return '$name declined your counter-offer';
  }

  @override
  String inboxRfqClosed(String no) {
    return '$no has closed';
  }

  @override
  String inboxRfqClosedBody(int n) {
    return '$n quote(s) received — ready to compare and award';
  }

  @override
  String inboxRfqAwardRejected(String pr) {
    return 'Award requisition $pr was not approved; you can choose again';
  }
}
