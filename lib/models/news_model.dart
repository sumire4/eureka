class NewsItem {
  final String title;
  final String description;
  final String link;
  final String pubDate;
  final String? imageUrl;

  /// Yalnızca akıştan okunurken dolar; karışık listeyi sıralar.
  final DateTime? published;

  NewsItem({
    required this.title,
    required this.description,
    required this.link,
    required this.pubDate,
    this.imageUrl,
    this.published,
  });

  Map<String, dynamic> toJson() => {
        'title': title,
        'description': description,
        'link': link,
        'pubDate': pubDate,
        if (imageUrl != null) 'imageUrl': imageUrl,
      };

  /// Geçersiz kayıtta null döner; dışarıdan gelen yedekler de buradan geçer.
  static NewsItem? tryParse(Object? json) {
    if (json is! Map) return null;
    final title = json['title'], link = json['link'];
    if (title is! String || link is! String || !isWebUrl(link)) return null;
    final image = json['imageUrl'];
    return NewsItem(
      title: title,
      link: link,
      description: json['description'] is String ? json['description'] : '',
      pubDate: json['pubDate'] is String ? json['pubDate'] : '',
      imageUrl: image is String && isWebUrl(image) ? image : null,
    );
  }
}

/// Yalnızca http/https adreslerini kabul eder.
bool isWebUrl(String url) {
  final uri = Uri.tryParse(url.trim());
  return uri != null &&
      (uri.isScheme('https') || uri.isScheme('http')) &&
      uri.host.isNotEmpty;
}
