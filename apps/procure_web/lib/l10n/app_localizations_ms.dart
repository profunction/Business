// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Malay (`ms`).
class L10nMs extends L10n {
  L10nMs([String locale = 'ms']) : super(locale);

  @override
  String get appTitle => 'JB Wholesale · Perolehan';

  @override
  String get language => 'Bahasa';

  @override
  String get signOut => 'Log keluar';

  @override
  String get retry => 'Cuba lagi';

  @override
  String get cancel => 'Batal';

  @override
  String get save => 'Simpan';

  @override
  String get saved => 'Disimpan';

  @override
  String get confirm => 'OK';

  @override
  String get edit => 'Ubah';

  @override
  String get back => 'Kembali';

  @override
  String copied(String text) {
    return 'Disalin: $text';
  }

  @override
  String get demoBanner => 'Mod demo: data contoh, tiada apa disimpan ke pelayan';

  @override
  String get errNetwork => 'Tidak dapat menghubungi pelayan, sila semak sambungan';

  @override
  String get errAuth => 'Kod salah, atau log masuk telah tamat';

  @override
  String get errNotAllowed => 'Tidak dibenarkan (peranan anda tidak boleh)';

  @override
  String get errRoleMismatch => 'Akaun pemborong tidak boleh menjadi ahli syarikat';

  @override
  String get errCompanyNotFound => 'Syarikat tidak dijumpai';

  @override
  String get errCompanySuspended => 'Syarikat digantung, sila hubungi sokongan kami';

  @override
  String get errPlanInactive => 'Pelan syarikat tidak aktif, sila bayar dahulu';

  @override
  String get errPlanFeature => 'Pelan anda tidak termasuk ciri ini';

  @override
  String errPlanLimitSites(String max) {
    return 'Pelan anda membenarkan sehingga $max cawangan, sila naik taraf';
  }

  @override
  String errPlanLimitUsers(String max) {
    return 'Pelan anda membenarkan sehingga $max pengguna (ahli + jemputan), sila naik taraf';
  }

  @override
  String get errLastAdmin => 'Syarikat perlu sekurang-kurangnya seorang pentadbir';

  @override
  String get errSiteOpenDocuments => 'Cawangan ini masih ada pesanan terbuka dan tidak boleh diarkibkan';

  @override
  String get errNotFound => 'Tidak dijumpai (mungkin telah diubah)';

  @override
  String get errAlreadyMember => 'Nombor ini sudah menjadi ahli';

  @override
  String get errSsmRegistered => 'Nombor SSM ini sudah didaftarkan';

  @override
  String get errInvalidZone => 'Sila pilih zon penghantaran';

  @override
  String get errInvalidValue => 'Ada maklumat tidak sah, sila semak';

  @override
  String get errNothingDue => 'Tiada apa untuk dibayar';

  @override
  String get errPaymentNotConfigured => 'Bayaran dalam talian belum tersedia, sila bayar melalui pindahan bank';

  @override
  String get errGateway => 'Gerbang pembayaran tidak tersedia, sila cuba lagi nanti';

  @override
  String get errTooManyPayments => 'Terlalu banyak halaman bayaran, sila tunggu';

  @override
  String get errUseRequisition => 'Cawangan syarikat memesan melalui permohonan';

  @override
  String errUnknown(String code) {
    return 'Ralat ($code)';
  }

  @override
  String get loginTitle => 'Log masuk perolehan';

  @override
  String get loginSubtitle =>
      'Log masuk dengan nombor telefon dan kod. Ahli syarikat dan syarikat baharu (daftar selepas log masuk) dialu-alukan.';

  @override
  String get phoneLabel => 'Nombor telefon';

  @override
  String get phoneInvalid => 'Sila masukkan nombor telefon bimbit Malaysia, cth. 012-345 6789';

  @override
  String get sendCode => 'Hantar kod';

  @override
  String get otpTitle => 'Masukkan kod';

  @override
  String otpSentTo(String phone) {
    return 'Kod dihantar ke $phone';
  }

  @override
  String get otpLogin => 'Log masuk';

  @override
  String get otpResend => 'Hantar semula';

  @override
  String otpResendIn(int seconds) {
    return 'Hantar semula dalam ${seconds}s';
  }

  @override
  String get changePhone => 'Tukar nombor';

  @override
  String get loadingContext => 'Memuatkan…';

  @override
  String get deniedTitle => 'Ini akaun pemborong';

  @override
  String get deniedBody => 'Web perolehan untuk kakitangan syarikat. Pemborong sila guna aplikasi mudah alih.';

  @override
  String get regTitle => 'Daftar syarikat';

  @override
  String get regSubtitle =>
      'Anda belum menjadi ahli mana-mana syarikat. Daftar satu (anda menjadi pentadbir), atau minta pentadbir syarikat menjemput nombor anda.';

  @override
  String get regAnotherSubtitle => 'Daftar syarikat lain (anda menjadi pentadbir).';

  @override
  String get regName => 'Nama syarikat';

  @override
  String get regType => 'Jenis syarikat';

  @override
  String get regRegion => 'Wilayah';

  @override
  String get regSsm => 'Nombor SSM (pilihan)';

  @override
  String get regSsmHelp => 'Syarikat boleh mendaftar sekali dan mendapat satu percubaan';

  @override
  String get regBillingEmail => 'E-mel bil';

  @override
  String get regFirstSite => 'Cawangan pertama';

  @override
  String get regFirstSiteHelp => 'Tempat barang dihantar (boleh tambah kemudian)';

  @override
  String get regNameRequired => 'Sila masukkan nama syarikat';

  @override
  String get regZoneRequired => 'Sila pilih zon penghantaran cawangan';

  @override
  String get regSubmit => 'Daftar syarikat';

  @override
  String get regTrialNote =>
      'Syarikat baharu mendapat percubaan 30 hari dengan semua ciri Pro. Nombor telefon atau SSM yang pernah mencuba perlu bayar tempoh pertama dahulu.';

  @override
  String get registerAnother => 'Daftar syarikat lain';

  @override
  String get switchCompany => 'Tukar syarikat';

  @override
  String get navHome => 'Utama';

  @override
  String get navBrowse => 'Banding harga';

  @override
  String get navSites => 'Cawangan';

  @override
  String get navMembers => 'Ahli';

  @override
  String get navBilling => 'Pelan & bil';

  @override
  String get navInbox => 'Peti masuk';

  @override
  String get navCompany => 'Profil syarikat';

  @override
  String homeRoles(String roles) {
    return 'Peranan saya: $roles';
  }

  @override
  String get homeSuspended =>
      'Syarikat digantung: perubahan disekat dan cawangan tidak nampak harga. Sila hubungi sokongan.';

  @override
  String homeTrial(String date) {
    return 'Dalam percubaan hingga $date';
  }

  @override
  String homeActive(String plan, String date) {
    return '$plan, aktif hingga $date';
  }

  @override
  String homePastDue(String date) {
    return 'Invois lewat, tempoh tangguh hingga $date';
  }

  @override
  String get homeLapsed => 'Pelan tidak aktif: cawangan tidak nampak harga, sila bayar';

  @override
  String get homeManagePlan => 'Pelan & bil';

  @override
  String get homePlanManaged => 'Pelan diurus oleh pentadbir / kewangan syarikat anda';

  @override
  String get homePendingApprovals => 'Menunggu kelulusan saya';

  @override
  String get homeComingSoon => 'Permohonan dan kelulusan akan datang';

  @override
  String homeOpenInvites(int count) {
    return '$count jemputan belum diterima';
  }

  @override
  String get homeUnread => 'Pemberitahuan belum dibaca';

  @override
  String get homeQuickActions => 'Pintasan';

  @override
  String get homeMySites => 'Cawangan saya';

  @override
  String get browseHint =>
      'Pilih cawangan: zon penghantaran dan caj ikut cawangan itu. Barang yang sama dari beberapa pemborong dikumpul dan disusun ikut harga seunit.';

  @override
  String get browseSite => 'Cawangan';

  @override
  String get browseSearch => 'Cari barang atau pemborong';

  @override
  String get browseNoSite => 'Belum ada cawangan: tambah cawangan untuk banding harga';

  @override
  String get browseEmpty => 'Tiada barang dihantar ke cawangan ini';

  @override
  String get browsePricesHidden => 'Pelan syarikat tidak aktif: harga disembunyikan. Sila bayar dahulu.';

  @override
  String browseCompareCount(String name, int count) {
    return '$name ($count tawaran)';
  }

  @override
  String browsePack(String unit, int count) {
    return '$count unit / $unit';
  }

  @override
  String get browsePriceHidden => 'Harga tersembunyi';

  @override
  String browsePerPiece(String sen) {
    return '$sen sen seunit';
  }

  @override
  String browseMinQty(int qty) {
    return 'Min. $qty';
  }

  @override
  String browseShipping(String fee, int days) {
    return 'Penghantaran $fee, $days hari';
  }

  @override
  String get browseOutOfStock => 'Kehabisan stok';

  @override
  String get browseCheapest => 'Paling murah';

  @override
  String get sitesHint => 'Setiap cawangan ada zon penghantaran, alamat dan caj sendiri.';

  @override
  String sitesLimit(int count, int max) {
    return '($count daripada $max)';
  }

  @override
  String get sitesAdd => 'Tambah cawangan';

  @override
  String get sitesEdit => 'Ubah cawangan';

  @override
  String get sitesAdded => 'Cawangan ditambah';

  @override
  String get sitesArchive => 'Arkibkan';

  @override
  String get sitesArchived => 'Cawangan diarkibkan';

  @override
  String get sitesArchivedTag => 'Diarkibkan';

  @override
  String sitesArchiveTitle(String name) {
    return 'Arkibkan \"$name\"?';
  }

  @override
  String get sitesArchiveBody => 'Cawangan tidak boleh memesan lagi (rekod disimpan) dan tidak dikira dalam pelan.';

  @override
  String get sitesEmpty => 'Anda belum ada cawangan';

  @override
  String get sitesEmptyAdmin => 'Belum ada cawangan, tekan \"Tambah cawangan\"';

  @override
  String get siteName => 'Nama cawangan';

  @override
  String get siteZone => 'Zon penghantaran';

