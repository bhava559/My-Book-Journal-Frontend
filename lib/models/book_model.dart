class BookModel {
  String? bookId;
  String? bookName;
  List<String>? authorName;
  String? description;
  String? thumbnail;
  int? totalPages;
  int? completedPages;
  List<ReadPageEntry>? readPage;
  String? wishlistId;

  BookModel(
      {this.bookId,
      this.bookName,
      this.authorName,
      this.description,
      this.thumbnail,
      this.totalPages,
      this.completedPages,
      this.readPage,
      this.wishlistId});

  factory BookModel.fromJson(Map<String, dynamic> json) {
    List<ReadPageEntry> readList = [];

    if (json['readPage'] != null) {
      readList = List<ReadPageEntry>.from(
        json['readPage'].map((e) => ReadPageEntry.fromJson(e)),
      );
    }

    return BookModel(
      bookId: json['bookId'],
      bookName: json['bookName'],
      authorName: json['authorName'] != null ? List<String>.from(json['authorName']) : [],
      description: json['description'],
      thumbnail: json['thumbnail'],
      totalPages: json['totalPages'],
      readPage: readList,
      wishlistId: json['wishlistId'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'bookId': bookId,
      'bookName': bookName,
      'authorName': authorName,
      'description': description,
      'thumbnail': thumbnail,
      'totalPages': totalPages,
      'readPage': readPage?.map((e) => e.toJson()).toList(),
      'wishlistId': wishlistId,
    };
  }
}

class ReadPageEntry {
  String? userId;
  String? bookId;
  String? date;
  List<ReadingSession> readingSessions = [];

  ReadPageEntry({
    this.userId,
    this.bookId,
    this.date,
    List<ReadingSession>? readingSessions,
  }) {
    if (readingSessions != null) {
      this.readingSessions = readingSessions;
    }
  }

  factory ReadPageEntry.fromJson(Map<String, dynamic> json) {
    List<ReadingSession> sessions = [];
    if (json['readingSessions'] != null && json['readingSessions'] is List) {
      for (var session in json['readingSessions']) {
        sessions.add(ReadingSession.fromJson(session));
      }
    }

    return ReadPageEntry(
      userId: json['userId'],
      bookId: json['bookId'],
      date: json['date'],
      readingSessions: sessions,
    );
  }

  int get completedPages {
    int total = 0;
    for (ReadingSession session in readingSessions) {
      if (session.completedPages != null) {
        total += session.completedPages!;
      }
    }
    return total;
  }

// ✅ Add this toJson method
  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'bookId': bookId,
      'date': date,
      'readingSessions': readingSessions.map((e) => e.toJson()).toList(),
    };
  }
}

class ReadingSession {
  String? time;
  int? completedPages;

  ReadingSession({
    this.time,
    this.completedPages,
  });

  factory ReadingSession.fromJson(Map<String, dynamic> json) {
    return ReadingSession(
      time: json['time'],
      completedPages: json['completedPages'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'time': time,
      'completedPages': completedPages,
    };
  }
}
