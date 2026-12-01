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
}