  @override
  String get siteAddress => 'Alamat';

  @override
  String get siteContact => 'Orang dihubungi';

  @override
  String get sitePhone => 'Telefon cawangan';

  @override
  String get siteCode => 'Kod cawangan (cth. KL01)';

  @override
  String get siteCostCenter => 'Pusat kos';

  @override
  String get siteRequired => 'Sila masukkan nama cawangan dan zon';

  @override
  String get membersHint =>
      'Peranan menentukan apa yang boleh dibuat; ahli tanpa semua cawangan hanya urus cawangan dipilih.';

  @override
  String membersLimit(int max) {
    return '(pelan membenarkan $max pengguna)';
  }

  @override
  String get membersTitle => 'Ahli';

  @override
  String get membersInvite => 'Jemput ahli';

  @override
  String membersEdit(String name) {
    return 'Ubah $name';
  }

  @override
  String get membersInvited => 'Dijemput: nombor ini menyertai selepas log masuk (akaun sedia ada ditambah sekarang)';

  @override
  String get membersRoles => 'Peranan (pilih satu atau lebih)';

  @override
  String get membersAllSites => 'Semua cawangan';

  @override
  String get membersAllSitesForced => 'Pentadbir dan kewangan sentiasa nampak semua cawangan';

  @override
  String get membersActive => 'Aktif';

  @override
  String get membersInactive => 'Tidak aktif';

  @override
  String get membersRemove => 'Buang';

  @override
  String membersRemoveTitle(String name) {
    return 'Buang $name?';
  }

  @override
  String get membersRemoveBody => 'Mereka tidak lagi nampak syarikat ini. Rekod lama disimpan.';

  @override
  String get membersRemoved => 'Dibuang';

  @override
  String get membersInvites => 'Jemputan belum diterima';

  @override
  String get membersNoInvites => 'Tiada';

  @override
  String get membersInviteExpired => 'Tamat tempoh';

  @override
  String membersInviteUntil(String time) {
    return 'Sah hingga $time';
  }

  @override
  String get membersCancelInvite => 'Batal jemputan';

  @override
  String get membersInviteCancelled => 'Jemputan dibatalkan';

  @override
  String get membersInviteHelp =>
      'Jemputan sah 14 hari. Orang itu menyertai secara automatik apabila log masuk dengan nombor itu.';

  @override
  String get membersSendInvite => 'Hantar jemputan';

  @override
  String get membersRoleRequired => 'Pilih sekurang-kurangnya satu peranan';

  @override
  String get membersSiteRequired => 'Pilih cawangan, atau hidupkan \"Semua cawangan\"';

  @override
  String get roleAdmin => 'Pentadbir';

  @override
  String get roleApprover => 'Pelulus';

  @override
  String get roleFinance => 'Kewangan';

  @override
  String get roleRequester => 'Pemohon';

  @override
  String get roleAdminHelp => 'Profil, cawangan, ahli, pelan; nampak semua';

  @override
  String get roleApproverHelp => 'Meluluskan permohonan cawangan sendiri';

  @override
  String get roleFinanceHelp => 'Invois, bayaran, padanan; nampak semua';

  @override
  String get roleRequesterHelp => 'Buat permohonan dan terima barang (cawangan sendiri)';

  @override
  String get typeCorporate => 'Korporat';

  @override
  String get typeFactory => 'Kilang';

  @override
  String get typeHotel => 'Hotel';

  @override
  String get typeRestaurantChain => 'Rangkaian restoran';

  @override
  String get typeGlc => 'GLC';

  @override
  String get typeOther => 'Lain-lain';

  @override
  String get subTrialing => 'Dalam percubaan';

  @override
  String get subActive => 'Aktif';

  @override
  String get subPastDue => 'Lewat';

  @override
  String get subLapsed => 'Tidak aktif';

  @override
  String get subNone => 'Tiada pelan';

  @override
  String get cycleMonthly => 'Bulanan';

  @override
  String get cycleAnnual => 'Tahunan';

  @override
  String get perMonth => '/ bulan';

  @override
  String get perYear => '/ tahun';

  @override
  String get planTrial => 'Percubaan';

  @override
  String get planStarter => 'Permulaan';

  @override
  String get planPro => 'Pro';

  @override
  String get planEnterprise => 'Perusahaan';

  @override
  String get featRequisitions => 'Permohonan & kelulusan';

  @override
  String get featMultiTier => 'Kelulusan berbilang peringkat';

  @override
  String get featBudgets => 'Bajet';

  @override
  String get featRfq => 'Permintaan sebut harga';

  @override
  String get featReverseAuction => 'Lelongan terbalik';

  @override
  String get featAiInsights => 'Pembantu kelulusan AI';

  @override
  String get featAiSpend => 'Analisis perbelanjaan AI';

  @override
  String get featStatements => 'Penyata & padanan';

  @override
  String get billingHint =>
      'Harga dikunci pada akaun anda: perbaharui tepat masa dan harga kekal. Tukar pelan bermula tempoh seterusnya.';

  @override
  String get billingCurrent => 'Pelan semasa';

  @override
  String get billingCustomPrice => 'Harga khas';

  @override
  String get billingUntil => 'Hingga';

  @override
  String get billingLocked => 'Harga terkunci';

  @override
  String get billingLimits => 'Had';

  @override
  String billingLimitsValue(String sites, String users) {
    return '$sites cawangan · $users pengguna';
  }

  @override
  String get billingNext => 'Tempoh seterusnya';

  @override
  String get billingNoAccess => 'Tidak aktif: cawangan tidak nampak harga. Bayar invois untuk pulihkan.';

  @override
  String get billingPlans => 'Pelan';

  @override
  String get billingQuote => 'Sebut harga (hubungi kami)';

  @override
  String get billingContactUs => 'Untuk Perusahaan sila hubungi kami; pasukan kami akan menetapkannya';

  @override
  String get billingChoose => 'Pilih';

  @override
  String billingChooseTitle(String plan) {
    return 'Tukar ke $plan?';
  }

  @override
  String billingChooseBody(String price, String per) {
    return 'Mulai tempoh seterusnya, $price $per (harga dikunci hari ini).';
  }

  @override
  String get billingPlanChanged => 'Pelan dikemas kini';

  @override
  String get billingCurrentTag => 'Semasa';

  @override
  String get billingNextTag => 'Tempoh seterusnya';

  @override
  String get billingInvoices => 'Invois';

  @override
  String get billingNoInvoices => 'Belum ada invois';

  @override
  String billingDue(String date) {
    return 'Tarikh akhir $date';
  }

  @override
  String billingPaidAt(String time) {
    return 'Dibayar $time';
  }

  @override
  String get billingPay => 'Bayar';

  @override
  String billingPayTitle(String no) {
    return 'Bayar invois $no';
  }

  @override
  String billingPayAmount(String amount) {
    return 'Jumlah $amount (dikira oleh pelayan)';
  }

  @override
  String get billingPayOpened =>
      'Halaman bayaran dibuka dalam tab baharu (FPX, DuitNow, kad). Kembali ke sini selepas selesai.';

  @override
  String get billingPayOpenThis => 'Sila buka halaman bayaran ini (FPX, DuitNow, kad):';

  @override
  String get billingPaidRefresh => 'Saya sudah bayar, muat semula';

  @override
  String get billingBankNote =>
      'Anda juga boleh bayar melalui pindahan bank (nyatakan nombor invois); pasukan kami akan tandakan dibayar.';

  @override
  String get billingPayments => 'Bayaran';

  @override
  String get billingNoPayments => 'Belum ada bayaran';

  @override
  String get invIssued => 'Belum bayar';

  @override
  String get invOverdue => 'Lewat';

  @override
  String get invPaid => 'Dibayar';

  @override
  String get invVoid => 'Batal';

  @override
  String get payPending => 'Menunggu';

  @override
  String get payPaid => 'Dibayar';

  @override
  String get payFailed => 'Gagal';

  @override
  String get payRefunded => 'Dipulangkan';

  @override
  String get inboxHint => 'Pemberitahuan anda (sama ada push diterima atau tidak)';

  @override
  String get inboxEmpty => 'Tiada pemberitahuan';

  @override
  String get inboxMarkAll => 'Tanda semua dibaca';

  @override
  String get inboxAllRead => 'Semua ditanda dibaca';

  @override
  String get inboxUnread => 'Baharu';

  @override
  String get inboxGeneric => 'Pemberitahuan';

  @override
  String inboxInvoiceIssued(String no) {
    return 'Invois pelan $no';
  }

  @override
  String inboxInvoiceIssuedBody(String amount, String date) {
    return 'Jumlah $amount, tarikh akhir $date';
  }

  @override
  String inboxInvoiceOverdue(String no) {
    return 'Invois pelan $no lewat';
  }

  @override
  String inboxInvoiceOverdueBody(String amount, String date) {
    return 'Jumlah $amount, tangguh hingga $date';
  }

  @override
  String get inboxTrialEnding => 'Percubaan hampir tamat';

  @override
  String inboxTrialEndingBody(String date) {
    return 'Tamat $date, sila pilih pelan';
  }

  @override
  String inboxTrialEndingChosen(String date) {
    return 'Tamat $date, pelan pilihan diteruskan selepas itu';
  }

  @override
  String inboxPaid(String amount) {
    return 'Bayaran diterima $amount';
  }

  @override
  String inboxPaidBody(String no) {
    return 'Invois $no dibayar, terima kasih!';
  }

  @override
  String get companyHint => 'Butiran untuk invois dan e-Invois.';

  @override
  String get companyReadOnly => 'Hanya pentadbir boleh mengubah.';

  @override
  String get companyLegalName => 'Nama berdaftar (seperti SSM)';

  @override
  String get companyTin => 'No. cukai (TIN)';

  @override
  String get companySst => 'Nombor SST';

  @override
  String get companyBillingContact => 'Orang hubungan bil';

  @override
  String get companyBillingAddress => 'Alamat bil';

  @override
  String get companyPhone => 'Telefon syarikat';

  @override
  String get unitCarton => 'karton';

  @override
  String get unitPack => 'pek';

  @override
  String get unitBag => 'beg';

  @override
  String get unitRoll => 'gulung';

  @override
  String get unitBundle => 'ikat';

