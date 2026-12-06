class PreventionMessage {
  const PreventionMessage({
    required this.id,
    required this.title,
    required this.content,
    required this.syndromeId,
    required this.alertId,
    required this.sourceUrl,
    required this.publishedAt,
    required this.isPriority,
  });

  final String id;
  final String title;
  final String content;
  final String syndromeId;
  final String? alertId;
  final String? sourceUrl;
  final DateTime publishedAt;
  final bool isPriority;

  factory PreventionMessage.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Prevention message must be an object.');
    }

    final id = json['id'];
    final title = json['title'];
    final content = json['content'];
    final syndromeId = json['syndrome_id'];
    final alertId = json['alert_id'];
    final sourceUrl = json['source_url'];
    final publishedAt = json['published_at'];
    final isPriority = json['is_priority'];
    if (id is! String ||
        title is! String ||
        content is! String ||
        syndromeId is! String ||
        (alertId != null && alertId is! String) ||
        (sourceUrl != null && sourceUrl is! String) ||
        publishedAt is! String ||
        isPriority is! bool) {
      throw const FormatException('Prevention message is malformed.');
    }

    final parsedPublishedAt = DateTime.tryParse(publishedAt);
    if (parsedPublishedAt == null) {
      throw const FormatException('Prevention message date is malformed.');
    }

    return PreventionMessage(
      id: id,
      title: title,
      content: content,
      syndromeId: syndromeId,
      alertId: alertId as String?,
      sourceUrl: sourceUrl as String?,
      publishedAt: parsedPublishedAt,
      isPriority: isPriority,
    );
  }
}

class PreventionMessagesPage {
  const PreventionMessagesPage({
    required this.items,
    required this.total,
    required this.page,
    required this.pageSize,
    required this.totalPages,
  });

  final List<PreventionMessage> items;
  final int total;
  final int page;
  final int pageSize;
  final int totalPages;

  factory PreventionMessagesPage.fromJson(Object? json) {
    if (json is! Map<String, dynamic> ||
        json['items'] is! List<dynamic> ||
        json['total'] is! int ||
        json['page'] is! int ||
        json['page_size'] is! int ||
        json['total_pages'] is! int) {
      throw const FormatException('Prevention messages response is malformed.');
    }

    final page = json['page'] as int;
    final pageSize = json['page_size'] as int;
    final total = json['total'] as int;
    final totalPages = json['total_pages'] as int;
    if (page < 1 || pageSize < 1 || total < 0 || totalPages < 0) {
      throw const FormatException('Prevention messages pagination is invalid.');
    }

    return PreventionMessagesPage(
      items: (json['items'] as List<dynamic>)
          .map(PreventionMessage.fromJson)
          .toList(growable: false),
      total: total,
      page: page,
      pageSize: pageSize,
      totalPages: totalPages,
    );
  }
}
