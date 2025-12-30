import 'package:cloud_firestore/cloud_firestore.dart';

enum ReadingStatus { toRead, reading, finished, dropped }

class Book {
  String id;
  String title;
  String author;
  String genre;
  int totalPages;
  int pagesRead;
  ReadingStatus status;
  String notes;
  DateTime dateAdded;
  String? coverUrl;
  String shelf; // e.g., "To Read", "Reading", "Read", "Favorites", "Wishlist"
  bool wishlist;
  int readingMinutes; // accumulated reading minutes
  String? pdfUrl; // may contain: - http(s) URL - local file path - asset marker: asset://assets/pdfs/book1.pdf

  Book({
    required this.id,
    required this.title,
    required this.author,
    this.genre = 'General',
    this.totalPages = 0,
    this.pagesRead = 0,
    this.status = ReadingStatus.toRead,
    this.notes = '',
    required this.dateAdded,
    this.coverUrl,
    this.shelf = 'To Read',
    this.wishlist = false,
    this.readingMinutes = 0,
    this.pdfUrl,
  });

  double get progress =>
      totalPages > 0 ? (pagesRead / totalPages).clamp(0.0, 1.0) : 0.0;

  Map<String, dynamic> toMap() => {
        'title': title,
        'author': author,
        'genre': genre,
        'totalPages': totalPages,
        'pagesRead': pagesRead,
        'status': status.index,
        'notes': notes,
        'dateAdded': Timestamp.fromDate(dateAdded),
        'coverUrl': coverUrl,
        'shelf': shelf,
        'wishlist': wishlist,
        'readingMinutes': readingMinutes,
        'pdfUrl': pdfUrl,
      };

  factory Book.fromSnapshot(DocumentSnapshot doc) {
    final data = doc.data();
    if (data == null) {
      return Book(id: doc.id, title: '', author: '', dateAdded: DateTime.now());
    }
    final map = Map<String, dynamic>.from(data as Map);
    return Book(
      id: doc.id,
      title: map['title'] ?? '',
      author: map['author'] ?? '',
      genre: map['genre'] ?? 'General',
      totalPages: (map['totalPages'] ?? 0) as int,
      pagesRead: (map['pagesRead'] ?? 0) as int,
      status: ReadingStatus.values[(map['status'] ?? 0) as int],
      notes: map['notes'] ?? '',
      dateAdded: (map['dateAdded'] as Timestamp?)?.toDate() ?? DateTime.now(),
      coverUrl: map['coverUrl'],
      shelf: map['shelf'] ?? 'To Read',
      wishlist: map['wishlist'] ?? false,
      readingMinutes: (map['readingMinutes'] ?? 0) as int,
      pdfUrl: map['pdfUrl'],
    );
  }
}