  @override
  String get unitBox => 'kotak';

  @override
  String get unitPiece => 'biji';

  @override
  String get unitDozen => 'dozen';

  @override
  String get unitKg => 'kg';

  @override
  String get colCode => 'Kod';

  @override
  String get colStatus => 'Status';

  @override
  String get colRoles => 'Peranan';

  @override
  String get colSites => 'Cawangan';

  @override
  String get colInvoice => 'No. invois';

  @override
  String get colAmount => 'Jumlah';

  @override
  String get colDue => 'Tamat / dibayar';

  @override
  String get colTime => 'Masa';

  @override
  String get colMethod => 'Kaedah';

  @override
  String get colExpires => 'Sah hingga';

  @override
  String get colSupplier => 'Pembekal · produk';

  @override
  String get colPack => 'Pek';

  @override
  String get colPrice => 'Harga';

  @override
  String get colPerPiece => 'Seunit';

  @override
  String get colMinQty => 'Min. pesanan';

  @override
  String get colShipping => 'Penghantaran';

  @override
  String get statusInUse => 'Aktif';

  @override
  String get homeOverview => 'Ringkasan';

  @override
  String get navRequisitions => 'Permohonan';

  @override
  String get navApprovals => 'Kelulusan';

  @override
  String get navPurchaseOrders => 'Pesanan belian';

  @override
  String get navRules => 'Peraturan lulus';

  @override
  String get navBudgets => 'Bajet';

  @override
  String get open => 'Buka';

  @override
  String get remove => 'Buang';

  @override
  String get filterAll => 'Semua';

  @override
  String get filterMine => 'Saya punya';

  @override
  String get filterEnded => 'Ditolak / dibatal';

  @override
  String get colSite => 'Cawangan';

  @override
  String get colRequester => 'Pemohon';

  @override
  String get colItem => 'Barang';

  @override
  String get colQty => 'Kuantiti';

  @override
  String get colRequisition => 'Permohonan';

  @override
  String get colSubmitted => 'Dihantar';

  @override
  String get colPoNo => 'No. PO';

  @override
  String get colIssued => 'Dihantar';

  @override
  String get homeNotApprover => 'Anda bukan pelulus';

  @override
  String get homeMyRequisitions => 'Permohonan saya yang belum selesai';

  @override
  String get homeOpenPos => 'Pesanan belian belum sampai';

  @override
  String get browseAdd => 'Tambah ke permohonan';

  @override
  String browseAdded(String name) {
    return 'Ditambah ke permohonan: $name';
  }

  @override
  String get browseOpenDraft => 'Lihat';

  @override
  String get reqDraft => 'Draf';

  @override
  String get reqPending => 'Menunggu kelulusan';

  @override
  String get reqReturned => 'Dikembalikan';

  @override
  String get reqRejected => 'Ditolak';

  @override
  String get reqApproved => 'Diluluskan';

  @override
  String get reqPartiallyOrdered => 'Sebahagian dipesan';

  @override
  String get reqOrdered => 'Dipesan';

  @override
  String get reqClosed => 'Selesai';

  @override
  String get reqCancelled => 'Dibatalkan';

  @override
  String reqPendingStep(int step, int total) {
    return 'Menunggu kelulusan (peringkat $step / $total)';
  }

  @override
  String get poIssued => 'Dihantar, menunggu pembekal';

  @override
  String get poAcknowledged => 'Disahkan pembekal';

  @override
  String get poPartiallyReceived => 'Sebahagian diterima';

  @override
  String get poReceived => 'Diterima';

  @override
  String get poClosed => 'Selesai';

  @override
  String get poCancelled => 'Dibatalkan';

  @override
  String poSupplier(String status) {
    return 'Pembekal: $status';
  }

  @override
  String get orderPending => 'Belum disahkan';

  @override
  String get orderConfirmed => 'Disahkan';

  @override
  String get orderOutOfStock => 'Habis stok';

  @override
  String get orderDelivering => 'Dalam penghantaran';

  @override
  String get orderDelivered => 'Telah dihantar';

  @override
  String get orderCancelled => 'Dibatalkan';

  @override
  String get lineOpen => 'Belum dipesan';

  @override
  String get lineSourcing => 'Perlu sebut harga';

  @override
  String get lineOrdered => 'Dipesan';

  @override
  String get lineCancelled => 'Dibatalkan';

  @override
  String get lineNoSupplier => 'Belum ada pembekal';

  @override
  String get lineNoPrice => 'Tiada harga';

  @override
  String get lineFreeText => 'Tiada dalam katalog';

  @override
  String lineNo(int n) {
    return 'Baris $n';
  }

  @override
  String get sevHigh => 'Tinggi';

  @override
  String get sevMedium => 'Sederhana';

  @override
  String get sevLow => 'Nota';

  @override
  String get decPending => 'Belum';

  @override
  String get decApproved => 'Diluluskan';

  @override
  String get decRejected => 'Ditolak';

  @override
  String get decReturned => 'Dikembalikan';

  @override
  String get decSkipped => 'Dilangkau';

  @override
  String get probUnavailable => 'Tidak lagi tersedia';

  @override
  String get probNotDelivering => 'Tiada penghantaran ke sini';

  @override
  String get probLocked => 'Harga tersembunyi';

  @override
  String get probOutOfStock => 'Habis stok';

  @override
  String get probBelowMinQty => 'Bawah kuantiti minimum';

  @override
  String probBelowMinQtyN(int qty) {
    return 'Min. $qty';
  }

  @override
  String get probBelowMinOrder => 'Bawah pesanan minimum';

  @override
  String get probUnknown => 'Masalah';

  @override
  String get requisitionsHint =>
      'Kakitangan membuat permohonan; selepas diluluskan mengikut peraturan, ia menjadi pesanan belian kepada pembekal.';

  @override
  String get requisitionsEmpty => 'Tiada permohonan';

  @override
  String get requisitionsEmptyNew =>
      'Tiada permohonan. Tekan \"Permohonan baharu\", atau tambah barang dari halaman Banding.';

  @override
  String get reqNew => 'Permohonan baharu';

  @override
  String get reqNewHelp =>
      'Pilih cawangan penghantaran. Kemudian pilih barang di halaman Banding, atau tambah barang yang tiada dalam katalog.';

  @override
  String get reqDeliverTo => 'Hantar ke';

  @override
  String get reqTitleLabel => 'Tajuk (pilihan)';

  @override
  String reqLineCount(int count) {
    return '$count baris';
  }

  @override
  String get reqNotSubmitted => 'Belum dihantar';

  @override
  String flagsHigh(int count) {
    return '$count perlu disemak';
  }

  @override
  String flagsSome(int count) {
    return '$count nota';
  }

  @override
  String get goApprove => 'Semak';

  @override
  String get approvalsHint =>
      'Permohonan yang menunggu anda, yang terawal dahulu. Buka untuk lihat penemuan sistem, kemudian buat keputusan.';

  @override
  String get approvalsEmpty => 'Tiada yang menunggu kelulusan anda';

  @override
  String reqSubtitle(String site, String requester) {
    return '$site · dimohon oleh $requester';
  }

  @override
  String reqWaitingFor(int step, int total, String who) {
    return 'Peringkat $step / $total · menunggu: $who';
  }

  @override
  String get reqHasProblems => 'Ada baris bermasalah (lihat tanda merah); betulkan sebelum hantar';

  @override
  String get reqEmpty => 'Masih kosong: pilih barang atau tambah yang tiada dalam katalog';

  @override
  String get reqApprovedIssue => 'Diluluskan; pesanan belian boleh dihantar';

  @override
  String get reqPartiallyHint => 'Ada baris belum dipesan (menunggu sebut harga, atau pembekal tidak dapat dipesan)';

  @override
  String reqInclShipping(String amount) {
    return 'termasuk penghantaran $amount';
  }

  @override
  String get reqSubmit => 'Hantar untuk kelulusan';

  @override
  String reqSubmittedPending(int steps) {
    return 'Dihantar; $steps peringkat kelulusan';
  }

  @override
  String get reqSubmittedAuto => 'Jumlah kecil tanpa isu: diluluskan secara automatik';

  @override
  String get approve => 'Luluskan';

  @override
  String get returnForChanges => 'Kembalikan';

  @override
  String get reject => 'Tolak';

  @override
  String get issuePo => 'Hantar pesanan belian';

  @override
  String get cancelReq => 'Batal permohonan';

  @override
  String approveTitle(String no) {
    return 'Luluskan $no?';
  }

  @override
  String get approveComment => 'Ulasan (pilihan)';

  @override
  String get approveHighWarning => 'Permohonan ini ada penemuan penting. Sila baca pembantu dahulu.';

  @override
  String get approved => 'Diluluskan';

  @override
  String returnTitle(String no) {
    return 'Kembalikan $no?';
  }

  @override
  String rejectTitle(String no) {
    return 'Tolak $no?';
  }

  @override
  String get reasonLabel => 'Sebab';

  @override
  String get reasonRequired => 'Sila nyatakan sebab';

  @override
  String get returnHelp => 'Pemohon akan dimaklumkan dan boleh membetulkan serta hantar semula.';

  @override
  String get rejectHelp => 'Permohonan ini ditamatkan; pemohon akan dimaklumkan.';

  @override
  String get returned => 'Dikembalikan';

  @override
  String get rejected => 'Ditolak';

  @override
  String returnedBecause(String reason) {
    return 'Dikembalikan: $reason';
  }

  @override
  String rejectedBecause(String reason) {
    return 'Ditolak: $reason';
  }

  @override
  String cancelReqTitle(String no) {
    return 'Batal $no?';
  }

  @override
  String get cancelReqBody => 'Tindakan ini tidak boleh dibuat asal.';

  @override
  String get reqCancelledDone => 'Dibatalkan';

  @override
  String issueDone(int count) {
    return '$count pesanan belian dihantar.';
  }

  @override
  String issueSkipped(String supplier, String reason) {
    return '$supplier tidak dipesan ($reason).';
  }

  @override
  String get issueReapproval => 'Harga naik melebihi jumlah diluluskan: dihantar semula untuk kelulusan.';

  @override
  String get reqNeededBy => 'Diperlukan pada';

  @override
  String get reqNeededByNone => 'Tidak ditetapkan';

