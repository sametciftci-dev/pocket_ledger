import '../../features/accounts/domain/account.dart';
import '../../features/transactions/domain/transaction.dart';
import '../../l10n/app_localizations.dart';
import '../error/failure.dart';

/// The translated message for [failure]. The switches are exhaustive, so a
/// new failure or issue fails to compile until it has a message.
///
/// [maxNameLength] is the limit of the name being edited: accounts and
/// categories differ.
String failureMessage(
  AppLocalizations l10n,
  Failure failure, {
  int maxNameLength = Account.maxNameLength,
}) => switch (failure) {
  ValidationFailure(:final issue) => switch (issue) {
    ValidationIssue.nameEmpty => l10n.errNameEmpty,
    ValidationIssue.nameTooLong => l10n.errNameTooLong(maxNameLength),
    ValidationIssue.amountNotPositive => l10n.errAmountNotPositive,
    ValidationIssue.amountTooLarge => l10n.errAmountTooLarge,
    ValidationIssue.noteTooLong => l10n.errNoteTooLong(
      Transaction.maxNoteLength,
    ),
    ValidationIssue.unknownAccount => l10n.errUnknownAccount,
    ValidationIssue.unknownCategory => l10n.errUnknownCategory,
    ValidationIssue.categoryKindMismatch => l10n.errCategoryKindMismatch,
    ValidationIssue.currencyMismatch => l10n.errCurrencyMismatch,
  },
  NotFoundFailure() => l10n.errNotFound,
  StorageFailure() => l10n.errStorage,
  NetworkFailure() => l10n.errNetwork,
  AuthFailure(:final reason) => switch (reason) {
    AuthFailureReason.invalidCredentials => l10n.errAuthInvalidCredentials,
    AuthFailureReason.emailNotConfirmed => l10n.errAuthEmailNotConfirmed,
    AuthFailureReason.emailTaken => l10n.errAuthEmailTaken,
    AuthFailureReason.weakPassword => l10n.errAuthWeakPassword,
    AuthFailureReason.invalidEmail => l10n.errAuthInvalidEmail,
    AuthFailureReason.sessionExpired => l10n.errAuthSessionExpired,
    AuthFailureReason.unknown => l10n.errAuthUnknown,
  },
};
