// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Malay (`ms`).
class L10nMs extends L10n {
  L10nMs([String locale = 'ms']) : super(locale);

  @override
  String get appTitle => 'Borong JB';

  @override
  String get retry => 'Cuba lagi';

  @override
  String get cancel => 'Batal';

  @override
  String get ok => 'OK';

  @override
  String get save => 'Simpan';

  @override
  String get next => 'Seterusnya';

  @override
  String get back => 'Kembali';

  @override
  String get optional => 'Pilihan';

  @override
  String get errNetwork => 'Tiada sambungan internet. Sila semak dan cuba lagi.';

  @override
  String get errUnknown => 'Ada masalah. Sila cuba lagi.';

  @override
  String get errAuth => 'Kod salah atau sudah tamat tempoh. Sila cuba lagi.';

  @override
  String get errNotAllowed => 'Anda tidak dibenarkan buat ini.';

  @override
  String get errPriceChanged => 'Pemborong baru tukar harga. Sila semak jumlah sekali lagi.';

  @override
  String get errCartHasProblems => 'Ada masalah dalam troli. Sila betulkan bahagian merah dahulu.';

  @override
  String get errCartEmpty => 'Troli anda kosong.';

  @override
  String get errUnlockCooldown => 'Anda belum boleh tukar pemborong yang dipilih.';

  @override
  String get errTooManyWholesalers => 'Terlalu banyak pemborong untuk pelan percuma.';

  @override
  String get errWholesalerNotAvailable => 'Pemborong ini tidak menghantar ke kawasan anda sekarang.';

  @override
  String get errInvalidTransition => 'Pesanan ini sudah berubah. Sila muat semula.';

  @override
  String get errOrderNotDelivered => 'Anda boleh beri nilai selepas barang sampai.';

  @override
  String get errNoPreviousOrder => 'Anda belum pernah buat pesanan.';

  @override
  String get languagePageTitle => '请选择语言 · Choose language · Pilih bahasa';

  @override
  String get loginTitle => 'Log masuk dengan nombor telefon';

  @override
  String get loginSubtitle => 'Kami akan hantar kod ke telefon anda';

  @override
  String get phoneLabel => 'Nombor telefon';

  @override
  String get phoneInvalid => 'Itu bukan nombor telefon bimbit. Sila semak semula.';

  @override
  String get sendCode => 'Hantar kod';

  @override
  String get otpTitle => 'Masukkan kod';

  @override
  String otpSentTo(String phone) {
    return 'Kod telah dihantar ke $phone';
  }

  @override
  String get otpLogin => 'Log masuk';

  @override
  String get otpResend => 'Hantar semula';

  @override
  String otpResendIn(int seconds) {
    return 'Hantar semula dalam $seconds saat';
  }

  @override
  String get changePhone => 'Tukar nombor';

  @override
  String get registerTitle => 'Daftar kedai anda';

  @override
  String get shopNameQuestion => 'Apakah nama kedai anda?';

  @override
  String get shopNameHint => 'cth. Restoran Ali';

  @override
  String get shopTypeQuestion => 'Kedai anda jenis apa?';

  @override
  String get shopTypeRestaurant => 'Restoran';

  @override
  String get shopTypeDrinkStall => 'Gerai minuman';

  @override
  String get shopTypeGrocery => 'Kedai runcit';

  @override
  String get shopTypeOther => 'Lain-lain';

  @override
  String get zoneQuestion => 'Kedai anda di kawasan mana?';

  @override
  String get addressQuestion => 'Alamat kedai (untuk penghantaran)';

  @override
  String get addressHint => 'cth. 12, Jalan Molek 1/2, Taman Molek';

  @override
  String get registerFinish => 'Mula';

  @override
  String get homeReorder => 'Sama macam lepas';

  @override
  String homeReorderLast(String date, String total) {
    return 'Kali lepas: $date, $total';
  }

  @override
  String get homeShop => 'Beli barang';

  @override
  String get homeOrders => 'Pesanan saya';

  @override
  String homeActiveOrders(int count) {
    return '$count sedang diproses';
  }

  @override
  String homeCart(int count) {
    return 'Troli ($count barang)';
  }

  @override
  String trialBanner(int days) {
    return 'Percubaan percuma tinggal $days hari. Semua harga boleh dilihat.';
  }

  @override
  String freeBanner(int count) {
    return 'Pelan percuma: pilih $count pemborong untuk lihat harga';
  }

  @override
  String get chooseWholesalers => 'Pilih pemborong';

  @override
  String get settings => 'Tetapan';

  @override
  String get browseTitle => 'Beli barang';

  @override
  String get browseByProduct => 'Ikut barang';

  @override
  String get browseByWholesaler => 'Ikut pemborong';

  @override
  String get searchHint => 'Cari, cth. cawan';

  @override
  String get noResults => 'Tiada hasil';

  @override
  String categoryItemCount(int count) {
    return '$count barang';
  }

  @override
  String sellerCount(int count) {
    return '$count penjual';
  }

  @override
  String cheapestPerUnit(String sen) {
    return 'Dari $sen sen sebiji';
  }

  @override
  String get compareTitle => 'Banding harga';

  @override
  String perUnit(String sen) {
    return '$sen sen sebiji';
  }

  @override
  String pricePerSellUnit(String price, String unit) {
    return '$price / $unit';
  }

  @override
  String packQty(String unit, int qty) {
    return '$qty biji setiap $unit';
  }

  @override
  String get priceLocked => 'Harga tersembunyi';

  @override
  String rating(String avg, int count) {
    return '$avg ($count ulasan)';
  }

  @override
  String get noRatings => 'Belum ada ulasan';