  @override
  String get reqSubmittedAt => 'Dihantar';

  @override
  String get reqRule => 'Peraturan';

  @override
  String get reqNote => 'Nota';

  @override
  String get reqLines => 'Barang';

  @override
  String get reqNoLines => 'Belum ada barang';

  @override
  String get reqAddProduct => 'Pilih barang';

  @override
  String get reqAddFreeText => 'Tambah barang luar katalog';

  @override
  String get reqEditHeader => 'Ubah tajuk, tarikh dan nota';

  @override
  String reqUnpriced(int count) {
    return '$count baris tiada harga: tidak termasuk dalam jumlah; sebut harga diperlukan selepas kelulusan.';
  }

  @override
  String reqGroupShort(String supplier, String amount) {
    return '$supplier: kurang $amount daripada pesanan minimum';
  }

  @override
  String get qtyLess => 'Kurang satu (buang jika tinggal satu)';

  @override
  String get qtyMore => 'Tambah satu';

  @override
  String get freeTextHelp =>
      'Tulis barang yang tiada di platform. Anggaran harga adalah pilihan: sebut harga diminta selepas kelulusan.';

  @override
  String get freeTextDesc => 'Apa yang diperlukan (jenama, spesifikasi)';

  @override
  String get freeTextUnit => 'Unit';

  @override
  String get freeTextPrice => 'Anggaran harga seunit (pilihan)';

  @override
  String get freeTextNeedDesc => 'Sila terangkan barang';

  @override
  String get freeTextNeedQty => 'Kuantiti mesti 1 hingga 100000';

  @override
  String get freeTextBadPrice => 'Harga tidak difahami (cth. 12.50)';

  @override
  String get approvalSteps => 'Kelulusan';

  @override
  String stepLine(int n, String who) {
    return 'Peringkat $n: $who';
  }

  @override
  String stepNo(int n) {
    return 'Peringkat $n';
  }

  @override
  String get stepCurrent => 'Sedang menunggu di peringkat ini';

  @override
  String get stepWaiting => 'Belum tiba';

  @override
  String get stepAuto => 'Diluluskan automatik oleh peraturan';

  @override
  String get timeline => 'Sejarah';

  @override
  String get actorSystem => 'Sistem';

  @override
  String get evCreate => 'Draf dibuat';

  @override
  String get evSubmit => 'Dihantar untuk kelulusan';

  @override
  String get evSubmitAuto => 'Dihantar dan diluluskan automatik';

  @override
  String get evApprove => 'Peringkat diluluskan';

  @override
  String get evApproveFinal => 'Diluluskan';

  @override
  String get evReturn => 'Dikembalikan';

  @override
  String get evReject => 'Ditolak';

  @override
  String get evCancel => 'Dibatalkan';

  @override
  String get evIssue => 'Pesanan belian dihantar';

  @override
  String get evReapproval => 'Harga naik; kelulusan dimulakan semula';

  @override
  String get assistantTitle => 'Pembantu kelulusan';

  @override
  String get assistantHint => 'Ditemui oleh peraturan tetap sistem. Keputusan di tangan anda.';

  @override
  String get assistantNoFlags => 'Tiada perkara yang perlu disemak';

  @override
  String get assistantAutoBlocked =>
      'Jumlah dalam had kelulusan automatik, tetapi ada penemuan penting, jadi perlu diluluskan oleh orang.';

  @override
  String budgetAfterLeft(String amount, String left) {
    return 'Bajet bulan ini $amount; baki $left selepas ini';
  }

  @override
  String budgetAfterOver(String amount, String over) {
    return 'Bajet bulan ini $amount; ini akan melebihinya sebanyak $over';
  }

  @override
  String get flagSplit => 'Mungkin dipecahkan';

  @override
  String flagSplitBody(int count, String list, String combined, String limit) {
    return '$count permohonan berkaitan dalam 72 jam: $list. Jumlah $combined, melebihi had kelulusan $limit.';
  }

  @override
  String get flagOverBudget => 'Melebihi bajet';

  @override
  String flagOverBudgetBody(String amount, String used, String over) {
    return 'Bajet $amount, digunakan atau dikomit $used; ini akan melebihinya sebanyak $over.';
  }

  @override
  String get flagAboveBenchmark => 'Harga melebihi pasaran';

  @override
  String flagAboveBenchmarkBody(String price, String median, String pct) {
    return '$price sen sebiji; median pasaran $median sen; $pct% lebih tinggi.';
  }

  @override
  String get flagAboveLastPaid => 'Lebih mahal daripada kali lepas';

  @override
  String flagAboveLastPaidBody(String price, String date, String last, String pct) {
    return '$price sen sebiji; kali lepas $last sen pada $date; $pct% lebih tinggi.';
  }

  @override
  String get flagCheaper => 'Lebih murah di tempat lain';

  @override
  String flagCheaperBody(String supplier, String best, String chosen, String pct) {
    return '$supplier menawarkan $best sen sebiji, $pct% lebih rendah daripada $chosen sen yang dipilih.';
  }

  @override
  String get flagUnusualQty => 'Kuantiti luar biasa';

  @override
  String flagUnusualQtyBody(int qty, int count, int median) {
    return '$qty biji kali ini; biasanya $median (median $count pesanan).';
  }

  @override
  String get flagNewSupplier => 'Pembekal baharu';

  @override
  String flagNewSupplierBody(String supplier) {
    return 'Syarikat belum pernah membeli daripada $supplier.';
  }

  @override
  String get flagFreeText => 'Baris tanpa harga';

  @override
  String flagFreeTextBody(int count) {
    return '$count baris tiada harga dan perlu sebut harga dahulu.';
  }

  @override
  String get aiTitle => 'Ringkasan AI';

  @override
  String aiSuggests(String what) {
    return 'Cadangan AI: $what';
  }

  @override
  String get aiApprove => 'luluskan';

  @override
  String get aiReview => 'semak dahulu';

  @override
  String get aiReject => 'jangan luluskan';

  @override
  String get aiYouDecide => 'Cadangan sahaja; anda yang memutuskan';

  @override
  String get aiWriting => 'AI sedang menulis ringkasan…';

  @override
  String get aiPending => 'AI masih menulis. Semak semula sebentar lagi.';

  @override
  String get aiAgain => 'Analisis semula';

  @override
  String get aiNotConfigured => 'Ringkasan AI belum disediakan (penemuan di atas masih terpakai)';

  @override
  String get aiTooMany => 'Terlalu banyak ringkasan AI; cuba lagi nanti';

  @override
  String get aiFailed => 'Ringkasan AI gagal; cuba lagi nanti (penemuan di atas masih terpakai)';

  @override
  String get aiNotInPlan => 'Pelan anda tidak termasuk ringkasan AI (penemuan di atas masih dipaparkan)';

  @override
  String get purchaseOrdersHint =>
      'Selepas kelulusan, setiap pembekal menerima satu pesanan belian. Bagi mereka ia pesanan biasa untuk disahkan dan dihantar.';

  @override
  String get purchaseOrdersEmpty => 'Tiada pesanan belian';

  @override
  String poSubtitle(String supplier, String site) {
    return '$supplier → $site';
  }

  @override
  String get poCancel => 'Batal pesanan belian';

  @override
  String poCancelTitle(String no) {
    return 'Batal $no?';
  }

  @override
  String get poCancelHelp =>
      'Pembekal akan dimaklumkan. Baris kembali ke \"belum dipesan\" supaya boleh dipesan daripada pembekal lain.';

  @override
  String get poCancelDone => 'Pesanan belian dibatalkan';

  @override
  String get poOrderNo => 'No. pesanan';

  @override
  String get poIssuedBy => 'Dihantar oleh';

  @override
  String get poTerms => 'Bayaran';

  @override
  String get poCod => 'Bayar semasa terima';

  @override
  String poCreditDays(int days) {
    return 'Kredit $days hari';
  }

  @override
  String get poExpected => 'Jangkaan penghantaran';

  @override
  String get poSupplierDelivered => 'Pembekal tanda telah dihantar';

  @override
  String get poClosedOos => 'Pembekal kehabisan stok';

  @override
  String get poReceivingLater => 'Penerimaan, invois dan padanan akan datang dalam keluaran seterusnya.';

  @override
  String get poProgress => 'Kemajuan pembekal';

  @override
  String get rulesHint =>
      'Apabila permohonan dihantar, peraturan pertama (atas ke bawah) yang semua syaratnya dipenuhi menentukan pelulus. Jika tiada: satu peringkat, oleh pelulus.';

  @override
  String get rulesEmpty => 'Belum ada peraturan: setiap permohonan perlu satu kelulusan oleh pelulus.';

  @override
  String get rulesFooter =>
      'Pemohon tidak boleh meluluskan permohonan sendiri; seorang hanya boleh meluluskan satu peringkat bagi setiap permohonan. Tiada kelulusan automatik jika ada penemuan penting.';

  @override
  String get rulesSingleTier => 'Pelan anda membenarkan satu peringkat bagi setiap peraturan.';

  @override
  String get rulesSaved => 'Peraturan disimpan';

  @override
  String get ruleAdd => 'Tambah peraturan';

  @override
  String get ruleEdit => 'Ubah peraturan';

  @override
  String get ruleOrder => 'Turutan';

  @override
  String get ruleName => 'Nama peraturan';

  @override
  String get ruleWhen => 'Bila digunakan';

  @override
  String get ruleWho => 'Siapa meluluskan';

  @override
  String get ruleAny => 'Semua permohonan';

  @override
  String ruleUpTo(String max) {
    return 'Hingga $max';
  }

  @override
  String ruleFrom(String min) {
    return 'Dari $min';
  }

  @override
  String ruleBetween(String min, String max) {
    return '$min hingga $max';
  }

  @override
  String get ruleOverBudget => 'Hanya jika melebihi bajet';

  @override
  String get ruleAuto => 'Lulus automatik';

  @override
  String ruleDeleteTitle(String name) {
    return 'Buang peraturan \"$name\"?';
  }

  @override
  String get rulePriority => 'Turutan';

  @override
  String get rulePriorityHelp => 'Nombor lebih kecil disemak dahulu.';

  @override
  String get ruleMin => 'Jumlah dari (pilihan)';

