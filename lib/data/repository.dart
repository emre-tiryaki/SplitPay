import 'dart:typed_data';

import '../domain/models.dart';

/// A failure the user can understand. [code] matches the backend's error codes.
class AppException implements Exception {
  const AppException(this.code);

  final String code;

  static const _messages = {
    'not_allowed': 'Bu işlem için yetkin yok.',
    'invite_invalid': 'Bu davet kodu geçersiz veya süresi dolmuş. Yeni bir kod iste.',
    'owner_cannot_leave': 'Grubun sahibisin. Ayrılmadan önce sahipliği birine devret.',
    'balance_not_zero': 'Hesap kapanmadan gruptan ayrılmak mümkün değil. Önce borç veya alacağı kapatın.',
    'settlement_pending': 'Onay bekleyen bir ödeme var. Önce o sonuçlanmalı.',
    'split_mismatch': 'Payların toplamı harcama tutarına eşit değil.',
    'not_a_member': 'Seçilen kişilerden biri artık bu grupta değil.',
    'name_taken': 'Bu grupta bu adla biri var. Ayırt edici bir ad yaz.',
    'member_left': 'Bu harcamada gruptan ayrılmış biri var. Değiştirmek onun kapanmış hesabını bozar.',
    'date_in_future': 'Gelecek bir tarih seçilemez.',
    'rate_missing': 'Bu tarih için kur alınamadı. Bağlantını kontrol edip yeniden dene.',
    'already_decided': 'Bu ödeme zaten sonuçlanmış.',
    'invalid_credentials': 'E-posta veya şifre hatalı.',
    'email_not_confirmed': 'E-postanı doğrula, sonra giriş yap.',
    'user_already_exists': 'Bu e-postayla bir hesap var. Giriş yapmayı dene.',
    'weak_password': 'Bu şifre çok zayıf. Daha uzun bir şifre seç.',
    'otp_expired': 'Kod hatalı veya süresi dolmuş. Yeni bir kod iste.',
    'rate_limited': 'Çok fazla deneme yapıldı. Biraz bekleyip yeniden dene.',
    'offline': 'Sunucuya ulaşılamadı. Bağlantını kontrol edip yeniden dene.',
  };

  static Iterable<String> get knownCodes => _messages.keys;

  String get message => _messages[code] ?? 'İşlem tamamlanamadı. Yeniden dene.';

  @override
  String toString() => 'AppException($code)';
}

/// The app's only door to data. Every rule is enforced behind this interface;
/// the UI merely hides what would be refused.
abstract interface class Repository {
  String? get currentUserId;

  /// Emits whenever someone signs in or out.
  Stream<String?> get authChanges;

  /// Emits when data may have changed, here or on another device.
  Stream<void> get changes;

  Future<void> signIn(String email, String password);

  /// Returns false when the address must be confirmed before signing in.
  Future<bool> signUp(String name, String email, String password);
  Future<void> requestPasswordCode(String email);
  Future<void> resetPassword(String email, String code, String newPassword);
  Future<void> signOut();

  Future<Profile> profile();
  Future<void> updateProfile(String name, int color);
  Future<List<PaymentMethod>> paymentMethods(String userId);
  Future<void> addPaymentMethod(String label, String iban);
  Future<void> deletePaymentMethod(String id);

  Future<List<Ledger>> ledgers();

  /// [guests] are the names of people to add without an account.
  Future<String> createGroup(String name, String icon, String currency, {List<String> guests = const []});
  Future<void> updateGroup(String groupId, String name, String icon);
  Future<void> deleteGroup(String groupId);
  Future<void> setBudget(String groupId, String categoryId, int? amount);

  Future<String> createInvite(String groupId, GroupRole role);
  Future<String> acceptInvite(String code);

  /// Adds someone by name only and returns their id.
  Future<String> addGuest(String groupId, String name);
  Future<void> renameGuest(String groupId, String userId, String name);
  Future<void> setRole(String groupId, String userId, GroupRole role);
  Future<void> removeMember(String groupId, String userId);

  /// Units of [quote] per unit of [base] on [date].
  Future<double> rate(String base, String quote, DateTime date);

  /// Creates an expense, or replaces the one with [id].
  Future<String> saveExpense(ExpenseDraft draft, {String? id});
  Future<void> deleteExpense(String expenseId);
  Future<void> addReceipt(String groupId, String expenseId, Uint8List bytes, String mimeType);
  Future<Uint8List> receipt(String path);
  Future<List<Comment>> comments(String expenseId);
  Future<void> addComment(String expenseId, String body);

  Future<void> recordSettlement(
    String groupId, {
    required String from,
    required String to,
    required int amount,
  });
  Future<void> decideSettlement(String settlementId, {required bool accept});

  Future<List<AppEvent>> notifications();
  Future<void> markNotificationsRead();
  Future<List<AppEvent>> history(String groupId);
}