  @override
  String leadTime(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Sampai dalam $days hari',
      one: 'Sampai esok',
      zero: 'Sampai hari ini',
    );
    return '$_temp0';
  }

  @override
  String minOrderQty(int qty, String unit) {
    return 'Minimum $qty $unit';
  }

  @override
  String shippingFee(String fee) {
    return 'Penghantaran $fee';
  }

  @override
  String freeShippingOver(String amount) {
    return 'Percuma melebihi $amount';
  }

  @override
  String minOrderAmount(String amount) {
    return 'Pesanan minimum $amount';
  }

  @override
  String get outOfStock => 'Habis stok';

  @override
  String get lowStock => 'Stok rendah';

  @override
  String get founding => 'Ahli pengasas';

  @override
  String get addToCart => 'Masuk troli';

  @override
  String inCart(int qty) {
    return '$qty dalam troli';
  }

  @override
  String get updateCart => 'Kemas kini troli';

  @override
  String get removeFromCart => 'Buang';

  @override
  String get addedToCart => 'Sudah masuk troli';

  @override
  String get lockedHint => 'Pelan percuma hanya tunjuk harga pemborong yang anda pilih';

  @override
  String get chooseThisWholesaler => 'Tambah pemborong ini ke senarai percuma';

  @override
  String get freeSlotsFull => 'Senarai percuma penuh. Pergi ke \"Pilih pemborong\" untuk tukar.';

  @override
  String get unitCarton => 'karton';

  @override
  String get unitPack => 'paket';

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
  String productCount(int count) {
    return '$count produk';
  }

  @override
  String deliveryDays(String days) {
    return 'Hantar: $days';
  }

  @override
  String get weekdayShort1 => 'Isn';

  @override
  String get weekdayShort2 => 'Sel';

  @override
  String get weekdayShort3 => 'Rab';

  @override
  String get weekdayShort4 => 'Kha';

  @override
  String get weekdayShort5 => 'Jum';

  @override
  String get weekdayShort6 => 'Sab';

  @override
  String get weekdayShort7 => 'Ahd';

  @override
  String get paymentCod => 'Tunai semasa terima';

  @override
  String get paymentTransfer => 'Pindahan bank';

  @override
  String get paymentCredit => 'Kredit bulanan';

  @override
  String get cartTitle => 'Troli';

  @override
  String get cartEmpty => 'Troli anda kosong';

  @override
  String get goodsSubtotal => 'Barang';

  @override
  String get shipping => 'Penghantaran';

  @override
  String get freeShipping => 'Percuma';

  @override
  String get total => 'Jumlah';

  @override
  String shortOfFreeShipping(String amount) {
    return 'Tambah $amount lagi untuk penghantaran percuma';
  }

  @override
  String shortOfMinOrder(String amount) {
    return 'Tambah $amount lagi untuk capai pesanan minimum';
  }

  @override
  String expectedDelivery(String date) {
    return 'Dijangka sampai $date';
  }

  @override
  String get problemProductUnavailable => 'Barang ini tidak dijual lagi. Sila buang.';

  @override
  String get problemNotDelivering => 'Pemborong ini tidak menghantar ke kawasan anda sekarang';

  @override
  String get problemWholesalerLocked => 'Harga pemborong ini tersembunyi dalam pelan percuma, jadi tidak boleh pesan';

  @override
  String get problemOutOfStock => 'Habis stok. Sila buang.';

  @override
  String problemBelowMinQty(int qty) {
    return 'Minimum $qty';
  }

  @override
  String get goToConfirm => 'Seterusnya: semak pesanan';

  @override
  String get fixProblemsFirst => 'Sila betulkan masalah berwarna merah dahulu';

  @override
  String get confirmTitle => 'Semak pesanan';

  @override
  String ordersWillSplit(int count) {
    return 'Ini akan jadi $count pesanan. Setiap pemborong hantar sendiri.';
  }

  @override
  String get noteLabel => 'Nota';

  @override
  String placeOrder(String total) {
    return 'Buat pesanan $total';
  }

  @override
  String get priceChangedTitle => 'Harga berubah';

  @override
  String get reorderPriceChanges => 'Harga barang ini berubah:';

  @override
  String get reorderSkipped => 'Barang ini tiada lagi dan telah dibuang:';

  @override
  String priceChangeLine(String name, String oldPrice, String newPrice) {
    return '$name: $oldPrice → $newPrice';
  }

  @override
  String get orderPlacedTitle => 'Pesanan berjaya!';

  @override
  String get orderPlacedBody => 'Kami akan maklumkan apabila pemborong sahkan';

  @override
  String get viewOrders => 'Lihat pesanan saya';

  @override
  String get backHome => 'Kembali ke laman utama';

  @override
  String get ordersTitle => 'Pesanan saya';

  @override
  String get noOrders => 'Belum ada pesanan';

  @override
  String get statusPending => 'Menunggu';

  @override
  String get statusConfirmed => 'Disahkan';

  @override
  String get statusOutOfStock => 'Habis stok';

  @override
  String get statusDelivering => 'Dalam penghantaran';

  @override
  String get statusDelivered => 'Sudah sampai';

  @override
  String get statusCancelled => 'Dibatalkan';

  @override
  String itemCount(int count) {
    return '$count barang';
  }

  @override
  String outOfStockCount(int count) {
    return '$count habis stok';
  }

  @override
  String orderTitle(String orderNo) {
    return 'Pesanan $orderNo';
  }

  @override
  String orderedAt(String date) {
    return 'Dipesan: $date';
  }

  @override
  String get callWholesaler => 'Telefon pemborong';

  @override
  String get markReceived => 'Sudah terima';

  @override
  String get markReceivedConfirm => 'Sahkan anda sudah terima barang?';

  @override
  String get cancelOrder => 'Batalkan pesanan';

  @override
  String get cancelOrderConfirm => 'Batalkan pesanan ini?';

  @override
  String get cancelReasonHint => 'Sebab (pilihan)';

  @override
  String cancelledReason(String reason) {
    return 'Sebab: $reason';
  }

  @override
  String get writeReview => 'Nilai pemborong ini';

  @override
  String get editReview => 'Ubah ulasan';

  @override
  String get yourReview => 'Ulasan anda';

  @override
  String get itemOutOfStockLabel => 'Habis stok (tidak dicaj)';

  @override
  String paymentTerms(String terms) {
    return 'Bayaran: $terms';
  }

  @override
  String get reviewTitle => 'Beri nilai';

  @override
  String get reviewQuestion => 'Bagaimana pemborong ini?';

  @override
  String get tagOnTime => 'Tepat masa';

  @override
  String get tagGoodQuality => 'Kualiti baik';

  @override
  String get tagWellPacked => 'Bungkusan kemas';

  @override
  String get tagGoodPrice => 'Harga berpatutan';

  @override
  String get tagFriendly => 'Mesra';

  @override
  String get tagLate => 'Lewat';

  @override
  String get tagWrongItems => 'Barang salah';

  @override
  String get tagDamaged => 'Rosak';

  @override
  String get tagMissingItems => 'Barang tak cukup';

  @override
  String get reviewCommentHint => 'Ada lagi? (pilihan)';

  @override
  String get submitReview => 'Hantar';

  @override
  String get reviewThanks => 'Terima kasih atas ulasan anda!';

  @override
  String get freeWholesalersTitle => 'Akses harga percuma';

  @override
  String freeWholesalersBody(int count) {
    return 'Dalam pelan percuma, anda boleh pilih $count pemborong. Anda nampak harga penuh dan boleh pesan daripada mereka.';
  }

  @override
  String freeWholesalersCooldown(String date) {
    return 'Anda boleh tukar pemborong yang dipilih pada $date';
  }

  @override
  String selectedCount(int selected, int max) {
    return 'Dipilih $selected/$max';
  }

  @override
  String get fullAccessNoNeed => 'Anda boleh lihat semua harga sekarang. Tidak perlu pilih.';

  @override
  String get saved => 'Sudah disimpan';

  @override
  String get settingsTitle => 'Tetapan';

  @override
  String get language => 'Bahasa';

  @override
  String get myShop => 'Kedai saya';

  @override
  String get subscription => 'Langganan';

  @override
  String subTrial(String date) {
    return 'Percubaan percuma hingga $date';
  }

  @override
  String subActive(String date) {
    return 'Sudah melanggan. Pembaharuan seterusnya $date';
  }

  @override
  String subPastDue(String date) {
    return 'Langganan sudah tamat. Perbaharui sebelum $date untuk kekalkan harga anda.';
  }

  @override
  String get subFree => 'Pelan percuma';

  @override
  String lockedPrice(String price) {
    return 'Yuran bulanan anda dikunci pada $price selagi anda terus memperbaharui';
  }

  @override
  String get subscribeComingSoon => 'Pelan berbayar akan datang tidak lama lagi';

  @override
  String get logout => 'Log keluar';

  @override
  String get logoutConfirm => 'Log keluar sekarang?';

  @override
  String get sellerComingSoon => 'Ciri untuk pemborong sedang dibina dan akan siap tidak lama lagi';

  @override
  String get sellerPending => 'Maklumat pemborong anda sedang menunggu semakan';

  @override
  String get adminUseWeb => 'Khidmat pelanggan: sila guna laman admin';

  @override
  String get pushChannelName => 'Notifikasi pesanan';

  @override
  String get pushChannelDescription => 'Pesanan baharu, kemas kini pesanan dan ringkasan penghantaran harian';

  @override
  String get pushAskTitle => 'Hidupkan notifikasi?';

  @override
  String get pushAskSellerBody =>
      'Telefon anda akan berbunyi bila ada pesanan baharu, jadi tiada pesanan yang terlepas.';

  @override
  String get pushAskBuyerBody =>
      'Kami akan maklumkan sebaik sahaja pemborong mengesahkan, kehabisan stok atau menghantar pesanan anda.';

  @override
  String get pushAskAllow => 'Hidupkan';

  @override
  String get pushAskLater => 'Nanti dulu';

  @override
  String get pushDenied => 'Notifikasi tidak dihidupkan. Anda boleh hidupkan di Tetapan > Notifikasi telefon anda.';

  @override
  String get sellerErrUnsupportedFile =>
      'Fail jenis ini tidak dapat dibaca. Sila ambil gambar, atau pilih fail Excel, PDF atau CSV.';

  @override
  String get sellerErrFileTooLarge => 'Fail terlalu besar (maksimum 10 MB).';

  @override
  String get sellerErrAiFailed =>
      'AI tidak dapat membaca senarai harga ini. Sila ambil gambar yang lebih jelas dan cuba lagi.';

  @override
  String get sellerErrImportTimeout => 'AI masih membaca. Sila semak semula dalam beberapa minit.';

  @override
  String get sellerErrImportDone => 'Senarai harga ini sudah diproses.';

  @override
  String sellerErrRowIncomplete(int row) {
    return 'Baris $row tiada nama, unit, saiz pek atau harga.';
  }

  @override
  String sellerErrRowInvalidProduct(int row) {
    return 'Baris $row dipadankan dengan barang yang salah. Sila pilih semula.';
  }

  @override
  String sellerErrDuplicateProduct(int row) {
    return 'Baris $row mengemas kini barang yang sama dengan baris lain. Sila tukar salah satu.';
  }

  @override
  String get sellerErrItemNotInOrder => 'Barang itu tiada dalam pesanan ini. Sila buka semula pesanan.';

  @override
  String get sellerErrNotFound => 'Tidak dijumpai. Mungkin sudah dibuang.';

  @override
  String sellerHomeNewOrders(int count) {
    return 'Pesanan baharu ($count)';
  }

  @override
  String get sellerNoNewOrders => 'Tiada pesanan baharu';

  @override
  String sellerOldestWaiting(String duration) {
    return 'Yang paling lama sudah menunggu $duration';
  }

  @override
  String sellerWaiting(String duration) {
    return 'Menunggu $duration';
  }

  @override
  String sellerMinutes(int count) {
    return '$count minit';
  }

  @override
  String sellerHours(int count) {
    return '$count jam';
  }

  @override
  String sellerDays(int count) {
    return '$count hari';
  }

  @override
  String sellerHomeToday(int count) {
    return 'Hantar hari ini ($count)';
  }

  @override
  String sellerTodayTotal(String total) {
    return 'Jumlah $total';
  }

  @override
  String get sellerNothingToday => 'Tiada penghantaran hari ini';

  @override
  String get sellerHomeProducts => 'Barang & harga';

  @override
  String sellerProductsActive(int count) {
    return '$count dijual';
  }

  @override
  String sellerProductsOutOfStock(int count) {
    return '$count habis stok';
  }

  @override
  String sellerProductsLowStock(int count) {
    return '$count hampir habis';
  }

  @override
  String sellerProductsDraft(int count) {
    return '$count draf';
  }

  @override
  String get sellerHomeImport => 'Muat naik senarai harga';

  @override
  String get sellerImportNone => 'Ambil gambar atau pilih fail Excel. AI sediakan senarai barang anda.';

  @override
  String get sellerImportProcessing => 'AI sedang membaca senarai harga anda…';

  @override
  String get sellerImportReview => 'AI sudah siap. Semak dan mula jual.';

  @override
  String get sellerImportFailed => 'Yang lepas tidak dapat dibaca. Sila muat naik semula.';

  @override
  String sellerImportApplied(String date) {
    return 'Mula dijual pada $date';
  }

  @override
  String get sellerPendingBanner =>
      'Kami sedang menyemak maklumat anda. Pembeli belum nampak anda, tetapi anda boleh mula masukkan barang dan harga.';

  @override
  String get sellerSuspendedBanner =>
      'Akaun anda digantung, jadi pembeli tidak nampak anda sekarang. Sila hubungi khidmat pelanggan.';

  @override
  String get sellerOrdersTitle => 'Pesanan';

  @override
  String get sellerTabPending => 'Baharu';

  @override
  String get sellerTabToday => 'Hari ini';

  @override
  String get sellerTabAll => 'Semua';

  @override
  String sellerTabWithCount(String label, int count) {
    return '$label ($count)';
  }

  @override
  String sellerTodayCount(int count, String total) {
    return '$count pesanan, jumlah $total';
  }

  @override
  String get sellerOpenSummary => 'Senarai hantar (ambil barang, cetak)';

  @override
  String sellerDeliverOn(String date) {
    return 'Hantar: $date';
  }

  @override
  String sellerBuyerNote(String note) {
    return 'Nota pembeli: $note';
  }

  @override
  String get sellerCall => 'Telefon';

  @override
  String get sellerWhatsapp => 'WhatsApp';

  @override
  String sellerWhatsappHello(String orderNo) {
    return 'Hai, tentang pesanan anda $orderNo:';
  }

  @override
  String get sellerCannotOpen => 'Tidak dapat dibuka. Adakah aplikasi itu ada di telefon ini?';

  @override
  String sellerContact(String name) {
    return 'Hubungi: $name';
  }

  @override
  String get sellerConfirm => 'Sahkan';

  @override
  String get sellerOutOfStock => 'Habis stok';

  @override
  String get sellerChecklistTitle => 'Ada barang yang habis stok?';

  @override
  String get sellerChecklistHint =>
      'Tandakan barang yang tiada. Barang itu tidak dicaj. Kalau semua ada, terus sahkan.';

  @override
  String get sellerConfirmAllInStock => 'Semua ada, sahkan';

  @override
  String sellerConfirmWithOos(int count) {
    return 'Sahkan ($count habis stok)';
  }

  @override
  String get sellerConfirmAllOos => 'Semua habis stok';

  @override
  String get sellerOosConfirmTitle => 'Seluruh pesanan habis stok?';

  @override
  String get sellerOosConfirmBody => 'Pembeli akan dimaklumkan dan pesanan ini tidak akan dihantar.';

  @override
  String get sellerOosConfirmButton => 'Tanda habis stok';

  @override
  String get sellerConfirmedMsg => 'Disahkan. Pembeli akan dimaklumkan.';

  @override
  String get sellerOosMsg => 'Ditanda habis stok. Pembeli akan dimaklumkan.';

  @override
  String get sellerStartDelivery => 'Mula hantar';

  @override
  String get sellerMarkDelivered => 'Sudah dihantar';

  @override
  String get sellerDeliveredConfirm => 'Pesanan sudah sampai?';

  @override
  String get sellerDeliveringMsg => 'Dalam perjalanan. Pembeli akan dimaklumkan.';

  @override
  String get sellerDeliveredMsg => 'Sudah dihantar. Terima kasih!';

  @override
  String get sellerMyBusiness => 'Perniagaan saya';

  @override
  String get sellerNotifyTitle => 'Bagaimana kami maklumkan pesanan baharu?';

  @override
  String get sellerNotifyAuto => 'Automatik (disyorkan)';

  @override
  String get sellerNotifyAutoHint => 'Notifikasi aplikasi jika aplikasi ada di telefon, jika tidak WhatsApp';

  @override
  String get sellerNotifyPush => 'Notifikasi aplikasi';

  @override
  String get sellerNotifyWhatsapp => 'WhatsApp';

  @override
  String sellerNotifyWhatsappTo(String phone) {
    return 'Dihantar ke $phone';
  }

  @override
  String get sellerNotifyNoWhatsapp => 'Belum ada nombor WhatsApp. Khidmat pelanggan boleh tambahkan.';

  @override
  String get sellerWhatsappOptIn => 'Terima pesanan melalui WhatsApp';

  @override
  String get sellerWhatsappOptInHint => 'Jika ditutup, kami tidak akan hantar WhatsApp kepada anda';

  @override
  String get sellerNotifyOwnerOnly => 'Hanya pemilik boleh ubah. Khidmat pelanggan juga boleh tolong ubah.';

  @override
  String get pushSettingsTitle => 'Notifikasi di telefon ini';

  @override
  String get pushStatusOn => 'Dihidupkan. Telefon akan berbunyi untuk pesanan baharu.';

  @override
  String get pushStatusOff => 'Notifikasi belum dihidupkan';

  @override
  String get pushNotSupported =>
      'Telefon ini tidak boleh terima notifikasi aplikasi. Anda boleh terima pesanan melalui WhatsApp.';

  @override
  String get sellerSummaryTitle => 'Senarai hantar';

  @override
  String sellerSummaryHeading(String date) {
    return 'Senarai hantar $date';
  }

  @override
  String get sellerSummaryPrevDay => 'Hari sebelumnya';

  @override
  String get sellerSummaryNextDay => 'Hari berikutnya';

  @override
  String sellerSummaryPending(int count) {
    return '$count pesanan belum disahkan';
  }

  @override
  String get sellerSummaryGoConfirm => 'Pergi sahkan';

  @override
  String get sellerSummaryPicking => 'Senarai ambil barang';

  @override
  String get sellerSummaryPickingHint => 'Semua pesanan dicampur. Barang habis stok tidak dikira.';

  @override
  String sellerSummaryQty(int qty, String unit) {
    return '$qty $unit';
  }

  @override
  String get sellerSummaryEmpty => 'Tiada penghantaran pada hari ini';

  @override
  String get sellerSummaryOrders => 'Pesanan (ikut kawasan, kemudian kedai)';

  @override
  String get sellerSummaryOtherArea => 'Kawasan lain';

  @override
  String get sellerSummaryPrint => 'Cetak';

  @override
  String get sellerSummaryShare => 'Kongsi dengan pemandu';

  @override
  String sellerSummaryPhone(String phone) {
    return 'Telefon: $phone';
  }

  @override
  String sellerSummaryAddress(String address) {
    return 'Alamat: $address';
  }

  @override
  String get sellerSummaryOosMark => '(habis stok)';

  @override
  String get sellerSummarySignature => 'Diterima oleh:';

  @override
  String sellerSummaryPage(int page, int total) {
    return 'Halaman $page / $total';
  }

  @override
  String get sellerSummaryColItem => 'Barang';

  @override
  String get sellerSummaryColQty => 'Kuantiti';

  @override
  String get sellerSummaryColPack => 'Saiz pek';

  @override
  String get sellerSummaryPrintFailed => 'Tidak dapat mencetak. Sila cuba lagi.';

  @override
  String get sellerSummaryShareFailed => 'Tidak dapat berkongsi. Sila cuba lagi.';

  @override
  String get sellerProductsSearch => 'Cari barang';

  @override
  String get sellerFilterAll => 'Semua';

  @override
  String get sellerFilterOutOfStock => 'Habis stok';

  @override
  String get sellerFilterDraft => 'Draf';

  @override
  String get sellerStockIn => 'Ada stok';

  @override
  String get sellerStockLow => 'Stok rendah';

  @override
  String get sellerStockOut => 'Habis stok';

  @override
  String get sellerStatusDraft => 'Draf';

  @override
  String get sellerStatusArchived => 'Tidak dijual';

  @override
  String get sellerProductsEmpty =>
      'Belum ada barang. Tekan \"Tambah barang\", atau muat naik senarai harga dan biar AI buatkan.';

  @override
  String get sellerProductsNoMatch => 'Tiada barang yang sepadan';

  @override
  String get sellerAddProduct => 'Tambah barang';

  @override
  String get sellerEditProduct => 'Ubah barang';

  @override
  String get sellerFieldName => 'Nama barang';

  @override
  String get sellerFieldNameHint => 'cth. Cawan PP 16oz 95mm';

  @override
  String get sellerFieldUnit => 'Dijual dalam unit apa?';

  @override
  String sellerFieldPackQty(String unit) {
    return 'Berapa biji dalam 1 $unit?';
  }

  @override
  String sellerFieldPrice(String unit) {
    return 'Harga untuk 1 $unit';
  }

  @override
  String get sellerFieldPriceHint => 'cth. 12.50';

  @override
  String sellerFieldMinQty(String unit) {
    return 'Pesanan minimum ($unit)';
  }

  @override
  String get sellerFieldStock => 'Stok';

  @override
  String get sellerFieldStatus => 'Pembeli boleh nampak?';

  @override
  String get sellerOnSale => 'Dijual';

  @override
  String get sellerOffSale => 'Tidak dijual';

  @override
  String get sellerDraftHint => 'Ini draf, jadi pembeli belum nampak. Pilih \"Dijual\" dan simpan.';

  @override
  String get sellerOffSaleHint => 'Pembeli tidak akan nampak. Boleh dijual semula bila-bila masa.';

  @override
  String get sellerErrName => 'Sila tulis nama barang';

  @override
  String get sellerErrPrice => 'Sila tulis harga, cth. 12.50';

  @override
  String get sellerErrPackQty => 'Sekurang-kurangnya 1';

  @override
  String get sellerErrForm => 'Ada maklumat belum lengkap. Sila semak bahagian merah.';

  @override
  String get sellerPhoto => 'Gambar (tidak wajib)';

  @override
  String get sellerPhotoTake => 'Ambil gambar';

  @override
  String get sellerPhotoPick => 'Pilih gambar';

  @override
  String get sellerPhotoRemove => 'Buang gambar';

  @override
  String get sellerErrPhotoFile => 'Gambar mesti JPG, PNG atau WebP, maksimum 5 MB';

  @override
  String get sellerErrNoPermission => 'Sila benarkan aplikasi ini guna kamera dan gambar dalam Tetapan telefon';

  @override
  String get sellerImportIntro =>
      'Ambil gambar senarai harga, atau pilih fail Excel atau PDF. AI akan jadikannya barang, dan tiada yang dijual sehingga anda semak.';

  @override
  String get sellerImportCamera => 'Ambil gambar';

  @override
  String get sellerImportCameraHint => 'Ambil gambar senarai harga bercetak dengan jelas';

  @override
  String get sellerImportGallery => 'Pilih gambar';

  @override
  String get sellerImportGalleryHint => 'Gambar atau tangkapan skrin dalam telefon';

  @override
  String get sellerImportFile => 'Pilih fail (Excel, PDF)';

  @override
  String get sellerImportFileHint => 'Excel, PDF atau CSV, maksimum 10 MB';

  @override
  String get sellerImportUploading => 'Sedang memuat naik…';

  @override
  String get sellerImportUploaded => 'Sudah dimuat naik';

  @override
  String get sellerImportWaitHint =>
      'Biasanya ambil masa 1 hingga 3 minit. Anda boleh tinggalkan halaman ini. Skrin utama akan beritahu bila siap.';

  @override
  String get sellerImportStillReading => 'Masih membaca. Senarai harga yang panjang ambil masa lebih sikit…';

  @override
  String get sellerImportFailedTitle => 'AI tidak dapat membaca senarai harga ini';

  @override
  String get sellerImportRetry => 'Muat naik semula';

  @override
  String get sellerBackHome => 'Kembali ke halaman utama';

  @override
  String get sellerErrHeic =>
      'Ini gambar HEIC iPhone, yang AI tidak dapat baca. Tekan \"Pilih gambar\" dan pilih semula. Aplikasi akan tukar kepada JPG.';

  @override
  String get sellerImportErrRefused => 'AI tidak mahu membaca fail ini. Pastikan ia senarai harga dan cuba lagi.';

  @override
  String get sellerImportErrTruncated =>
      'Senarai harga terlalu panjang untuk AI habiskan. Sila bahagikan kepada beberapa gambar atau fail dan muat naik satu demi satu.';

  @override
  String get sellerReviewTitle => 'Semak senarai harga';

  @override
  String sellerReviewSummary(int total, int create, int update, int skip) {
    return '$total baris: $create baharu, $update kemas kini, $skip langkau';
  }

  @override
  String sellerReviewUnsure(int count) {
    return 'AI kurang pasti tentang $count baris. Sila semak yang kuning.';
  }

  @override
  String get sellerReviewHint =>
      'Untuk setiap baris, pilih Baharu, Kemas kini atau Langkau. Tekan Ubah untuk betulkan.';

  @override
  String sellerReviewRow(int row) {
    return 'Baris $row';
  }

  @override
  String get sellerReviewCheck => 'Sila semak';

  @override
  String get sellerReviewNoName => '(tiada nama)';

  @override
  String get sellerReviewNoPrice => 'Tiada harga';

  @override
  String sellerReviewRaw(String text) {
    return 'Asal: $text';
  }

  @override
  String sellerReviewMatched(String name) {
    return 'Akan kemas kini: $name';
  }

  @override
  String sellerReviewPriceNow(String price) {
    return 'sekarang $price';
  }

  @override
  String get sellerReviewNoMatch =>
      'Tiada barang anda yang sepadan, jadi ia akan ditambah sebagai baharu. Untuk tukar harga barang anda, tekan \"Kemas kini\" dan pilih barang itu.';

  @override
  String get sellerReviewNoRows => 'AI tidak jumpa barang dalam senarai harga ini';

  @override
  String get sellerActionCreate => 'Baharu';

  @override
  String get sellerActionUpdate => 'Kemas kini';

  @override
  String get sellerActionSkip => 'Langkau';

  @override
  String sellerReviewMissing(String fields) {
    return 'Belum ada: $fields';
  }

  @override
  String get sellerMissingName => 'nama';

  @override
  String get sellerMissingUnit => 'unit';

  @override
  String get sellerMissingPack => 'saiz pek';

  @override
  String get sellerMissingPrice => 'harga';

  @override
  String get sellerMissingMatch => 'barang yang hendak dikemas kini';

  @override
  String get sellerReviewEdit => 'Ubah';

  @override
  String sellerReviewEditTitle(int row) {
    return 'Ubah baris $row';
  }

  @override
  String sellerApply(int count) {
    return 'Jual $count barang';
  }

  @override
  String sellerApplyDone(int created, int updated) {
    return 'Siap: $created ditambah, $updated dikemas kini';
  }

  @override
  String get sellerReviewApplied => 'Senarai harga ini sudah dijual';

  @override
  String get sellerReviewGoProducts => 'Lihat barang';

  @override
  String get sellerReviewWait => 'Tunggu AI';

  @override
  String get sellerImportUploadOther => 'Muat naik yang lain';

  @override
  String get sellerImportCheckFailed => 'Kami tidak dapat menyemak senarai harga ini';

  @override
  String get sellerImportRecovered => 'Senarai harga yang anda pilih tadi dijumpai. Sedang dimuat naik.';

  @override
  String get sellerImportErrService =>
      'Perkhidmatan AI sedang ada masalah. Sila muat naik semula dalam beberapa minit.';

  @override
  String get sellerImportErrTimeout =>
      'AI ambil masa terlalu lama. Jika senarai harga panjang, bahagikan kepada beberapa bahagian. Jika tidak, sila cuba lagi dalam beberapa minit.';

  @override
  String get sellerErrPhotoTooLarge =>
      'Gambar terlalu besar (maksimum 7 MB). Sila ambil semula dengan \"Ambil gambar\", atau pilih gambar yang lebih kecil.';

  @override
  String get sellerErrLoginExpired =>
      'Log masuk anda sudah tamat tempoh. Sila log keluar di Tetapan dan log masuk semula.';

  @override
  String get sellerReviewChooseProduct => 'Barang mana yang hendak dikemas kini?';

  @override
  String get sellerReviewChangeProduct => 'Pilih barang lain';

  @override
  String get sellerReviewClearMatch => 'Tiada antara ini (tambah sebagai baharu)';

  @override
  String sellerReviewUsedByRow(int row) {
    return 'Sudah dipadankan dengan baris $row';
  }

  @override
  String sellerReviewWillRelist(String status) {
    return 'Kini \"$status\". Ia akan dijual kepada pembeli.';
  }

  @override
  String sellerReviewPackChange(String before, String after) {
    return 'Pembungkusan akan bertukar: $before → $after';
  }

  @override
  String sellerUnitPlural(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'carton': 'karton',
      'pack': 'paket',
      'bag': 'beg',
      'roll': 'gulung',
      'bundle': 'ikat',
      'box': 'kotak',
      'dozen': 'dozen',
      'kg': 'kg',
      'other': 'biji',
    });
    return '$_temp0';
  }

  @override
  String sellerErrTooManyImports(int minutes) {
    return 'Anda baru sahaja muat naik terlalu banyak. Sila tunggu $minutes minit sebelum muat naik yang seterusnya.';
  }

  @override
  String get sellerErrSuspended =>
      'Akaun anda digantung, jadi anda tidak boleh muat naik senarai harga sekarang. Sila hubungi khidmat pelanggan.';

  @override
  String get sellerErrQuotaUnavailable =>
      'Sistem terlalu sibuk sekarang dan belum mula membaca senarai ini. Sila muat naik semula dalam beberapa minit.';

  @override
  String get sellerImportErrNoProductsFile =>
      'AI tidak menjumpai nama barang dan harga dalam fail ini. Sila semak sama ada ini senarai harga (ada nama barang dan harga), kemudian muat naik semula.';

  @override
  String get sellerReviewProductUnknown =>
      'Tidak dapat memuatkan barang yang akan dikemas kini. Tarik ke bawah untuk memuatkan semula.';

  @override
  String sellerReviewIncomplete(int count) {
    return 'Ada $count baris yang belum lengkap (yang merah). Sila lengkapkan, atau pilih \"Langkau\".';
  }

  @override
  String get voiceHold => 'Tahan untuk pesan dengan suara';

  @override
  String get voiceHoldHint =>
      'Tahan butang dan sebut apa yang anda perlukan (Mandarin, Kantonis, Hokkien, Melayu atau Inggeris), kemudian lepaskan';

  @override
  String voiceRecording(int seconds) {
    return 'Merakam ${seconds}s… lepaskan untuk hantar';
  }

  @override
  String get voiceListening => 'AI sedang mendengar…';

  @override
  String get voiceTooShort => 'Terlalu pendek. Tahan butang dan sebut sekali lagi';

  @override
  String get voiceNoPermission => 'Sila benarkan mikrofon untuk pesan dengan suara';

  @override
  String get voiceDraftTitle => 'Semak pesanan suara';

  @override
  String get voiceHeard => 'Apa yang kami dengar:';

  @override
  String voiceYouSaid(String said) {
    return 'Anda sebut: \"$said\"';
  }

  @override
  String get voiceUnsure => 'AI kurang pasti. Sila semak baris ini';

  @override
  String get voiceUnmatched => 'Kami tidak dapat padankan:';

  @override
  String get voiceFind => 'Cari barang';

  @override
  String get voiceSwap => 'Tukar';

  @override
  String get voiceRemove => 'Buang';

  @override
  String get voiceAddItem => 'Tambah barang';

  @override
  String get voiceNoItems => 'Belum ada barang. Tekan \"Tambah barang\", atau kembali dan sebut sekali lagi.';

  @override
  String voiceSubmit(String total) {
    return 'Buat pesanan $total';
  }

  @override
  String get voiceDiscard => 'Buang';

  @override
  String get voiceDiscardConfirm => 'Buang pesanan suara ini?';

  @override
  String get voiceDiscarded => 'Telah dibuang';

  @override
  String get voiceDone => 'Pesanan ini telah dibuat';

  @override
  String get voiceRejected => 'Pesanan suara ini telah dibuang';

  @override
  String voicePendingDrafts(int count) {
    return 'Anda ada $count pesanan suara untuk disemak';
  }

  @override
  String get voicePickTitle => 'Pilih barang';

  @override
  String get voiceSearch => 'Cari nama barang';

  @override
  String get voicePickEmpty => 'Tiada hasil. Cuba nama lain';

  @override
  String voiceErrTooMany(int minutes) {
    return 'Terlalu banyak pesanan suara tadi. Sila tunggu $minutes minit';
  }

  @override
  String get voiceErrNoSpeech => 'Kami tidak dapat mendengar apa-apa. Dekatkan telefon dan cuba lagi';

  @override
  String get voiceErrTooLong => 'Terlalu panjang. Sila kurang daripada satu minit';

  @override
  String get voiceErrUnavailable => 'Pesanan suara tidak tersedia sekarang. Sila pesan seperti biasa';

  @override
  String get voiceErrNotUnderstood => 'AI tidak faham. Sila cuba lagi, atau pesan seperti biasa';

  @override
  String get voiceErrRecordAgain => 'Rakaman bermasalah. Sila rakam semula';

  @override
  String get voiceErrNoProducts => 'Belum ada barang yang boleh dipesan';

  @override
  String get voiceErrNotPending => 'Pesanan suara ini sudah diuruskan';

  @override
  String get voiceErrNotFound => 'Pesanan suara ini tidak dijumpai';

  @override
  String get voiceErrInvalidProduct => 'Barang ini tidak boleh dipesan sekarang. Sila pilih yang lain';

  @override
  String get subDetails => 'Butiran langganan';

  @override
  String billTrial(int days) {
    return 'Percubaan percuma: tinggal $days hari';
  }

  @override
  String get billActive => 'Sudah melanggan. Semua harga boleh dilihat.';

  @override
  String get billPastDue => 'Langganan anda telah tamat';

  @override
  String billUntil(String date, int days) {
    return 'Sehingga $date (tinggal $days hari)';
  }

  @override
  String billGraceUntil(String date) {
    return 'Perbaharui sebelum $date untuk kekalkan harga';
  }

  @override
  String billCurrentPrice(String price) {
    return 'Yuran bulanan semasa $price';
  }

  @override
  String get payChooseMonths => 'Berapa bulan?';

  @override
  String payMonths(int n) {
    return '$n bulan';
  }

  @override
  String get payTotal => 'Jumlah';

  @override
  String payButton(String amount) {
    return 'Bayar $amount';
  }

  @override
  String get payMethodsNote => 'FPX perbankan dalam talian, DuitNow, Touch \'n Go, GrabPay, ShopeePay, Boost';

  @override
  String get payCheck => 'Saya sudah bayar, semak sekarang';

  @override
  String get payOpenFailed => 'Halaman bayaran tidak dapat dibuka. Sila cuba lagi.';

  @override
  String payDone(String amount) {
    return 'Bayaran $amount diterima. Terima kasih!';
  }

  @override
  String get payNotYet => 'Bayaran belum diterima. Jika sudah bayar, semak semula sebentar lagi.';

  @override
  String get payHistory => 'Bayaran';

  @override
  String get payMethodFpx => 'FPX';

  @override
  String get payMethodDuitnow => 'DuitNow';

  @override
  String get payMethodEwallet => 'E-dompet';

  @override
  String get payMethodCard => 'Kad';

  @override
  String get payMethodOther => 'Lain-lain';

  @override
  String get payErrNotReady => 'Bayaran dalam talian belum tersedia. Sila hubungi kami.';

  @override
  String get payErrNothingDue => 'Ini sudah dibayar';

  @override
  String get payErrFoundingFull => 'Tempat ahli pengasas sudah penuh';

  @override
  String get payErrTooMany => 'Terlalu banyak cubaan. Sila tunggu dan cuba lagi.';

  @override
  String get payErrGateway => 'Sistem bayaran sibuk. Sila cuba lagi nanti.';

  @override
  String get sellerBillingTitle => 'Yuran dan invois';

  @override
  String get sellerBillingHint => 'Invois komisen, yuran penyenaraian pengasas';

  @override
  String sellerBillingOutstanding(String amount) {
    return 'Komisen $amount belum dibayar';
  }

  @override
  String sellerCommissionRate(String rate) {
    return 'Komisen anda: $rate setiap pesanan';
  }

  @override
  String get sellerCommissionRule =>
      'Hanya barang yang dihantar dikira, bukan caj penghantaran. Pesanan habis stok dan dibatalkan tidak dicaj. Invois bulan lepas diterima pada 1hb.';

  @override
  String get sellerThisMonthOrders => 'Pesanan dihantar';

  @override
  String get sellerThisMonthGoods => 'Barang (tanpa penghantaran)';

  @override
  String get sellerThisMonthCommission => 'Komisen bulan ini setakat ini';

  @override
  String get sellerInvoices => 'Invois bulanan';

  @override
  String get sellerNoInvoices => 'Belum ada invois';

  @override
  String get listingFeeTitle => 'Yuran penyenaraian ahli pengasas';

  @override
  String get listingFeePaid => 'Sudah dibayar. Terima kasih!';

  @override
  String listingFeePaidNo(int no) {
    return 'Ahli pengasas no. $no, yuran penyenaraian sudah dibayar';
  }

  @override
  String listingFeeDue(String fee, int no) {
    return 'Anda ahli pengasas no. $no. Yuran penyenaraian $fee (sekali).';
  }

  @override
  String listingFeeJoin(String fee, int seats) {
    return 'Bayar $fee (sekali) untuk menjadi ahli pengasas dengan komisen lebih rendah. Tinggal $seats tempat.';
  }

  @override
  String get listingFeeFull => 'Tempat ahli pengasas sudah penuh';

  @override
  String get invoiceTitle => 'Invois komisen';

  @override
  String get invoicePdf => 'Cetak / simpan PDF';

  @override
  String get invoiceDraft => 'Draf';

  @override
  String get invoiceIssued => 'Belum dibayar';

  @override
  String get invoiceOverdue => 'Lewat';

  @override
  String get invoicePaid => 'Dibayar';

  @override
  String get invoiceVoid => 'Batal';

  @override
  String invoiceDue(String date) {
    return 'perlu dibayar $date';
  }

  @override
  String invoicePaidOn(String date) {
    return 'dibayar $date';
  }

  @override
  String get invoiceCommission => 'Komisen';

  @override
  String get invoiceLines => 'Pesanan';

  @override
  String invoiceLineText(String goods, String rate) {
    return 'Barang $goods x $rate';
  }

  @override
  String get invoiceColOrder => 'Pesanan';

  @override
  String get invoiceColShop => 'Kedai';

  @override
  String get invoiceColGoods => 'Barang';

  @override
  String get invoiceColRate => 'Kadar';

  @override
  String get sellerOrdersLoadMore => 'Lihat pesanan lebih awal';

  @override
  String sellerShopWhatsapp(String phone) {
    return 'WhatsApp: $phone';
  }

  @override
  String get sellerReviewAppliedRows =>
      'Senarai harga ini sudah disenaraikan. Baris di bawah tidak boleh diubah lagi. Untuk tukar harga, pergi ke “Barang & harga”.';

  @override
  String get plErrEmptyFile => 'Fail ini kosong (0 KB). Sila simpan semula dan muat naik, atau ambil gambar sahaja.';

  @override
  String get plErrFileNotFound =>
      'Fail yang dimuat naik hilang, jadi AI tidak dapat membacanya. Sila muat naik sekali lagi.';

  @override
  String get plErrInvalidFilePath =>
      'Fail disimpan di tempat yang salah dan sistem tidak dapat membacanya. Sila muat naik semula; jika masih gagal, hubungi khidmat pelanggan.';

  @override
  String get plErrDownloadFailed =>
      'Sistem tidak dapat mengambil fail anda buat masa ini. Sila muat naik semula dalam beberapa minit.';

  @override
  String get plErrSpreadsheetUnreadable =>
      'Fail Excel ini tidak dapat dibuka (mungkin rosak atau berkata laluan). Buka di komputer, simpan sebagai .xlsx dan muat naik semula, atau muat naik gambar.';

  @override
  String get plErrEmptySpreadsheet =>
      'Hamparan ini tiada data. Pastikan anda pilih fail yang betul dan senarai harga ada dalam helaian, kemudian muat naik semula.';

  @override
  String get plErrTooManyRows =>
      'Hamparan ini terlalu panjang (paling banyak kira-kira 1,200 barang). Sila bahagikan kepada beberapa fail dan muat naik satu per satu.';

  @override
  String get plErrAiInvalidOutput =>
      'Keputusan AI bercelaru. Sila muat naik semula; untuk gambar, ambil dengan lurus dan jelas.';

  @override
  String get plErrNoProductsPhoto =>
      'AI tidak jumpa nama barang dan harga dalam gambar. Ambil gambar jelas seluruh senarai harga (tiada silau, tidak terlalu jauh), kemudian cuba lagi.';

  @override
  String get plErrAiBusy => 'AI sangat sibuk sekarang. Sila tunggu 5 minit dan muat naik semula.';

  @override
  String get plErrAiUnavailable =>
      'Perkhidmatan AI terhenti buat sementara. Sila muat naik semula dalam setengah jam; jika segera, tambah barang sendiri di “Barang & harga”.';

  @override
  String get plErrAiFailed =>
      'AI menghadapi ralat semasa membaca, jadi senarai ini tidak selesai. Sila muat naik semula.';

  @override
  String get plErrAiAuthFailed =>
      'Ada masalah tetapan pada perkhidmatan AI (bukan salah anda). Sila hubungi khidmat pelanggan dan muat naik semula selepas kami membaikinya.';

  @override
  String get plErrAiRequestRejected =>
      'AI tidak menerima fail ini (terlalu banyak halaman atau format luar biasa). Sila muat naik gambar, atau simpan sebagai PDF dan cuba lagi.';

  @override
  String get plErrAiNotConfigured =>
      'AI senarai harga belum dibuka. Sila tambah barang sendiri di “Barang & harga”, atau minta khidmat pelanggan tambahkan.';

  @override
  String get plErrDbError => 'Sistem bermasalah semasa menyimpan data. Sila muat naik semula dalam beberapa minit.';

  @override
  String get plErrInternal =>
      'Ada masalah dalam sistem kami dan senarai ini tidak dibaca. Sila muat naik semula; jika berulang, hubungi khidmat pelanggan.';

  @override
  String get plErrStartFailed =>
      'Senarai harga ini tidak mula dibaca (AI tidak dapat dihubungi). Sila muat naik semula.';

  @override
  String get plErrNetwork =>
      'Internet terputus semasa muat naik, jadi AI tidak bermula. Semak sambungan anda dan muat naik semula.';

  @override
  String get plErrInvalidImportId =>
      'Nombor senarai harga ini tidak sah. Kembali ke halaman utama dan muat naik semula.';

  @override
  String get plErrImportNotFound => 'Senarai harga ini tidak dijumpai (mungkin sudah dipadam). Sila muat naik semula.';

  @override
  String get plErrImportNotProcessing =>
      'Senarai harga ini sudah dibaca. Lihat keputusan di halaman utama, atau muat naik yang baharu.';

  @override
  String get plErrConfigMissing =>
      'Ciri senarai harga belum disediakan (bukan salah anda). Sila hubungi khidmat pelanggan.';

  @override
  String get plErrMethodNotAllowed =>
      'Versi aplikasi anda terlalu lama. Sila kemas kini aplikasi dan muat naik semula.';

  @override
  String get companySectionTitle => 'Syarikat saya';

  @override
  String companyMemberOf(String roles) {
    return 'Anda ahli: $roles';
  }

  @override
  String get companyComingSoon =>
      'Kelulusan dan permohonan ada di \"Pembelian syarikat\"; penerimaan barang akan datang dalam versi seterusnya.';

  @override
  String get companyPlanManaged => 'Pelan diurus oleh syarikat anda';

  @override
  String get companySuspended => 'Syarikat digantung';

  @override
  String get companyRoleAdmin => 'Pentadbir';

  @override
  String get companyRoleApprover => 'Pelulus';

  @override
  String get companyRoleFinance => 'Kewangan';

  @override
  String get companyRoleRequester => 'Pemohon';

  @override
  String get navHome => 'Utama';

  @override
  String get navBrowse => 'Kategori';

  @override
  String get navCart => 'Troli';

  @override
  String get navOrders => 'Pesanan';

  @override
  String get navMe => 'Akaun';

  @override
  String get homeFrequent => 'Kerap dibeli';

  @override
  String get homeRecentOrders => 'Pesanan terkini';

  @override
  String get seeAll => 'Lihat semua';

  @override
  String lastOrdered(int qty, String unit) {
    return 'Kali lepas: $qty $unit';
  }

  @override
  String get colItem => 'Barang';

  @override
  String get colQty => 'Kuantiti';

  @override
  String get colAmount => 'Amaun';

  @override
  String get cheapestTag => 'Harga terendah';

  @override
  String get addShort => 'Tambah';

  @override
  String get companyProcurement => 'Pembelian syarikat';

  @override
  String get companyOpenProcurement => 'Buka pembelian syarikat (kelulusan, permohonan)';

  @override
  String companyPendingCount(int count) {
    return '$count permohonan menunggu kelulusan anda';
  }

  @override
  String get companyApprovals => 'Menunggu kelulusan saya';

  @override
  String get companyApprovalsEmpty => 'Tiada yang menunggu kelulusan anda';

  @override
  String get companyMyRequisitions => 'Permohonan saya';

  @override
  String companyMyRequisitionsOf(String name) {
    return 'Permohonan saya ($name)';
  }

  @override
  String get companyMyRequisitionsEmpty => 'Belum ada permohonan';

  @override
  String get companyNewRequisition => 'Permohonan baharu';

  @override
  String get companyNewRequisitionHint => 'Pilih barang → tambah ke permohonan → hantar';

  @override
  String get companyPickSite => 'Hantar ke cawangan mana?';

  @override
  String get companyRequisition => 'Permohonan';

  @override
  String companyFlagsHigh(int count) {
    return '$count perlu disemak';
  }

  @override
  String get companyReqDraft => 'Draf';

  @override
  String get companyReqPending => 'Menunggu kelulusan';

  @override
  String get companyReqReturned => 'Dikembalikan';

  @override
  String get companyReqRejected => 'Ditolak';

  @override
  String get companyReqApproved => 'Diluluskan';

  @override
  String get companyReqPartiallyOrdered => 'Sebahagian dipesan';

  @override
  String get companyReqOrdered => 'Dipesan';

  @override
  String get companyReqClosed => 'Selesai';

  @override
  String get companyReqCancelled => 'Dibatalkan';

  @override
  String get companySevHigh => 'Tinggi';

  @override
  String get companySevMedium => 'Sederhana';

  @override
  String get companySevLow => 'Nota';

  @override
  String get companyAssistant => 'Pembantu kelulusan';

  @override
  String get companyAssistantHint => 'Ditemui oleh peraturan tetap sistem. Keputusan di tangan anda.';

  @override
  String get companyNoFlags => 'Tiada perkara yang perlu disemak';

  @override
  String get companyFlagSplit => 'Mungkin dipecahkan';

  @override
  String companyFlagSplitBody(int count, String combined, String limit) {
    return '$count permohonan berkaitan dalam 72 jam; jumlah $combined, melebihi had kelulusan $limit.';
  }

  @override
  String get companyFlagOverBudget => 'Melebihi bajet';

  @override
  String companyFlagOverBudgetBody(String amount, String over) {
    return 'Bajet bulan ini $amount; ini akan melebihinya sebanyak $over.';
  }

  @override
  String get companyFlagAboveBenchmark => 'Harga melebihi pasaran';

  @override
  String companyFlagAboveBenchmarkBody(String price, String median, String pct) {
    return '$price sen sebiji; pasaran $median sen; $pct% lebih tinggi.';
  }

  @override
  String get companyFlagAboveLastPaid => 'Lebih mahal daripada kali lepas';

  @override
  String companyFlagAboveLastPaidBody(String price, String last, String pct) {
    return '$price sen sebiji; kali lepas $last sen; $pct% lebih tinggi.';
  }

  @override
  String get companyFlagCheaper => 'Lebih murah di tempat lain';

  @override
  String companyFlagCheaperBody(String supplier, String best, String pct) {
    return '$supplier: $best sen sebiji, $pct% lebih murah.';
  }

  @override
  String get companyFlagUnusualQty => 'Kuantiti luar biasa';

  @override
  String companyFlagUnusualQtyBody(int qty, int median) {
    return '$qty biji kali ini; biasanya $median.';
  }

  @override
  String get companyFlagNewSupplier => 'Pembekal baharu';

  @override
  String companyFlagNewSupplierBody(String supplier) {
    return 'Syarikat belum pernah membeli daripada $supplier.';
  }

  @override
  String get companyFlagFreeText => 'Baris tanpa harga';

  @override
  String companyFlagFreeTextBody(int count) {
    return '$count baris tiada harga dan perlu sebut harga dahulu.';
  }

  @override
  String companyAiSuggests(String what) {
    return 'Cadangan AI: $what';
  }

  @override
  String get companyAiApprove => 'luluskan';

  @override
  String get companyAiReview => 'semak dahulu';

  @override
  String get companyAiReject => 'jangan luluskan';

  @override
  String get companyAiYouDecide => 'Cadangan sahaja; anda yang memutuskan';

  @override
  String get companyAiWriting => 'AI sedang menulis ringkasan…';

  @override
  String get companyAiUnavailable => 'Tiada ringkasan AI sekarang (penemuan di atas masih terpakai)';

  @override
  String get companyProbUnavailable => 'Tidak lagi tersedia';

  @override
  String get companyProbNotDelivering => 'Tiada penghantaran ke sini';

  @override
  String get companyProbLocked => 'Harga tersembunyi';

  @override
  String get companyProbOutOfStock => 'Habis stok';

  @override
  String get companyProbMinQty => 'Bawah kuantiti minimum';

  @override
  String get companyProbMinOrder => 'Bawah pesanan minimum';

  @override
  String get companyProbOther => 'Masalah';

  @override
  String get companyAdd => 'Tambah';

  @override
  String get companyAdded => 'Ditambah ke permohonan';

  @override
  String get companyBrowseEmpty => 'Tiada barang ditemui';

  @override
  String get companyPriceHidden => 'Harga tersembunyi';

  @override
  String companyMinQty(int qty, String unit) {
    return 'Min. $qty $unit';
  }

  @override
  String companyOpenDraft(int count) {
    return 'Lihat permohonan ($count ditambah)';
  }

  @override
  String get companyApprove => 'Luluskan';

  @override
  String get companyReturn => 'Kembalikan';

  @override
  String get companyReject => 'Tolak';

  @override
  String companyApproveTitle(String amount) {
    return 'Luluskan permohonan $amount ini?';
  }

  @override
  String get companyApproveHighWarning => 'Permohonan ini ada penemuan penting. Sila baca pembantu di atas dahulu.';

  @override
  String get companyApproved => 'Diluluskan';

  @override
  String get companyReturnTitle => 'Kembalikan kepada pemohon untuk pembetulan?';

  @override
  String get companyRejectTitle => 'Tolak permohonan ini?';

  @override
  String get companyReturnHelp => 'Pemohon boleh membetulkan dan hantar semula.';

  @override
  String get companyRejectHelp => 'Permohonan ini akan ditamatkan.';

  @override
  String get companyReason => 'Sebab';

  @override
  String get companyReasonRequired => 'Sila nyatakan sebab';

  @override
  String get companyReturned => 'Dikembalikan';

  @override
  String get companyRejected => 'Ditolak';

  @override
  String companyReturnedBecause(String reason) {
    return 'Dikembalikan: $reason';
  }

  @override
  String companyRejectedBecause(String reason) {
    return 'Ditolak: $reason';
  }

  @override
  String get companySubmit => 'Hantar untuk kelulusan';

  @override
  String get companySubmitted => 'Dihantar untuk kelulusan';

  @override
  String get companySubmittedAuto => 'Jumlah kecil: diluluskan automatik';

  @override
  String get companyTotal => 'Jumlah (termasuk penghantaran)';

  @override
  String get companyCancelShort => 'Buang';

  @override
  String get companyCancelTitle => 'Batal permohonan ini?';

  @override
  String get companyCancelConfirm => 'Batal permohonan';

  @override
  String get companyCancelled => 'Dibatalkan';

  @override
  String companyRequestedBy(String name) {
    return 'Dimohon oleh $name';
  }

  @override
  String companyNeededBy(String date) {
    return 'Diperlukan pada $date';
  }

  @override
  String companyStepOf(int step, int total) {
    return 'Peringkat kelulusan $step / $total';
  }

  @override
  String companyLines(int count) {
    return 'Barang ($count)';
  }

  @override
  String get companyNoPrice => 'Tiada harga; perlu sebut harga';

  @override
  String companyGroupShort(String supplier, String amount) {
    return '$supplier: kurang $amount daripada pesanan minimum';
  }

  @override
  String get companyAddMore => 'Tambah barang lagi';

  @override
  String get companyApprovalSteps => 'Kelulusan';

  @override
  String companyStepLine(int n, String who) {
    return 'Peringkat $n: $who';
  }

  @override
  String get companyStepAuto => 'Diluluskan automatik oleh peraturan';

  @override
  String get companyPurchaseOrders => 'Pesanan belian';

  @override
  String companySellerPo(String no, String company) {
    return 'PO $no · $company';
  }

  @override
  String get companySellerPoCod => 'Pesanan belian syarikat: bayar semasa terima';

  @override
  String companySellerPoCredit(int days) {
    return 'Pesanan belian syarikat: kredit $days hari';
  }

  @override
  String get companyErrStepDecided => 'Peringkat ini telah diputuskan';

  @override
  String get companyErrOwn => 'Anda tidak boleh meluluskan permohonan sendiri';

  @override
  String get companyErrState => 'Permohonan ini telah berubah; tarik untuk muat semula';

  @override
  String get companyErrNoApprover => 'Tiada pelulus; minta admin syarikat semak peraturan kelulusan';

  @override
  String get companyErrProblems => 'Ada barang bermasalah (lihat tanda merah); betulkan dahulu';

  @override
  String get companyErrPlan => 'Pelan syarikat anda tidak aktif; sila hubungi admin syarikat';

  @override
  String get companyErrUsePo => 'Ini pesanan belian syarikat; tidak boleh dibatalkan atau diterima di sini';

  @override
  String get companySend => 'Hantar';

  @override
  String get companyTermsCod => 'Bayar semasa terima';

  @override
  String companyTermsCredit(int days) {
    return 'Kredit $days hari';
  }

  @override
  String companyReceiving(int n) {
    return 'Terima barang ($n)';
  }

  @override
  String get companyReceivingHint => 'Tekan apabila barang sampai untuk kira';

  @override
  String get companyReceivingNone => 'Tiada pesanan belian menunggu penerimaan';

  @override
  String get companyReceivingTitle => 'Terima barang';

  @override
  String get companyReceivingEmpty => 'Tiada untuk diterima. Pesanan muncul di sini selepas pembekal mengesahkan.';

  @override
  String get companyPoPartly => 'Diterima sebahagian';

  @override
  String get companyPoToReceive => 'Belum diterima';

  @override
  String get companyPoSupplierDelivered => 'Pembekal kata dihantar';

  @override
  String get companyPoOnTheWay => 'Dalam penghantaran';

  @override
  String get companyReceiveNotAllowed =>
      'Pesanan ini tidak boleh diterima sekarang (belum disahkan, atau sudah lengkap).';

  @override
  String get companyScanDo => 'Ambil gambar DO (AI isi dahulu)';

  @override
  String get companyAiReading => 'AI sedang membaca…';

  @override
  String companyAiFilled(int n) {
    return 'AI mengisi $n baris. Semak kuantiti sebelum sahkan.';
  }

  @override
  String companyAiFilledUnmatched(int n, int m) {
    return 'AI mengisi $n baris; $m baris pada DO tiada dalam pesanan ini. Sila semak.';
  }

  @override
  String get companyAiNotConfigured => 'AI belum disediakan; sila masukkan kuantiti sendiri';

  @override
  String get companyAiFailed => 'AI tidak dapat membaca; sila masukkan kuantiti sendiri';

  @override
  String get companyReceiveLines => 'Apa yang sampai kali ini';

  @override
  String get companyReceiveAll => 'Semua sampai';

  @override
  String get companyReceiveDone => 'Sudah diterima';

  @override
  String companyLineInfo(int qty, String unit, int remaining) {
    return 'Dipesan $qty $unit · baki $remaining';
  }

  @override
  String get companyArrived => 'Sampai';

  @override
  String get companyRecvRejected => 'Ditolak';

  @override
  String get companyRejectDamaged => 'Rosak';

  @override
  String get companyRejectWrongItem => 'Barang salah';

  @override
  String get companyRejectExpired => 'Tamat tempoh';

  @override
  String get companyRejectQuality => 'Kualiti teruk';

  @override
  String get companyRejectOther => 'Lain-lain';

  @override
  String get companyRejectNeedReason => 'Pilih sebab untuk barang ditolak';

  @override
  String companyLineAccepted(int n) {
    return '$n diterima';
  }

  @override
  String companyLineAcceptedRejected(int n, int m) {
    return '$n diterima, $m ditolak';
  }

  @override
  String companyDoNo(String no) {
    return 'No. DO: $no';
  }

  @override
  String get companyConfirmReceipt => 'Sahkan penerimaan';

  @override
  String get companyReceivedPartly => 'Direkod. Terima baki apabila sampai';

  @override
  String get companyReceivedAll => 'Semua telah diterima';

  @override
  String get companyErrOverReceipt => 'Melebihi kuantiti dipesan';

  @override
  String get companyErrPoState => 'Pesanan ini telah berubah; tarik ke bawah untuk muat semula';

  @override
  String get companyErrNothingToInvoice => 'Tiada kuantiti untuk diinvois';

  @override
  String get companyErrDuplicateInvoiceNo => 'Nombor invois itu sudah digunakan';

  @override
  String get companyErrInvoiceState => 'Invois ini telah berubah; sila muat semula';

  @override
  String get companyErrInvoiceNo => 'Masukkan nombor invois dahulu';

  @override
  String get companySellerProcurement => 'Belian syarikat';

  @override
  String get companySellerProcurementHint => 'Invois, penyata dan kredit pelanggan syarikat';

  @override
  String companySellerToInvoice(int n) {
    return 'Perlu invois ($n)';
  }

  @override
  String get companySellerToInvoiceEmpty => 'Tiada untuk diinvois. Pesanan muncul selepas syarikat menerima barang.';

  @override
  String companySellerCreditCount(int n) {
    return '$n permohonan kredit';
  }

  @override
  String companySellerPaymentCount(int n) {
    return '$n bayaran perlu disahkan';
  }

  @override
  String companySellerStatementCount(int n) {
    return '$n penyata';
  }

  @override
  String get companySellerUninvoicedHint => 'Barang yang diterima syarikat tetapi belum diinvois';

  @override
  String get companySellerInvoiceFromGrn => 'Invois ikut kuantiti diterima';

  @override
  String get companySellerInvoicePhoto => 'Ambil gambar invois saya';

  @override
  String get companySellerCreditRequests => 'Permohonan kredit';

  @override
  String companyCreditAsk(int days, String limit) {
    return 'Memohon kredit $days hari, had $limit';
  }

  @override
  String get companyCreditNoLimit => 'tiada had';

  @override
  String companyCreditNow(String terms, String amount) {
    return 'Sekarang: $terms; berhutang $amount';
  }

  @override
  String companyCreditNowCod(String amount) {
    return 'Sekarang: bayar semasa terima; berhutang $amount';
  }

  @override
  String get companyCreditAgree => 'Setuju';

  @override
  String get companyCreditDecline => 'Tolak';

  @override
  String companyCreditAgreeTitle(String name) {
    return 'Beri kredit kepada $name?';
  }

  @override
  String companyCreditAgreeBody(int days, String limit) {
    return 'Kredit $days hari, had $limit. Terpakai untuk pesanan baharu. Platform tidak mengendalikan wang; kutipan bayaran antara anda dan syarikat.';
  }

  @override
  String companyCreditDeclineTitle(String name) {
    return 'Tolak permohonan $name?';
  }

  @override
  String get companyCreditDeclineBody => 'Terma semasa kekal.';

  @override
  String get companyCreditAgreed => 'Dipersetujui. Syarikat dimaklumkan';

  @override
  String get companyCreditDeclined => 'Ditolak';

  @override
  String get companySellerPayments => 'Bayaran untuk disahkan';

  @override
  String companyPayInfo(String date, String reference) {
    return '$date · ruj. $reference';
  }

  @override
  String get companyPayConfirm => 'Sudah terima';

  @override
  String get companyPayNotReceived => 'Belum terima';

  @override
  String companyPayConfirmTitle(String amount) {
    return 'Sahkan terima $amount?';
  }

  @override
  String companyPayConfirmBody(String name) {
    return 'Dibayar oleh $name. Semak akaun bank dahulu. Ia ditolak daripada invois paling awal.';
  }

  @override
  String get companyPayConfirmedDone => 'Disahkan';

  @override
  String get companyPayDisputeTitle => 'Tidak terima bayaran ini?';

  @override
  String get companyPayDisputeHint => 'Nyatakan sebab, cth. belum masuk akaun';

  @override
  String get companyPayDisputedDone => 'Syarikat dimaklumkan';

  @override
  String get companyPayRecorded => 'Perlu disahkan';

  @override
  String get companyPayConfirmed => 'Disahkan';

  @override
  String get companyPayDisputed => 'Belum terima';

  @override
  String get companySellerStatements => 'Penyata bulanan';

  @override
  String companyStatementInvoices(int n) {
    return '$n invois';
  }

  @override
  String get companyStatementTotal => 'Jumlah';

  @override
  String get companyStatementPaid => 'Dibayar';

  @override
  String get companyStatementDue => 'Baki';

  @override
  String get companySellerInvoices => 'Invois';

  @override
  String get companySellerInvoicesEmpty => 'Belum ada invois';

  @override
  String get companySellerPaymentRecords => 'Rekod bayaran';

  @override
  String get companySellerPaymentsEmpty => 'Belum ada rekod bayaran';

  @override
  String get companySellerNoMoney =>
      'Platform tidak mengendalikan wang: syarikat bayar terus kepada anda dan ini hanya rekod.';

  @override
  String get companyInvTitle => 'Invois';

  @override
  String get companyInvNoNumber => '(belum ada nombor)';

  @override
  String get companyInvDraft => 'Draf';

  @override
  String get companyInvSubmitted => 'Dihantar';

  @override
  String get companyInvMatched => 'Sepadan; menunggu kelulusan';

  @override
  String get companyInvException => 'Tidak sepadan; syarikat sedang semak';

  @override
  String get companyInvApproved => 'Diluluskan';

  @override
  String get companyInvDisputed => 'Syarikat ada pertanyaan';

  @override
  String get companyInvPaid => 'Dibayar';

  @override
  String get companyInvVoid => 'Batal';

  @override
  String get companyMatchOk => 'Sepadan';

  @override
  String get companyMatchPrice => 'Harga lebih tinggi daripada pesanan';

  @override
  String get companyMatchQty => 'Lebih daripada yang diterima syarikat';

  @override
  String get companyMatchNotReceived => 'Belum diterima syarikat';

  @override
  String get companyMatchNotOrdered => 'Tiada dalam pesanan belian';

  @override
  String get companyInvDraftHint => 'Semak, tukar kepada nombor invois anda sendiri, kemudian hantar.';

  @override
  String get companyInvExceptionHint =>
      'Berbeza daripada pesanan belian atau barang diterima. Kewangan syarikat akan semak; untuk ubah, batalkan dan keluarkan semula.';

  @override
  String companyInvDisputeHint(String reason) {
    return 'Pertanyaan syarikat: $reason. Sila batalkan dan keluarkan semula.';
  }

  @override
  String get companyInvChangeNo => 'Tukar no.';

  @override
  String get companyInvNoTitle => 'Nombor invois';

  @override
  String get companyInvNoHint => 'Nombor invois anda sendiri';

  @override
  String get companyInvLines => 'Butiran invois';

  @override
  String companyInvLineQty(int qty, String price) {
    return '$qty × $price';
  }

  @override
  String get companyInvGoods => 'Barang';

  @override
  String get companyInvShipping => 'Hantaran';

  @override
  String get companyInvTax => 'Cukai';

  @override
  String get companyInvTotal => 'Jumlah';

  @override
  String get companyInvDate => 'Tarikh invois';

  @override
  String get companyInvDue => 'Tarikh akhir';

  @override
  String companyInvDueOn(String date) {
    return 'akhir $date';
  }

  @override
  String get companyInvPaidAmount => 'Dibayar';

  @override
  String get companyInvSubmit => 'Hantar invois';

  @override
  String get companyInvSubmittedDone => 'Invois dihantar';

  @override
  String get companyInvVoidTitle => 'Batalkan invois ini?';

  @override
  String get companyInvVoidHint => 'Sebab, cth. kuantiti salah';

  @override
  String get companyInvVoided => 'Invois dibatalkan';

  @override
  String get companyInvTerms => 'Terma bayaran';

  @override
  String get rfqKindQuotation => 'Sebut harga terbuka';

  @override
  String get rfqKindSealed => 'Sebut harga tertutup';

  @override
  String get rfqKindAuction => 'Lelongan bermasa';

  @override
  String get rfqStDraft => 'Draf';

  @override
  String get rfqStScheduled => 'Belum mula';

  @override
  String get rfqStOpen => 'Dibuka';

  @override
  String get rfqStClosed => 'Ditutup';

  @override
  String get rfqStAwarded => 'Dianugerah';

  @override
  String get rfqStCancelled => 'Dibatalkan';

  @override
  String get rfqInvInvited => 'Dijemput';

  @override
  String get rfqInvViewed => 'Dilihat';

  @override
  String get rfqInvDeclined => 'Menolak';

  @override
  String get rfqInvQuoted => 'Sudah sebut';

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
  String rfqQty(int qty, String unit) {
    return '$qty $unit';
  }

  @override
  String rfqQtyPack(int qty, String unit, int pack) {
    return '$qty $unit ($pack se$unit)';
  }

  @override
  String rfqSellerTile(int n) {
    return 'Permintaan harga ($n)';
  }

  @override
  String rfqSellerTileCounters(int n) {
    return '$n tawaran balas menunggu anda';
  }

  @override
  String get rfqSellerTileHint => 'Syarikat minta sebut harga. Tekan untuk isi harga';

  @override
  String get rfqSellerTileNone => 'Tiada tindakan. Tekan untuk lihat sebut harga lalu';

  @override
  String get rfqSellerTitle => 'Permintaan harga';

  @override
  String get rfqTabOpen => 'Perlu tindakan';

  @override
  String get rfqTabSubmitted => 'Sudah sebut';

  @override
  String get rfqTabClosed => 'Tamat';

  @override
  String get rfqSellerEmptyOpen => 'Tiada permintaan menunggu sebut harga anda';

  @override
  String get rfqSellerEmptySubmitted => 'Tiada sebut harga menunggu keputusan';

  @override
  String get rfqSellerEmptyClosed => 'Belum ada permintaan yang tamat';

  @override
  String rfqStartsAt(String time) {
    return 'Mula $time';
  }

  @override
  String rfqClosesAt(String time) {
    return 'Tutup $time';
  }

  @override
  String rfqClosedAt(String time) {
    return 'Ditutup $time';
  }

  @override
  String rfqLineCount(int n) {
    return '$n barang';
  }

  @override
  String get rfqCounterWaiting => 'Tawaran balas menunggu';

  @override
  String rfqMyRankShort(int n) {
    return 'Tempat $n';
  }

  @override
  String get rfqHasDraft => 'Draf belum dihantar';

  @override
  String get rfqWon => 'Menang';

  @override
  String get rfqLost => 'Tidak dipilih';

  @override
  String rfqDeliverTo(String area) {
    return 'Hantar ke $area';
  }

  @override
  String get rfqYouDeclined => 'Anda menolak untuk sebut harga bagi permintaan ini.';

  @override
  String get rfqClosesIn => 'Tutup dalam';

  @override
  String get rfqSealedSellerHint =>
      'Sebut harga tertutup: syarikat tidak nampak harga sebelum tarikh tutup. Anda boleh ubah sehingga itu.';

  @override
  String rfqNeededBy(String date) {
    return 'Diperlukan pada $date';
  }

  @override
  String rfqCreditWanted(int n) {
    return 'Syarikat mahu kredit $n hari';
  }

  @override
  String get rfqYourPrices => 'Isi harga anda';

  @override
  String get rfqItems => 'Barang dikehendaki';

  @override
  String get rfqAiCheck => 'AI telah mengisi untuk anda. Sila semak setiap baris sebelum hantar.';

  @override
  String get rfqShippingFee => 'Caj hantar';

  @override
  String get rfqLeadDays => 'Hari untuk hantar';

  @override
  String get rfqGoods => 'Barang';

  @override
  String get rfqYourTotal => 'Jumlah anda';

  @override
  String get rfqHistory => 'Sebut harga anda setakat ini';

  @override
  String rfqRevision(int n) {
    return 'Sebut harga $n';
  }

  @override
  String get rfqViaCounter => 'terima tawaran balas';

  @override
  String rfqWanted(String qty) {
    return 'Dikehendaki: $qty';
  }

  @override
  String rfqPricePer(String unit) {
    return 'Harga se$unit';
  }

  @override
  String rfqLineTotal(String total) {
    return 'Jumlah baris $total';
  }

  @override
  String get rfqNoSupply => 'Tiada barang';

  @override
  String rfqPriceEach(String price, String unit) {
    return '$price / $unit';
  }

  @override
  String get rfqUpload => 'Muat naik sebut harga';

  @override
  String get rfqSubmit => 'Hantar sebut harga';

  @override
  String get rfqSubmitAgain => 'Hantar sebut harga baharu';

  @override
  String get rfqBidSent => 'Sebut harga dihantar';

  @override
  String get rfqUploadTitle => 'Muat naik sebut harga anda';

  @override
  String get rfqUploadHint =>
      'Gambar, PDF atau Excel boleh. AI mengisi harga dahulu; tiada dihantar sehingga anda semak dan hantar.';

  @override
  String get rfqUploadCamera => 'Ambil gambar';

  @override
  String get rfqUploadGallery => 'Pilih dari galeri';

  @override
  String get rfqUploadFile => 'Pilih fail (PDF / Excel)';

  @override
  String get rfqAiDone => 'AI telah mengisi. Sila semak';

  @override
  String get rfqAiNotConfigured => 'Bacaan AI belum disediakan. Sila isi harga sendiri';

  @override
  String get rfqAiFailed => 'Tidak dapat dibaca kali ini. Isi harga sendiri atau cuba lagi';

  @override
  String get rfqAiBadFile => 'Fail ini tidak boleh dibaca (gambar, PDF atau Excel sahaja, sehingga 10 MB)';

  @override
  String get rfqWithdrawTitle => 'Tarik balik sebut harga?';

  @override
  String get rfqWithdrawBody =>
      'Syarikat tidak lagi nampak sebut harga anda. Anda boleh sebut semula sebelum tarikh tutup.';

  @override
  String get rfqWithdraw => 'Tarik balik';

  @override
  String get rfqWithdrawn => 'Sebut harga ditarik balik';

  @override
  String get rfqDeclineTitle => 'Tidak sebut harga kali ini?';

  @override
  String get rfqDeclineBody => 'Syarikat akan dimaklumkan anda tidak sebut harga kali ini.';

  @override
  String get rfqDecline => 'Tidak sebut harga';

  @override
  String get rfqDeclined => 'Direkod: tidak sebut harga';

  @override
  String get rfqCounterTitle => 'Syarikat menghantar tawaran balas';

  @override
  String get rfqCounterNewTotal => 'Jumlah jika anda terima';

  @override
  String get rfqCounterExpires => 'Masa untuk membalas';

  @override
  String get rfqCounterAccept => 'Terima';

  @override
  String get rfqCounterReject => 'Tolak';

  @override
  String get rfqCounterAcceptTitle => 'Terima tawaran balas?';

  @override
  String rfqCounterAcceptBody(String total) {
    return 'Sebut harga anda akan berubah kepada jumlah $total.';
  }

  @override
  String get rfqCounterAccepted => 'Diterima — sebut harga dikemas kini';

  @override
  String get rfqCounterRejectTitle => 'Tolak tawaran balas';

  @override
  String get rfqCounterRejectHint => 'Sebab, cth. ini sudah harga terbaik';

  @override
  String get rfqCounterRejected => 'Ditolak — sebut harga asal kekal';

  @override
  String get rfqCounterSentTag => 'Menunggu balasan';

  @override
  String get rfqAuctionStartsIn => 'Lelongan mula dalam';

  @override
  String get rfqAuctionEndsIn => 'Lelongan tamat dalam';

  @override
  String get rfqAuctionEnded => 'Lelongan tamat. Menunggu syarikat memilih';

  @override
  String get rfqMyRank => 'Kedudukan saya';

  @override
  String get rfqNoBidYet => 'Belum bida';

  @override
  String get rfqBestNow => 'Jumlah terendah kini';

  @override
  String get rfqMyBid => 'Bidaan saya';

  @override
  String rfqNextMax(String amount) {
    return 'Bidaan seterusnya paling tinggi $amount';
  }

  @override
  String rfqRuleDrop(String pct) {
    return 'Setiap bidaan mesti turun sekurang-kurangnya $pct%.';
  }

  @override
  String get rfqRuleBeatBest => 'Juga mesti atasi bidaan terendah.';

  @override
  String rfqRuleExtend(int n) {
    return 'Bidaan dalam $n min terakhir melanjutkan $n min.';
  }

  @override
  String get rfqBidFirst => 'Buat bidaan';

  @override
  String get rfqBidLower => 'Bida lebih rendah';

  @override
  String rfqBidConfirmTitle(String total) {
    return 'Bida $total?';
  }

  @override
  String get rfqBidConfirmBody => 'Bidaan tidak boleh ditarik balik — hanya boleh bida lebih rendah.';

  @override
  String get rfqBidPlaced => 'Bidaan dibuat';

  @override
  String rfqBidPlacedRank(int n) {
    return 'Bidaan dibuat — anda kini tempat $n';
  }

  @override
  String get rfqBidExtended => 'Masa tamat dilanjutkan.';

  @override
  String rfqErrTooHigh(String amount) {
    return 'Harga mesti lebih rendah: paling tinggi $amount';
  }

  @override
  String get rfqErrNotLowest => 'Jumlah anda mesti lebih rendah daripada yang terendah';

  @override
  String get rfqErrIncomplete => 'Ada baris tanpa harga (tanda barang yang tiada)';

  @override
  String get rfqErrAuctionLines => 'Setiap baris perlu harga dalam lelongan';

  @override
  String get rfqErrNotLive => 'Lelongan tidak sedang berjalan';

  @override
  String get rfqErrClosed => 'Permintaan ini sudah ditutup';

  @override
  String get rfqErrCounter => 'Tawaran balas ini tidak boleh dibalas lagi';

  @override
  String rfqResultWon(String po) {
    return 'Anda menang! Pesanan belian $po ada dalam pesanan anda.';
  }

  @override
  String rfqResultWonLines(String lines, String po) {
    return 'Anda menang baris $lines. Pesanan belian $po ada dalam pesanan anda.';
  }

  @override
  String get rfqResultLost => 'Syarikat memilih pembekal lain kali ini. Terima kasih.';

  @override
  String get rfqResultCancelled => 'Syarikat membatalkan permintaan ini.';

  @override
  String get rfqOpenOrder => 'Lihat pesanan';

  @override
  String rfqCompanyTile(int n) {
    return 'Sebut harga ($n)';
  }

  @override
  String rfqCompanyTileToAward(int n) {
    return '$n ditutup, menunggu anugerah';
  }

  @override
  String get rfqCompanyTileHint => 'Lihat kemajuan dan keputusan';

  @override
  String get rfqCompanyTitle => 'Sebut harga';

  @override
  String get rfqCompanyWebHint =>
      'Di sini untuk kemajuan dan keputusan. Cipta, banding dan anugerah di laman web perolehan.';

  @override
  String get rfqCompanyEmpty => 'Belum ada sebut harga';

  @override
  String rfqQuotesOf(int n, int m) {
    return '$n / $m telah sebut';
  }

  @override
  String get rfqAwardPending => 'Menunggu kelulusan';

  @override
  String rfqAwardApproved(String names, String total) {
    return 'Dianugerah kepada $names, jumlah $total.';
  }

  @override
  String rfqAwardRejected(String pr) {
    return 'Permohonan anugerah $pr tidak diluluskan; perlu pilih semula.';
  }

  @override
  String rfqAwardWaiting(String pr, String total) {
    return 'Permohonan anugerah $pr ($total) menunggu kelulusan.';
  }

  @override
  String get rfqOpenRequisition => 'Buka';

  @override
  String get rfqInvited => 'Pemborong dijemput';

  @override
  String get rfqQuoted => 'Sudah sebut harga';

  @override
  String get rfqDeclinedCount => 'Menolak';

  @override
  String get rfqClosedOn => 'Ditutup pada';

  @override
  String get rfqNeededByLabel => 'Diperlukan pada';

  @override
  String get rfqSealedCompanyHint => 'Sebut harga tertutup: harga disembunyikan hingga tarikh tutup.';

  @override
  String get rfqPricesAdminOnly => 'Harga hanya dilihat oleh admin dan kewangan.';

  @override
  String rfqAwardedTo(String name) {
    return 'Kepada $name';
  }

  @override
  String get rfqSuppliers => 'Pemborong';
}