  @override
  String get ruleMax => 'Jumlah hingga (pilihan)';

  @override
  String get ruleSites => 'Cawangan ini sahaja (tiada = semua)';

  @override
  String get ruleCategories => 'Permohonan dengan kategori ini sahaja (tiada = semua)';

  @override
  String get ruleOverBudgetOnly => 'Guna peraturan ini hanya jika melebihi bajet';

  @override
  String get ruleNeedsBudgetPlan => 'Pelan anda tidak termasuk bajet';

  @override
  String get ruleAutoSwitch => 'Lulus secara automatik (tiada pelulus diperlukan)';

  @override
  String get ruleAutoHelp => 'Tidak digunakan jika ada penemuan penting (seperti pecahan); pelulus yang memutuskan.';

  @override
  String ruleStepRole(String role) {
    return 'Peranan: $role';
  }

  @override
  String get ruleAddStep => 'Tambah peringkat';

  @override
  String get ruleActive => 'Peraturan aktif';

  @override
  String get ruleNeedName => 'Sila namakan peraturan';

  @override
  String get ruleBadAmount => 'Jumlah tidak difahami, atau \"dari\" melebihi \"hingga\"';

  @override
  String get ruleNeedStep => 'Sekurang-kurangnya satu peringkat diperlukan';

  @override
  String get budgetsHint =>
      'Tetapkan jumlah bulanan bagi cawangan atau kategori. Perbelanjaan yang dihantar dan dikomit dikira sebagai digunakan; pembantu menanda permohonan yang akan melebihinya.';

  @override
  String get budgetsNotInPlan => 'Pelan anda tidak termasuk bajet.';

  @override
  String get budgetsEmpty => 'Tiada bajet bulan ini';

  @override
  String get budgetsSaved => 'Bajet disimpan';

  @override
  String get budgetsFooter =>
      'Jumlah ialah nilai barang tanpa penghantaran. Buat masa ini \"dihantar\" mengikut tanda pembekal; keluaran seterusnya menggunakan resit penerimaan.';

  @override
  String get budgetAdd => 'Tambah bajet';

  @override
  String budgetMonth(String month) {
    return 'Bajet bagi $month';
  }

  @override
  String get budgetScope => 'Meliputi';

  @override
  String get budgetAmount => 'Bajet';

  @override
  String get budgetReceived => 'Dihantar';

  @override
  String get budgetCommitted => 'Dikomit';

  @override
  String get budgetRemaining => 'Baki';

  @override
  String get budgetAllSites => 'Semua cawangan';

  @override
  String get budgetAllCategories => 'Semua kategori';

  @override
  String get budgetCategory => 'Kategori';

  @override
  String budgetOverBy(String amount) {
    return 'Terlebih $amount';
  }

  @override
  String get budgetEditTitle => 'Ubah bajet (RM)';

  @override
  String get budgetDeleteTitle => 'Buang bajet ini?';

  @override
  String get budgetBadAmount => 'Jumlah tidak difahami (cth. 5000)';

  @override
  String get budgetDuplicate => 'Cawangan dan kategori ini sudah ada bajet';

  @override
  String inboxPrSubmitted(String no) {
    return 'Permohonan $no menunggu kelulusan anda';
  }

  @override
  String inboxPrSubmittedBody(String requester, String site, String amount) {
    return '$requester ($site) memohon $amount';
  }

  @override
  String inboxPrApproved(String no) {
    return 'Permohonan $no diluluskan';
  }

  @override
  String inboxPrReturned(String no) {
    return 'Permohonan $no dikembalikan';
  }

  @override
  String inboxPrRejected(String no) {
    return 'Permohonan $no tidak diluluskan';
  }

  @override
  String inboxPrReason(String by, String reason) {
    return '$by: $reason';
  }

  @override
  String inboxPoIssued(String no) {
    return 'Pesanan belian dihantar untuk $no';
  }

  @override
  String inboxPoBlocked(String no) {
    return 'Permohonan $no: pesanan belian tidak dihantar';
  }

  @override
  String get inboxPoBlockedReapproval => 'Harga naik; perlu diluluskan semula';

  @override
  String inboxPoBlockedSupplier(String supplier, String po) {
    return '$supplier kehabisan stok; $po dibatalkan';
  }

  @override
  String get inboxPoBlockedSkipped => 'Ada pembekal tidak dapat dipesan; buka permohonan';

  @override
  String get errStateChanged => 'Dokumen ini telah berubah; sila muat semula';

  @override
  String get errReqEmpty => 'Permohonan kosong';

  @override
  String get errReqProblems => 'Ada baris bermasalah; betulkan dahulu';

  @override
  String get errPriceChanged => 'Harga baru berubah; sila semak jumlah semula';

  @override
  String errNoApprover(String step) {
    return 'Tiada pelulus untuk peringkat $step; minta admin semak peraturan dan ahli';
  }

  @override
  String get errStepDecided => 'Peringkat ini telah diputuskan';

  @override
  String get errApproveOwn => 'Anda tidak boleh meluluskan permohonan sendiri';

  @override
  String get errApprovedStep => 'Anda telah meluluskan peringkat lain permohonan ini';

  @override
  String get errNeedReason => 'Sila nyatakan sebab';

  @override
  String get errInvalidRules => 'Ada yang tidak sah dalam peraturan; sila semak';

  @override
  String get errLocked => 'Harga pembekal ini tersembunyi (pelan syarikat tidak aktif?)';

  @override
  String get errUsePo => 'Pesanan ini milik pesanan belian; batalkan di sana';

  @override
  String get navReceiving => 'Penerimaan';

  @override
  String get navInvoices => 'Invois';

  @override
  String get navSuppliers => 'Pembekal & kredit';

  @override
  String get navStatements => 'Penyata';

  @override
  String get recvHint =>
      'Pesanan belian yang disahkan pembekal. Rekod barang yang sampai di sini: boleh terima beberapa kali dan tolak barang rosak atau salah.';

  @override
  String get recvFilterOpen => 'Belum diterima';

  @override
  String get recvFilterDone => 'Sudah diterima';

  @override
  String get recvEmpty => 'Tiada pesanan belian menunggu penerimaan';

  @override
  String get recvEmptyDone => 'Belum ada pesanan belian yang diterima';

  @override
  String get recvColReceived => 'Diterima';

  @override
  String recvProgress(String received, String total) {
    return '$received / $total';
  }

  @override
  String get recvReceive => 'Terima';

  @override
  String recvTitle(String no) {
    return 'Terima $no';
  }

  @override
  String get recvNotAllowed =>
      'Pesanan belian ini tidak boleh diterima sekarang (belum disahkan, sudah lengkap, atau bukan tapak anda).';

  @override
  String get recvLinesTitle => 'Apa yang sampai kali ini';

  @override
  String get recvAllArrived => 'Semua sampai';

  @override
  String get recvDoNo => 'No. pesanan hantaran (pilihan)';

  @override
  String get recvNote => 'Catatan (pilihan)';

  @override
  String get recvConfirm => 'Sahkan penerimaan';

  @override
  String get recvFinal => 'Tidak boleh diubah selepas dihantar; minta admin batalkan jika salah.';

  @override
  String get recvNeedReason => 'Pilih sebab untuk barang yang ditolak';

  @override
  String get recvDone => 'Penerimaan direkod';

  @override
  String recvLineInfo(int qty, String unit, int received, int remaining) {
    return 'Dipesan $qty $unit · sampai $received · baki $remaining';
  }

  @override
  String get recvArrived => 'Sampai';

  @override
  String get recvRejected => 'Ditolak';

  @override
  String get recvReason => 'Sebab';

  @override
  String recvVoidTitle(String no) {
    return 'Batalkan penerimaan $no?';
  }

  @override
  String get recvVoidHelp =>
      'Kuantiti dikembalikan supaya boleh diterima semula. Kuantiti pada invois yang diluluskan tidak boleh dibatalkan.';

  @override
  String get recvVoidDone => 'Penerimaan dibatalkan';

  @override
  String get recvReceipts => 'Rekod penerimaan';

  @override
  String get recvColGrn => 'No. penerimaan';

  @override
  String get recvColWhen => 'Masa';

  @override
  String get recvColBy => 'Diterima oleh';

  @override
  String get recvColItems => 'Item';

  @override
  String get recvVoided => 'Dibatalkan';

  @override
  String get recvAuto => 'Automatik';

  @override
  String recvLineRejected(String name, int accepted, int rejected, String reason) {
    return '$name: $accepted diterima, $rejected ditolak ($reason)';
  }

  @override
  String recvLineAccepted(String name, int n) {
    return '$name: $n diterima';
  }

  @override
  String get recvVoid => 'Batal';

  @override
  String get rejectDamaged => 'Rosak';

  @override
  String get rejectWrongItem => 'Barang salah';

  @override
  String get rejectExpired => 'Tamat tempoh';

  @override
  String get rejectQuality => 'Masalah kualiti';

  @override
  String get rejectOther => 'Lain-lain';

  @override
  String get invHint =>
      'Invois pembekal. Setiap baris telah disemak dengan pesanan belian dan barang diterima: luluskan yang sepadan, semak yang tidak sepadan.';

  @override
  String get invEmpty => 'Tiada invois';

  @override
  String get invColNo => 'No. invois';

  @override
  String get invColMatch => 'Padanan';

  @override
  String get invColDue => 'Tarikh akhir';

  @override
  String invExceptionLines(int n) {
    return '$n baris berbeza';
  }

  @override
  String invApproveTitle(String no) {
    return 'Luluskan invois $no?';
  }

  @override
  String get invApproveExceptionHelp =>
      'Invois ini berbeza daripada pesanan belian atau barang diterima. Tulis sebab kelulusan (contoh: pembekal sudah hantar baki).';

  @override
  String invApproveBody(String amount, String date) {
    return 'Jumlah $amount, perlu dibayar $date. Selepas diluluskan ia masuk ke penyata bulanan.';
  }

  @override
  String get invApprove => 'Luluskan';

  @override
  String get invApproved => 'Invois diluluskan';

  @override
  String invDisputeTitle(String no) {
    return 'Pertikai invois $no?';
  }

  @override
  String get invDisputeHelp => 'Nyatakan apa yang salah. Pembekal dimaklumkan dan perlu batal serta keluarkan semula.';

