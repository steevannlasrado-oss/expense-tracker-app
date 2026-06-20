/// Typed model for backup metadata and data.
class BackupModel {
  final int version;
  final String appVersion;
  final String exportedAt;
  final String? title;
  final String? notes;
  final String? deviceInfo;
  final Map<String, int> recordCounts;
  final List<Map<String, dynamic>> accounts;
  final List<Map<String, dynamic>> categories;
  final List<Map<String, dynamic>> paymentTypes;
  final List<Map<String, dynamic>> events;
  final List<Map<String, dynamic>> places;
  final List<Map<String, dynamic>> currencies;
  final List<Map<String, dynamic>> transactions;
  final List<Map<String, dynamic>> budgets;
  final List<Map<String, dynamic>> recurringTransactions;
  final List<Map<String, dynamic>> models;
  final List<Map<String, dynamic>> attachments;
  final List<String> attachmentFiles;

  BackupModel({
    required this.version,
    required this.appVersion,
    required this.exportedAt,
    this.title,
    this.notes,
    this.deviceInfo,
    this.recordCounts = const {},
    this.accounts = const [],
    this.categories = const [],
    this.paymentTypes = const [],
    this.events = const [],
    this.places = const [],
    this.currencies = const [],
    this.transactions = const [],
    this.budgets = const [],
    this.recurringTransactions = const [],
    this.models = const [],
    this.attachments = const [],
    this.attachmentFiles = const [],
  });

  factory BackupModel.fromMap(Map<String, dynamic> data) {
    return BackupModel(
      version: data['version'] as int? ?? 1,
      appVersion: data['appVersion'] as String? ?? '1.0.0',
      exportedAt: data['exportedAt'] as String? ?? DateTime.now().toIso8601String(),
      title: data['title'] as String?,
      notes: data['notes'] as String?,
      deviceInfo: data['deviceInfo'] as String?,
      recordCounts: Map<String, int>.from(data['recordCounts'] as Map? ?? {}),
      accounts: _castList(data['accounts']),
      categories: _castList(data['categories']),
      paymentTypes: _castList(data['paymentTypes']),
      events: _castList(data['events']),
      places: _castList(data['places']),
      currencies: _castList(data['currencies']),
      transactions: _castList(data['transactions']),
      budgets: _castList(data['budgets']),
      recurringTransactions: _castList(data['recurringTransactions']),
      models: _castList(data['models']),
      attachments: _castList(data['attachments']),
      attachmentFiles: List<String>.from(data['attachmentFiles'] as List? ?? []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'version': version,
      'appVersion': appVersion,
      'exportedAt': exportedAt,
      if (title != null) 'title': title,
      if (notes != null) 'notes': notes,
      if (deviceInfo != null) 'deviceInfo': deviceInfo,
      'recordCounts': recordCounts,
      'accounts': accounts,
      'categories': categories,
      'paymentTypes': paymentTypes,
      'events': events,
      'places': places,
      'currencies': currencies,
      'transactions': transactions,
      'budgets': budgets,
      'recurringTransactions': recurringTransactions,
      'models': models,
      'attachments': attachments,
      'attachmentFiles': attachmentFiles,
    };
  }

  int get totalRecords =>
      accounts.length +
      categories.length +
      paymentTypes.length +
      events.length +
      places.length +
      currencies.length +
      transactions.length +
      budgets.length +
      recurringTransactions.length +
      models.length +
      attachments.length;

  static List<Map<String, dynamic>> _castList(dynamic data) {
    if (data == null) return [];
    return (data as List<dynamic>)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }
}