import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../models/book.dart';
import '../models/user_meta.dart';

class LibraryController with ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  StreamSubscription<QuerySnapshot>? _bookSubscription;
  StreamSubscription<DocumentSnapshot>? _metaSubscription;
  List<Book> _books = [];
  UserMeta _meta = UserMeta();

  // prevent seeding more than once per session
  bool _seededForUser = false;

  // Filters
  String _searchQuery = '';
  ReadingStatus? _statusFilter;
  String _shelfFilter = ''; // empty = all

  // Timer state for reading tracker
  Timer? _readingTimer;
  DateTime? _timerStart;
  String? _timerBookId;

  // Public getters
  ReadingStatus? get statusFilter => _statusFilter;
  String get shelfFilter => _shelfFilter;
  List<Book> get books {
    // Combine user's books with bundled asset samples (avoid duplicates by pdfUrl)
    final assetSamples = _assetSampleBooks();
    final combined = <Book>[..._books];
    for (final s in assetSamples) {
      if (!combined.any((b) => b.pdfUrl != null && b.pdfUrl == s.pdfUrl)) combined.add(s);
    }

    var filtered = combined;
    if (_statusFilter != null) filtered = filtered.where((b) => b.status == _statusFilter).toList();
    if (_shelfFilter.isNotEmpty) filtered = filtered.where((b) => b.shelf == _shelfFilter).toList();
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((b) =>
          b.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          b.author.toLowerCase().contains(_searchQuery.toLowerCase())).toList();
    }
    filtered.sort((a, b) => b.dateAdded.compareTo(a.dateAdded));
    return filtered;
  }

  // Returns three bundled asset sample books (not stored in Firestore) so every user sees them
  List<Book> _assetSampleBooks() {
    final now = DateTime.now();
    return [
      Book(
        id: 'asset_book1',
        title: 'Sample Book 1',
        author: 'Author One',
        genre: 'Fiction',
        totalPages: 150,
        pagesRead: 0,
        status: ReadingStatus.toRead,
        notes: 'Bundled asset sample.',
        dateAdded: now,
        coverUrl: null,
        shelf: 'To Read',
        wishlist: false,
        readingMinutes: 0,
        pdfUrl: 'asset://assets/pdfs/book1.pdf',
      ),
      Book(
        id: 'asset_book2',
        title: 'Sample Book 2',
        author: 'Author Two',
        genre: 'Non-fiction',
        totalPages: 210,
        pagesRead: 0,
        status: ReadingStatus.toRead,
        notes: 'Bundled asset sample.',
        dateAdded: now,
        coverUrl: null,
        shelf: 'To Read',
        wishlist: false,
        readingMinutes: 0,
        pdfUrl: 'asset://assets/pdfs/book2.pdf',
      ),
      Book(
        id: 'asset_book3',
        title: 'Sample Book 3',
        author: 'Author Three',
        genre: 'Reference',
        totalPages: 320,
        pagesRead: 0,
        status: ReadingStatus.toRead,
        notes: 'Bundled asset sample.',
        dateAdded: now,
        coverUrl: null,
        shelf: 'To Read',
        wishlist: false,
        readingMinutes: 0,
        pdfUrl: 'asset://assets/pdfs/book3.pdf',
      ),
    ];
  }

  UserMeta get meta => _meta;

  LibraryController() {
    _initData();
  }

  void _initData() {
    _auth.authStateChanges().listen((User? user) {
      _bookSubscription?.cancel();
      _metaSubscription?.cancel();
      _books = [];
      _meta = UserMeta();
      _seededForUser = false;
      notifyListeners();

      if (user != null) {
        final booksRef = _db.collection('users').doc(user.uid).collection('books');
        _bookSubscription = booksRef.snapshots().listen((snap) {
          _books = snap.docs.map((d) => Book.fromSnapshot(d)).toList();
          notifyListeners();

          // If user has no books, seed the three PDF asset books once
          if (_books.isEmpty && !_seededForUser) {
            _seededForUser = true;
            _seedSampleBooks(user.uid);
          }
        }, onError: (e) => debugPrint('books listener error: $e'));

        final metaRef = _db.collection('users').doc(user.uid).collection('meta').doc('metaDoc');
        _metaSubscription = metaRef.snapshots().listen((snap) {
          if (snap.exists && snap.data() != null) {
            _meta = UserMeta.fromMap(snap.data() as Map<String, dynamic>);
          } else {
            _meta = UserMeta();
          }
          notifyListeners();
        }, onError: (e) => debugPrint('meta listener error: $e'));
      }
    });
  }

  // Seeds 3 sample books pointing to packaged asset PDFs (runs only if collection is empty)
  Future<void> _seedSampleBooks(String uid) async {
    try {
      final col = _db.collection('users').doc(uid).collection('books');
      final now = DateTime.now();

      final samples = [
        Book(
          id: '',
          title: 'Sample Book 1',
          author: 'Author One',
          genre: 'Fiction',
          totalPages: 150,
          pagesRead: 0,
          status: ReadingStatus.toRead,
          notes: 'This book is bundled as an app asset (book1.pdf).',
          dateAdded: now,
          coverUrl: null,
          shelf: 'To Read',
          wishlist: false,
          readingMinutes: 0,
          pdfUrl: 'asset://assets/pdfs/book1.pdf',
        ),
        Book(
          id: '',
          title: 'Sample Book 2',
          author: 'Author Two',
          genre: 'Non-fiction',
          totalPages: 210,
          pagesRead: 0,
          status: ReadingStatus.toRead,
          notes: 'This book is bundled as an app asset (book2.pdf).',
          dateAdded: now,
          coverUrl: null,
          shelf: 'To Read',
          wishlist: false,
          readingMinutes: 0,
          pdfUrl: 'asset://assets/pdfs/book2.pdf',
        ),
        Book(
          id: '',
          title: 'Sample Book 3',
          author: 'Author Three',
          genre: 'Reference',
          totalPages: 320,
          pagesRead: 0,
          status: ReadingStatus.toRead,
          notes: 'This book is bundled as an app asset (book3.pdf).',
          dateAdded: now,
          coverUrl: null,
          shelf: 'To Read',
          wishlist: false,
          readingMinutes: 0,
          pdfUrl: 'asset://assets/pdfs/book3.pdf',
        ),
      ];

      for (final b in samples) {
        await col.add(b.toMap());
      }
    } catch (e) {
      debugPrint('Error seeding sample books: $e');
    }
  }

  // Filters
  void setSearch(String q) {
    _searchQuery = q;
    notifyListeners();
  }

  void setStatusFilter(ReadingStatus? s) {
    _statusFilter = s;
    notifyListeners();
  }

  void setShelfFilter(String shelf) {
    _shelfFilter = shelf;
    notifyListeners();
  }

  // CRUD
  Future<void> addBook(Book b) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Vous devez être connecté pour ajouter un livre.');
    try {
      final docRef = await _db.collection('users').doc(user.uid).collection('books').add(b.toMap());
      // set returned id on book object if caller expects it later
      b.id = docRef.id;
    } catch (e) {
      // If Firestore denies the write (e.g. missing permissions), fall back to local-only storage
      debugPrint('Firestore addBook failed, falling back to local list: $e');
      final localId = 'local_${DateTime.now().millisecondsSinceEpoch}';
      b.id = localId;
      _books.add(b);
      notifyListeners();
    }
  }

  Future<void> updateBook(Book b) async {
    final user = _auth.currentUser;
    if (user == null) return;
    if (b.id.isEmpty) return;
    await _db.collection('users').doc(user.uid).collection('books').doc(b.id).update(b.toMap());
    // update derived stats if status became finished
    if (b.status == ReadingStatus.finished) {
      await _incrementBooksReadIfNeeded(user.uid, b.id);
    }
  }

  Future<void> deleteBook(String bookId) async {
    final user = _auth.currentUser;
    if (user == null) return;
    await _db.collection('users').doc(user.uid).collection('books').doc(bookId).delete();
  }

  // Move book to shelf
  Future<void> moveBookToShelf(Book b, String shelf) async {
    b.shelf = shelf;
    await updateBook(b);
  }

  // Wishlist toggle
  Future<void> toggleWishlist(Book b) async {
    b.wishlist = !b.wishlist;
    if (b.wishlist) {
      b.shelf = 'Wishlist';
    } else {
      b.shelf = 'To Read';
    }
    await updateBook(b);
  }

  // Reading time tracking: start timer
  void startReadingTimer(String bookId) {
    if (_readingTimer != null) return; // already running
    _timerStart = DateTime.now();
    _timerBookId = bookId;
    _readingTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      // tick — not necessary to update UI every second
    });
    notifyListeners();
  }

  // Stop timer and save minutes
  Future<void> stopReadingTimerAndSave() async {
    if (_readingTimer == null || _timerStart == null || _timerBookId == null) return;
    _readingTimer?.cancel();
    final elapsed = DateTime.now().difference(_timerStart!);
    final minutes = elapsed.inMinutes;
    final user = _auth.currentUser;
    final bookId = _timerBookId!;
    _timerStart = null;
    _timerBookId = null;
    _readingTimer = null;
    if (user == null) return;

    // add minutes to book and to user meta
    final bookRef = _db.collection('users').doc(user.uid).collection('books').doc(bookId);
    final bookSnap = await bookRef.get();
    if (!bookSnap.exists) return;
    final book = Book.fromSnapshot(bookSnap);
    book.readingMinutes += minutes;
    await bookRef.update({'readingMinutes': book.readingMinutes});

    // update meta totals, streaks, achievements
    final metaRef = _db.collection('users').doc(user.uid).collection('meta').doc('metaDoc');
    await _db.runTransaction((tx) async {
      final ds = await tx.get(metaRef);
      final metaMap = ds.exists ? (ds.data() as Map<String, dynamic>) : <String, dynamic>{};
      final metaObj = UserMeta.fromMap(metaMap);

      metaObj.totalReadingMinutes += minutes;

      // update streak: if lastReadingDate is yesterday -> +1, if today -> unchanged, else reset to 1
      final today = DateTime.now();
      if (metaObj.lastReadingDate != null) {
        final last = DateTime(metaObj.lastReadingDate!.year, metaObj.lastReadingDate!.month, metaObj.lastReadingDate!.day);
        final diff = today.difference(last).inDays;
        if (diff == 0) {
          // already recorded today -> do nothing
        } else if (diff == 1) {
          metaObj.currentStreakDays += 1;
        } else {
          metaObj.currentStreakDays = 1;
        }
      } else {
        metaObj.currentStreakDays = 1;
      }
      metaObj.lastReadingDate = today;

      // achievements: check time-based achievements
      if ((metaObj.totalReadingMinutes >= 60) && !(metaObj.achievements['read_1_hour'] ?? false)) metaObj.achievements['read_1_hour'] = true;
      if ((metaObj.totalReadingMinutes >= 600) && !(metaObj.achievements['read_10_hours'] ?? false)) metaObj.achievements['read_10_hours'] = true;

      tx.set(metaRef, metaObj.toMap(), SetOptions(merge: true));
    });

    // check other achievement triggers (books read count handled elsewhere)
    await _checkAchievementsForUser(user.uid);
  }

  // Mark a book as finished (updates booksReadCount once)
  Future<void> _incrementBooksReadIfNeeded(String uid, String bookId) async {
    final metaRef = _db.collection('users').doc(uid).collection('meta').doc('metaDoc');
    await _db.runTransaction((tx) async {
      final ds = await tx.get(metaRef);
      final metaObj = ds.exists ? UserMeta.fromMap(ds.data() as Map<String, dynamic>) : UserMeta();
      // we will increment blindly — but to avoid double counting, you could track book-level 'countedAsRead' flag.
      metaObj.booksReadCount += 1;
      // achievements based on books read:
      if (metaObj.booksReadCount >= 5 && !(metaObj.achievements['read_5_books'] ?? false)) metaObj.achievements['read_5_books'] = true;
      if (metaObj.booksReadCount >= 10 && !(metaObj.achievements['read_10_books'] ?? false)) metaObj.achievements['read_10_books'] = true;
      tx.set(metaRef, metaObj.toMap(), SetOptions(merge: true));
    });
  }

  // Check a handful of achievement rules for user
  Future<void> _checkAchievementsForUser(String uid) async {
    final metaRef = _db.collection('users').doc(uid).collection('meta').doc('metaDoc');
    final ds = await metaRef.get();
    final meta = ds.exists ? UserMeta.fromMap(ds.data() as Map<String, dynamic>) : UserMeta();

    // streak-based achievements
    if (meta.currentStreakDays >= 3 && !(meta.achievements['streak_3'] ?? false)) meta.achievements['streak_3'] = true;
    if (meta.currentStreakDays >= 7 && !(meta.achievements['streak_7'] ?? false)) meta.achievements['streak_7'] = true;

    // goals achievements
    if (meta.monthlyGoalMinutes > 0 && meta.totalReadingMinutes >= meta.monthlyGoalMinutes && !(meta.achievements['monthly_goal'] ?? false)) meta.achievements['monthly_goal'] = true;
    if (meta.yearlyGoalBooks > 0 && meta.booksReadCount >= meta.yearlyGoalBooks && !(meta.achievements['yearly_goal'] ?? false)) meta.achievements['yearly_goal'] = true;

    await metaRef.set(meta.toMap(), SetOptions(merge: true));
  }

  // Set user goals
  Future<void> setMonthlyGoal(int minutes) async {
    final user = _auth.currentUser;
    if (user == null) return;
    final metaRef = _db.collection('users').doc(user.uid).collection('meta').doc('metaDoc');
    await metaRef.set({'monthlyGoalMinutes': minutes}, SetOptions(merge: true));
  }

  Future<void> setYearlyGoalBooks(int books) async {
    final user = _auth.currentUser;
    if (user == null) return;
    final metaRef = _db.collection('users').doc(user.uid).collection('meta').doc('metaDoc');
    await metaRef.set({'yearlyGoalBooks': books}, SetOptions(merge: true));
  }

  // Upload cover image to Firebase Storage
  Future<String?> uploadCover(File imageFile, String title) async {
    final user = _auth.currentUser;
    if (user == null) return null;
    final ref = FirebaseStorage.instance.ref('users/${user.uid}/covers/${DateTime.now().millisecondsSinceEpoch}_$title.jpg');
    final task = await ref.putFile(imageFile);
    final url = await task.ref.getDownloadURL();
    return url;
  }

  // Upload PDF file — this requires file picking (file_picker). For now, keep helper that accepts File.
  Future<String?> uploadPdfFile(File pdfFile, String title) async {
    final user = _auth.currentUser;
    if (user == null) return null;
    final ref = FirebaseStorage.instance.ref('users/${user.uid}/pdfs/${DateTime.now().millisecondsSinceEpoch}_$title.pdf');
    final task = await ref.putFile(pdfFile);
    final url = await task.ref.getDownloadURL();
    return url;
  }

  // Achievements getter (list ready for UI)
  List<Map<String, dynamic>> getAchievements() {
    final all = <Map<String, dynamic>>[
      {'id': 'read_1_hour', 'title': '1 hour read', 'desc': 'You read for at least 60 minutes.'},
      {'id': 'read_10_hours', 'title': '10 hours read', 'desc': 'You read for at least 600 minutes.'},
      {'id': 'read_5_books', 'title': '5 books', 'desc': 'You finished 5 books.'},
      {'id': 'read_10_books', 'title': '10 books', 'desc': 'You finished 10 books.'},
      {'id': 'streak_3', 'title': '3-day streak', 'desc': 'Read 3 days in a row.'},
      {'id': 'streak_7', 'title': '7-day streak', 'desc': 'Read 7 days in a row.'},
      {'id': 'monthly_goal', 'title': 'Monthly goal', 'desc': 'You achieved your monthly reading goal.'},
      {'id': 'yearly_goal', 'title': 'Yearly goal', 'desc': 'You achieved your yearly books goal.'},
    ];

    return all.map((a) {
      final unlocked = _meta.achievements[a['id']] ?? false;
      return {'id': a['id'], 'title': a['title'], 'desc': a['desc'], 'unlocked': unlocked};
    }).toList();
  }

  // Quick helper: create a Book instance (used by UI)
  Book createBookFromFields({
    required String title,
    required String author,
    String genre = 'General',
    int totalPages = 0,
    String shelf = 'To Read',
    String? coverUrl,
  }) {
    return Book(
      id: '',
      title: title,
      author: author,
      genre: genre,
      totalPages: totalPages,
      pagesRead: 0,
      status: ReadingStatus.toRead,
      notes: '',
      dateAdded: DateTime.now(),
      coverUrl: coverUrl,
      shelf: shelf,
      wishlist: shelf == 'Wishlist',
      readingMinutes: 0,
    );
  }

  @override
  void dispose() {
    _bookSubscription?.cancel();
    _metaSubscription?.cancel();
    _readingTimer?.cancel();
    super.dispose();
  }
}