  @override
  String get invDisputed => 'Pembekal dimaklumkan';

  @override
  String get invDispute => 'Pertikai';

  @override
  String invTitle(String no) {
    return 'Invois $no';
  }

  @override
  String invSubtitle(String supplier, String po) {
    return '$supplier · pesanan belian $po';
  }

  @override
  String invBreakdown(String goods, String shipping, String tax) {
    return 'Barang $goods + hantaran $shipping + cukai $tax';
  }

  @override
  String get invDate => 'Tarikh invois';

  @override
  String get invApprovedBy => 'Diluluskan oleh';

  @override
  String get invExceptionNote => 'Catatan kelulusan';

  @override
  String get invDisputeReason => 'Pertikaian';

  @override
  String get invVoidReason => 'Sebab batal';

  @override
  String get invMatchTitle => 'Padanan 3 hala: pesanan / diterima / invois';

  @override
  String get invColOrdered => 'Dipesan';

  @override
  String get invColReceived => 'Diterima';

  @override
  String get invColInvoiced => 'Diinvois';

  @override
  String get invColPoPrice => 'Harga pesanan';

  @override
  String get invColPrice => 'Harga invois';

  @override
  String get invColResult => 'Keputusan';

  @override
  String invShippingOver(String invoiced, String allowed) {
    return 'Caj hantaran $invoiced, tetapi hanya $allowed daripada caj hantaran pesanan yang boleh diinvois.';
  }

  @override
  String get invMatchFooter =>
      'Nombor dalam kurungan ialah kuantiti pada invois lain. Baris dikira berbeza hanya jika melebihi toleransi syarikat.';

  @override
  String get invStDraft => 'Draf';

  @override
  String get invStSubmitted => 'Dihantar';

  @override
  String get invStMatched => 'Sepadan';

  @override
  String get invStException => 'Tidak sepadan';

  @override
  String get invStApproved => 'Diluluskan';

  @override
  String get invStDisputed => 'Dipertikai';

  @override
  String get invStPaid => 'Dibayar';

  @override
  String get invStVoid => 'Dibatalkan';

  @override
  String get matchMatched => 'Sepadan';

  @override
  String get matchPrice => 'Harga lebih tinggi';

  @override
  String get matchQty => 'Lebih daripada diterima';

  @override
  String get matchNotReceived => 'Belum diterima';

  @override
  String get matchNotOrdered => 'Tiada dalam pesanan';

  @override
  String get creditHint =>
      'Setiap pembekal yang pernah dipesan: bayar semasa terima atau tempoh kredit. Terma kredit berkuat kuasa selepas pembekal setuju; platform tidak mengendalikan wang.';

  @override
  String get creditEmpty => 'Belum pernah memesan daripada mana-mana pembekal';

  @override
  String get creditColTerms => 'Terma bayaran';

  @override
  String get creditColLimit => 'Had kredit';

  @override
  String get creditColUsed => 'Tertunggak';

  @override
  String get creditColPending => 'Permohonan';

  @override
  String creditPoCount(int n) {
    return '$n pesanan belian';
  }

  @override
  String get creditNoLimit => 'Tiada had';

  @override
  String creditPending(int days, String limit) {
    return 'Menunggu: $days hari, had $limit';
  }

  @override
  String get creditDeclined => 'Pembekal menolak';

  @override
  String get creditRevokedState => 'Kredit ditarik balik';

  @override
  String get creditChange => 'Ubah terma';

  @override
  String get creditRequest => 'Mohon kredit';

  @override
  String get creditRevoke => 'Tarik balik';

  @override
  String get creditFooter =>
      'Tertunggak = invois diluluskan yang belum dibayar penuh + pesanan belian yang belum diinvois. Pesanan baharu ditahan jika melebihi had.';

  @override
  String get creditRequested => 'Permohonan dihantar kepada pembekal';

  @override
  String creditRevokeTitle(String name) {
    return 'Tarik balik terma kredit dengan $name?';
  }

  @override
  String get creditRevokeBody =>
      'Pesanan belian baharu menjadi bayar semasa terima; yang sudah dihantar kekal dengan terma asal.';

  @override
  String get creditRevoked => 'Terma kredit ditarik balik';

  @override
  String creditRequestTitle(String name) {
    return 'Mohon kredit daripada $name';
  }

  @override
  String get creditRequestHelp => 'Terma semasa kekal sehingga pembekal setuju. Pembekal boleh mengubah hari dan had.';

  @override
  String creditDaysOption(int days) {
    return '$days hari';
  }

  @override
  String get creditLimitLabel => 'Had kredit (pilihan)';

  @override
  String get creditLimitHelp => 'Kosong = tiada had';

  @override
  String get creditSend => 'Hantar permohonan';

  @override
  String get stmtHint =>
      'Satu bagi setiap pembekal setiap bulan: invois diluluskan yang belum dibayar penuh. Anda bayar terus kepada pembekal; ini hanya rekod, dan bayaran dikira selepas pembekal sahkan.';

  @override
  String get stmtEmpty => 'Belum ada penyata (dikeluarkan pada 1 hb untuk bulan sebelumnya)';

  @override
  String get stmtColNo => 'No. penyata';

  @override
  String get stmtColMonth => 'Bulan';

  @override
  String get stmtColTotal => 'Jumlah';

  @override
  String get stmtColDue => 'Baki';

  @override
  String get stmtSettled => 'Selesai';

  @override
  String get stmtOpen => 'Belum selesai';

  @override
  String stmtSubtitle(String supplier, String month) {
    return '$supplier · $month';
  }

  @override
  String stmtTotals(String total, String paid) {
    return 'Jumlah $total, dibayar $paid';
  }

  @override
  String get stmtInvoices => 'Invois dalam penyata ini';

  @override
  String get payTitle => 'Rekod bayaran';

  @override
  String get payEmpty => 'Belum ada rekod bayaran';

  @override
  String get payColDate => 'Tarikh bayar';

  @override
  String get payColReference => 'Rujukan';

  @override
  String payUnallocated(String amount) {
    return 'Terlebih bayar $amount';
  }

  @override
  String get payFooter =>
      'Platform tidak mengendalikan wang. Selepas pembekal sahkan terimaan, jumlah ditolak daripada invois paling awal perlu dibayar.';

  @override
  String get payRecorded => 'Direkod; menunggu pengesahan pembekal';

  @override
  String get payRecord => 'Rekod bayaran';

  @override
  String payRecordTitle(String name) {
    return 'Rekod bayaran kepada $name';
  }

  @override
  String get payRecordHelp =>
      'Bayar pembekal melalui bank dahulu, kemudian rekod di sini. Ia dikira selepas pembekal sahkan.';

  @override
  String get payReferenceHelp => 'Contohnya rujukan pindahan bank';

  @override
  String get payStRecorded => 'Menunggu pembekal';

  @override
  String get payStConfirmed => 'Disahkan pembekal';

  @override
  String get payStDisputed => 'Pembekal belum terima';

  @override
  String get poColReceived => 'Terima / tolak';

  @override
  String get poColInvoiced => 'Diinvois';

  @override
  String get poCloseShort => 'Batal baki';

  @override
  String poCloseShortTitle(String no) {
    return '$no: batalkan yang belum sampai?';
  }

  @override
  String get poCloseShortHelp =>
      'Tidak menunggu lagi barang yang belum sampai dan pesanan dianggap lengkap. Pembekal dimaklumkan.';

  @override
  String get poCloseShortDone => 'Pesanan belian dilengkapkan';

  @override
  String get poClose => 'Tutup pesanan';

  @override
  String poCloseTitle(String no) {
    return 'Tutup $no?';
  }

  @override
  String get poCloseHelp =>
      'Tidak menunggu invois lagi untuk pesanan lengkap (contoh: pembekal tidak keluarkan invois). Nyatakan sebab.';

  @override
  String get poCloseDone => 'Pesanan belian ditutup';

  @override
  String get poInvoices => 'Invois';

  @override
  String get poShortClosed => 'Baki dibatalkan';

  @override
  String poReceivedValue(String amount) {
    return 'Diterima $amount';
  }

  @override
  String get poLinesFooter =>
      'Terima / tolak ialah kuantiti pada rekod penerimaan; Diinvois ialah kuantiti yang telah diinvois pembekal.';

  @override
  String get homeToReceive => 'Belum diterima';

  @override
  String get homeInvoicesToReview => 'Invois untuk disemak';

  @override
  String get homeStatementsDue => 'Penyata belum selesai';

  @override
  String inboxInvoiceSubmitted(String no) {
    return 'Invois $no perlu diluluskan';
  }

  @override
  String inboxInvoiceBody(String supplier, String amount, String po) {
    return '$supplier, $amount, pesanan belian $po';
  }

  @override
  String inboxInvoiceException(String no) {
    return 'Invois $no tidak sepadan';
  }

  @override
  String inboxInvoiceDue(String no) {
    return 'Invois $no hampir tamat tempoh';
  }

  @override
  String inboxInvoiceDueBody(String supplier, String amount, String date) {
    return '$supplier: baki $amount, perlu dibayar $date';
  }

  @override
  String inboxStatement(String no) {
    return 'Penyata $no';
  }

  @override
  String inboxStatementBody(String supplier, String amount) {
    return '$supplier: baki $amount';
  }

  @override
  String inboxCreditDecided(String supplier) {
    return '$supplier membalas permohonan kredit';
  }

  @override
  String inboxCreditApproved(int days) {
    return 'Setuju: $days hari';
  }

  @override
  String get inboxCreditDeclined => 'Ditolak; terma sebelum ini kekal';

  @override
  String get inboxCreditRevoked => 'Terma kredit ditarik balik';

  @override
  String inboxPaymentConfirmed(String supplier, String amount) {
    return '$supplier mengesahkan $amount';
  }

  @override
  String inboxPaymentDisputed(String supplier, String amount) {
    return '$supplier belum terima $amount';
  }

  @override
  String inboxAutoReceived(String po) {
    return '$po ditanda diterima secara automatik';
  }

  @override
  String inboxAutoReceivedBody(String site) {
    return '$site tidak merekod penerimaan dalam tempoh';
  }

  @override
  String get errOverReceipt => 'Melebihi kuantiti dipesan; sila semak semula';

  @override
  String get errNothingToInvoice => 'Tiada kuantiti untuk diinvois';

  @override
  String get errDuplicateInvoiceNo => 'Nombor invois itu sudah digunakan';

  @override
  String get errInvoiceState => 'Invois ini telah berubah; sila muat semula';

  @override
  String get errInvalidDays => 'Hari mesti 7, 14, 30, 45 atau 60';

  @override
  String get errInvalidAmount => 'Jumlah tidak sah';

  @override
  String get navRfqs => 'Sebut harga';

  @override
  String get rfqsHint =>
      'Untuk barang tiada dalam katalog atau kuantiti besar: jemput pemborong sebut harga atau bida, banding sebelah-menyebelah, kemudian anugerah menjadi pesanan belian.';

  @override
  String get rfqNew => 'Sebut harga baharu';

  @override
  String get rfqsEmpty => 'Belum ada sebut harga';

  @override
  String get colRfq => 'Sebut harga';

  @override
  String get colQuotes => 'Tawaran';

  @override
  String get colDeadline => 'Tutup';

  @override
  String rfqQuoteCount(int n, int m) {
    return '$n / $m';
  }

  @override
  String rfqStartsAt(String time) {
    return 'Mula $time';
  }

  @override
  String get rfqAwardPending => 'Anugerah menunggu kelulusan';

  @override
  String get rfqStDraft => 'Draf';

  @override
  String get rfqStScheduled => 'Dijadualkan';

  @override
  String get rfqStOpen => 'Dibuka';

  @override
  String get rfqStClosed => 'Ditutup';

  @override
  String get rfqStAwarded => 'Dianugerahkan';

  @override
  String get rfqStCancelled => 'Dibatalkan';

  @override
  String get rfqKindQuotation => 'Sebut harga terbuka';

  @override
  String get rfqKindSealed => 'Sebut harga tertutup';

  @override
  String get rfqKindAuction => 'Lelongan bermasa';

  @override
  String get rfqKindQuotationHelp =>
      'Anda nampak setiap tawaran sebaik diterima, dan boleh tawar balas atau anugerah bila-bila masa.';

  @override
  String get rfqKindSealedHelp =>
      'Tiada sesiapa nampak harga sebelum tarikh tutup (hanya bilangan yang menyebut harga). Semua dibuka serentak pada tarikh tutup.';

  @override
  String get rfqKindAuctionHelp =>
      'Dalam tempoh ditetapkan pemborong saling membida: setiap bidaan mesti lebih rendah dan mereka nampak kedudukan sendiri. Anugerah selepas tamat.';

  @override
  String get rfqInvInvited => 'Dijemput';

  @override
  String get rfqInvViewed => 'Dilihat';

  @override
  String get rfqInvDeclined => 'Menolak';

  @override
  String get rfqInvQuoted => 'Sudah sebut harga';

  @override
  String rfqLeftDays(int d, int h) {
    return '$d hari $h jam';
  }

  @override
  String rfqLeftHours(int h, int m) {
    return '$h jam $m min';
  }

  @override
  String get rfqLeftDone => 'Ditutup';

  @override
  String get rfqEditTitle => 'Sunting draf sebut harga';

  @override
  String get rfqEditHint =>
      'Simpan sebagai draf dahulu, kemudian jemput pemborong dan terbitkan. Tidak boleh disunting selepas diterbitkan.';

  @override
  String get rfqSecBasics => 'Maklumat asas';

  @override
  String get rfqFieldTitle => 'Tajuk';

  @override
  String get rfqFieldSite => 'Hantar ke cawangan';

  @override
  String get rfqFieldNeededBy => 'Diperlukan pada';

  @override
  String get rfqFieldKind => 'Kaedah';

  @override
  String get rfqAuctionNeedsPlan => 'Lelongan bermasa memerlukan pelan Pro atau lebih tinggi.';

  @override
  String get rfqSecAuction => 'Masa dan peraturan lelongan';

  @override
  String get rfqSecDeadline => 'Tarikh tutup';

  @override
  String get rfqFieldDeadline => 'Tutup sebut harga';

  @override
  String get rfqFieldStarts => 'Lelongan mula';

  @override
  String get rfqFieldEnds => 'Lelongan tamat';

  @override
  String get rfqFieldDecrement => 'Turun minimum (%)';

  @override
  String get rfqFieldExtend => 'Lanjut jika bida dalam (min)';

  @override
  String get rfqRuleOwn => 'Mesti atasi bidaan sendiri';

  @override
  String get rfqRuleBest => 'Mesti atasi bidaan terendah';

  @override
  String get rfqShowRank => 'Tunjuk kedudukan sendiri kepada pemborong';

  @override
  String get rfqShowBest => 'Tunjuk jumlah terendah semasa';

  @override
  String get rfqShowBestHelp => 'Jumlah sahaja — bukan siapa yang membida.';

  @override
  String get rfqTimeHelp => 'Waktu Malaysia, dalam bentuk 2026-12-05 17:00.';

  @override
  String get rfqSecLines => 'Barang dikehendaki';

  @override
  String get rfqLinesHelp => 'Satu barang setiap baris. Spesifikasi jelas memberi sebut harga tepat.';

  @override
  String get rfqLineDescription => 'Barang';

  @override
  String get rfqLineSpec => 'Spesifikasi (pilihan)';

  @override
  String get rfqLineQty => 'Kuantiti';

  @override
  String get rfqLineUnit => 'Unit';

  @override
  String get rfqLinePack => 'Keping seunit';

  @override
  String get rfqLineTarget => 'Harga sasaran (RM)';

  @override
  String get rfqLineRemove => 'Buang baris';

  @override
  String get rfqLineAdd => 'Tambah baris';

  @override
  String get rfqTargetHelp => 'Harga sasaran hanya dilihat dalam syarikat anda — pemborong tidak akan nampak.';

  @override
  String get rfqSecTerms => 'Terma';

  @override
  String get rfqFieldCredit => 'Hari kredit dikehendaki';

  @override
  String get rfqFieldNotes => 'Nota untuk pemborong';

  @override
  String get rfqSaveDraft => 'Simpan draf';

  @override
  String get rfqSaveHelp => 'Selepas simpan, jemput pemborong dan kemudian terbitkan.';

  @override
  String get rfqSaved => 'Draf disimpan';

  @override
  String rfqErrLine(int n) {
    return 'Baris $n: nama barang dan kuantiti diperlukan';
  }

  @override
  String get rfqErrTitle => 'Sila isi tajuk';

  @override
  String get rfqErrSite => 'Sila pilih cawangan';

  @override
  String get rfqErrDate => 'Format tarikh salah (cth. 2026-12-09)';

  @override
  String get rfqErrDateTime => 'Format masa salah (cth. 2026-12-05 17:00)';

  @override
  String get rfqPublishTitle => 'Terbitkan sebut harga ini?';

  @override
  String rfqPublishBody(int n) {
    return '$n pemborong akan dimaklumkan. Tidak boleh disunting selepas diterbitkan.';
  }

  @override
  String get rfqPublish => 'Terbitkan';

  @override
  String get rfqPublished => 'Diterbitkan — pemborong dimaklumkan';

  @override
  String get rfqCloseTitle => 'Tutup sekarang?';

  @override
  String get rfqCloseBody => 'Pemborong tidak boleh sebut harga selepas ditutup.';

  @override
  String get rfqCloseNow => 'Tutup sekarang';

  @override
  String get rfqClosedDone => 'Ditutup';

  @override
  String get rfqReopenTitle => 'Buka semula satu pusingan';

  @override
  String get rfqReopenHelp => 'Beri tarikh tutup baharu (waktu Malaysia). Maksimum 3 pusingan.';

  @override
  String get rfqReopened => 'Dibuka semula — pemborong dimaklumkan';

  @override
  String get rfqReopen => 'Buka semula';

  @override
  String rfqCancelTitle(String no) {
    return 'Batalkan $no?';
  }

  @override
  String get rfqCancelHelp => 'Pemborong yang menyebut harga akan dimaklumkan.';

  @override
  String get rfqCancelled => 'Sebut harga dibatalkan';

  @override
  String get rfqCancel => 'Batal sebut harga';

  @override
  String get rfqInvitesSaved => 'Senarai jemputan disimpan';

  @override
  String get rfqCounterSent => 'Tawaran balas dihantar';

  @override
  String get rfqAwardTitle => 'Anugerah sekarang?';

  @override
  String rfqAwardBody(int lines, int suppliers, String total) {
    return '$lines baris kepada $suppliers pemborong, jumlah $total. Permohonan anugerah melalui kelulusan syarikat; pesanan belian dikeluarkan selepas diluluskan.';
  }

  @override
  String get rfqAward => 'Anugerah';

  @override
  String rfqAwardAuto(String pr) {
    return '$pr diluluskan automatik; pesanan belian dikeluarkan';
  }

  @override
  String rfqAwardSent(String pr) {
    return '$pr dihantar untuk kelulusan';
  }

  @override
  String get rfqEdit => 'Sunting draf';

  @override
  String get rfqInvite => 'Jemput pemborong';

  @override
  String rfqDays(int n) {
    return '$n hari';
  }

  @override
  String get rfqRound => 'Pusingan';

  @override
  String get rfqFromPr => 'Daripada permohonan';

  @override
  String get rfqCreatedBy => 'Dicipta oleh';

  @override
  String get rfqClosesIn => 'Tutup dalam';

  @override
  String get rfqDraftHelp => 'Ini masih draf: jemput pemborong, kemudian terbitkan.';

  @override
  String rfqCancelReason(String reason) {
    return 'Dibatalkan: $reason';
  }

  @override
  String rfqSealedBanner(int n) {
    return 'Tertutup: harga disembunyikan hingga tarikh tutup. $n sebut harga diterima setakat ini.';
  }

  @override
  String rfqBasicBanner(int n, int m) {
    return '$n daripada $m telah sebut harga. Harga hanya dilihat oleh admin dan kewangan.';
  }

  @override
  String get rfqAwardedTo => 'Dianugerah kepada';

  @override
  String rfqQty(int qty, String unit) {
    return '$qty $unit';
  }

  @override
  String rfqQtyPack(int qty, String unit, int pack) {
    return '$qty $unit ($pack se$unit)';
  }

  @override
  String get rfqSecInvites => 'Pemborong dijemput';

  @override
  String get rfqInvitesEmpty => 'Belum ada jemputan';

  @override
  String get rfqColQuote => 'Jumlah tawaran';

  @override
  String get rfqColTerms => 'Hantar / bayaran';

  @override
  String get rfqQuotedHidden => 'Sudah (disembunyi)';

  @override
  String rfqTermsLead(int n) {
    return 'hantar $n hari';
  }

  @override
  String rfqTermsCredit(int n) {
    return 'kredit $n hari';
  }

  @override
  String get rfqCod => 'Bayar semasa terima';

  @override
  String get rfqSecTimeline => 'Garis masa';

  @override
  String get rfqEvCreated => 'Sebut harga dicipta';

  @override
  String get rfqEvPublished => 'Diterbitkan';

  @override
  String get rfqEvInvited => 'Dijemput';

  @override
  String get rfqEvBid => 'Sebut harga diterima';

  @override
  String get rfqEvWithdrawn => 'Sebut harga ditarik balik';

  @override
  String get rfqEvDeclined => 'Menolak sebut harga';

  @override
  String get rfqEvCounterSent => 'Tawaran balas dihantar';

  @override
  String get rfqEvCounterAccepted => 'Tawaran balas diterima';

  @override
  String get rfqEvCounterRejected => 'Tawaran balas ditolak';

  @override
  String get rfqEvCounterExpired => 'Tawaran balas tamat';

  @override
  String get rfqEvAuctionStarted => 'Lelongan bermula';

  @override
  String get rfqEvAuctionBid => 'Bidaan dibuat';

  @override
  String get rfqEvExtended => 'Dilanjutkan automatik';

  @override
  String get rfqEvClosed => 'Ditutup';

  @override
  String get rfqEvReopened => 'Dibuka semula';

  @override
  String get rfqEvCancelled => 'Dibatalkan';

  @override
  String get rfqEvAwardProposed => 'Anugerah dicadangkan';

  @override
  String get rfqEvAwarded => 'Dianugerah, pesanan belian dikeluarkan';

  @override
  String get rfqEvAwardRejected => 'Anugerah tidak diluluskan';

  @override
  String rfqAwardApproved(String names, String total) {
    return 'Dianugerah kepada $names, jumlah $total.';
  }

  @override
  String rfqAwardRejected(String pr) {
    return 'Permohonan anugerah $pr tidak diluluskan. Anda boleh pilih semula.';
  }

  @override
  String rfqAwardWaiting(String pr, String names, String total) {
    return 'Permohonan anugerah $pr menunggu kelulusan: $names, jumlah $total.';
  }

  @override
  String get rfqMonitorTitle => 'Papan lelongan langsung';

  @override
  String get rfqLive => 'Langsung';

  @override
  String get rfqStartsIn => 'Mula dalam';

  @override
  String get rfqEndsIn => 'Tamat dalam';

  @override
  String get rfqEnded => 'Tamat';

  @override
  String get rfqBestTotal => 'Jumlah terendah';

  @override
  String get rfqBidders => 'Pemborong membida';

  @override
  String get rfqBidCount => 'Bilangan bidaan';

  @override
  String get rfqExtensions => 'Lanjutan';

  @override
  String rfqAuctionRules(String pct, int minutes, String rule) {
    return 'Setiap bidaan mesti turun sekurang-kurangnya $pct%; bidaan dalam $minutes min terakhir melanjutkan $minutes min; $rule.';
  }

  @override
  String get rfqRanking => 'Kedudukan semasa';

  @override
  String get rfqNoBidsYet => 'Belum ada bidaan';

  @override
  String get rfqBidLog => 'Bidaan terkini';

  @override
  String get rfqCannotSupply => 'Tidak boleh bekal';

  @override
  String get rfqLowest => 'Terendah';

  @override
  String rfqLineTotal(String total) {
    return 'Baris $total';
  }

  @override
  String rfqPerPiece(String sen) {
    return '$sen sen sebiji';
  }

  @override
  String rfqAlt(String desc) {
    return 'Gantian: $desc';
  }

  @override
  String get rfqBidAwarded => 'Dianugerah';

  @override
  String get rfqBidNotAwarded => 'Tidak dipilih';

  @override
  String get rfqSourceBuyer => 'Dimasukkan pembeli';

  @override
  String get rfqSourceCounter => 'Selepas tawar balas';

  @override
  String get rfqCounterWaiting => 'Menunggu balasan';

  @override
  String get rfqGoods => 'Barang';

  @override
  String get rfqShipping => 'Penghantaran';

  @override
  String get rfqTotal => 'Jumlah';

  @override
  String get rfqLeadTime => 'Tempoh hantar';

  @override
  String get rfqCreditTerms => 'Bayaran';

  @override
  String get rfqSecCompare => 'Perbandingan sebut harga';

  @override
  String get rfqCompareHelp =>
      'Tekan sel untuk memilih pembekal bagi setiap baris (boleh berbeza), atau guna pintasan di bawah.';

  @override
  String get rfqCompareReadOnly => 'Harga terendah setiap baris ditanda.';

  @override
  String rfqBestSingle(String total) {
    return 'Pembekal tunggal termurah $total';
  }

  @override
  String rfqBestSplit(String total) {
    return 'Termurah setiap baris $total';
  }

  @override
  String get rfqPickHint => 'Belum dipilih';

  @override
  String rfqPicked(int n, int m, String total) {
    return '$n / $m baris dipilih, $total termasuk penghantaran';
  }

  @override
  String get rfqAwardHelp =>
      'Anugerah melalui kelulusan syarikat; jika daripada permohonan yang diluluskan dan dalam jumlah diluluskan, ia diluluskan automatik.';

  @override
  String rfqTargetIs(String price) {
    return 'Sasaran $price';
  }

  @override
  String get rfqCounter => 'Tawar balas';

  @override
  String rfqCounterLeft(int n) {
    return 'Tawar balas ($n lagi)';
  }

  @override
  String get rfqCounterNone => 'Tiada lagi';

  @override
  String get rfqInviteTitle => 'Jemput pemborong';

  @override
  String get rfqInviteHelp =>
      'Pemborong yang menghantar ke kawasan ini dan menjual barang ini didahulukan. Hanya pemborong diluluskan boleh dijemput.';

  @override
  String get rfqInviteHelpLive =>
      'Sudah diterbitkan: boleh tambah tetapi tidak boleh buang. Jemputan baharu dimaklumkan serta-merta.';

  @override
  String get rfqSuggestDelivers => 'Hantar ke sini';

  @override
  String get rfqSuggestNoDelivery => 'Biasanya tidak hantar ke sini';

  @override
  String rfqSuggestMatched(int n) {
    return 'Jual $n barang';
  }

  @override
  String get rfqSuggestBought => 'Pernah beli';

  @override
  String rfqInviteSave(int n) {
    return 'Jemput $n ini';
  }

  @override
  String rfqCounterTitle(String name) {
    return 'Tawar balas kepada $name';
  }

  @override
  String get rfqCounterHelp =>
      'Isi baris yang ingin diubah sahaja. Mereka boleh terima (menjadi sebut harga baharu) atau tolak; tamat selepas 48 jam.';

  @override
  String rfqCounterNow(String price) {
    return 'Disebut $price';
  }

  @override
  String get rfqCounterPrice => 'Harga anda';

  @override
  String get rfqCounterMessage => 'Mesej (pilihan)';

  @override
  String get rfqCounterNeedPrice => 'Isi harga sekurang-kurangnya satu baris';

  @override
  String get rfqCounterSend => 'Hantar tawaran balas';

  @override
  String get rfqFromRequisition => 'Mula sebut harga';

  @override
  String get rfqFromRequisitionDone => 'Draf sebut harga dicipta';

  @override
  String get reqFromRfq => 'Anugerah sebut harga';

  @override
  String get errRfqNotOpen => 'Sebut harga ini sudah ditutup';

  @override
  String get errRfqState => 'Sebut harga ini telah berubah. Sila muat semula';

  @override
  String get errRfqSealed => 'Tertutup: tidak kelihatan sebelum tarikh tutup';

  @override
  String get errAuctionNeedsTwo => 'Lelongan memerlukan sekurang-kurangnya dua pemborong';

  @override
  String get errAuctionWindow => 'Lelongan mesti bermula pada masa depan dan berlangsung 15 minit hingga 7 hari';

  @override
  String get errQuoteDeadline => 'Tarikh tutup mesti pada masa depan';

  @override
  String get errRfqInvites => 'Belum ada pemborong dijemput';

  @override
  String get errRfqLines => 'Sekurang-kurangnya satu baris barang diperlukan';

  @override
  String get errCounterLimit => 'Tiada lagi tawaran balas untuk pemborong ini';

  @override
  String get errCounterNotAllowed => 'Tawaran balas tidak boleh dibuat sekarang';

  @override
  String get errInvalidAward =>
      'Sebut harga dipilih tidak boleh dianugerah lagi (mungkin berubah atau ditarik balik). Sila muat semula';

  @override
  String get errNoSourcingLines => 'Permohonan ini tiada baris menunggu sumber';

  @override
  String inboxRfqBid(String no) {
    return '$no: sebut harga diterima';
  }

  @override
  String inboxRfqBidBody(String name, String total) {
    return '$name menyebut harga $total';
  }

  @override
  String inboxRfqBidSealed(String name) {
    return '$name telah sebut harga (dibuka pada tarikh tutup)';
  }

  @override
  String inboxRfqCounterAccepted(String name, String total) {
    return '$name menerima tawaran balas: $total';
  }

  @override
  String inboxRfqCounterRejected(String name) {
    return '$name menolak tawaran balas';
  }

  @override
  String inboxRfqClosed(String no) {
    return '$no telah ditutup';
  }

  @override
  String inboxRfqClosedBody(int n) {
    return '$n sebut harga diterima — sedia untuk banding dan anugerah';
  }

  @override
  String inboxRfqAwardRejected(String pr) {
    return 'Permohonan anugerah $pr tidak diluluskan; anda boleh pilih semula';
  }
}
