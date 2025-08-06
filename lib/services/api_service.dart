import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import '../models/book_model.dart';
import '../models/response_model.dart';
import '../my_const.dart';

class ApiService {
  //User
  static Future<ResponseModel> sendUserData(String email, String name, String imageUrl) async {
    String? token = await FirebaseAuth.instance.currentUser?.getIdToken();

    http.Response res = await http.post(
      Uri.parse('$baseUrl/user/create'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'email': email,
        'name': name,
        'image': imageUrl,
        'token': token,
      }),
    );

    Map<String, dynamic> json = jsonDecode(res.body);
    return ResponseModel.fromJson(json);
  }

  //Book
  static Future<ResponseModel> createBook(
      String title, List<String> author, String description, String thumbnail, int totalPages) async {
    String? token = await FirebaseAuth.instance.currentUser?.getIdToken();

    http.Response res = await http.post(
      Uri.parse('$baseUrl/book/create'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'bookName': title,
        'authorName': author,
        'description': description,
        'thumbnail': thumbnail,
        'totalPages': totalPages,
      }),
    );

    Map<String, dynamic> json = jsonDecode(res.body);
    return ResponseModel.fromJson(json);
  }

  static Future<List<BookModel>> getAllBookArray() async {
    String? token = await FirebaseAuth.instance.currentUser?.getIdToken();

    List<BookModel> bookArray = [];

    try {
      http.Response res = await http.post(
        Uri.parse('$baseUrl/book/list'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({}),
      );

      print('📘 Books response: ${res.body}');

      Map<String, dynamic> json = jsonDecode(res.body);

      if (json['success'] == true) {
        if (json['data'] != null && json['data'] is List) {
          for (var b in json['data']) {
            bookArray.add(BookModel.fromJson(b));
          }
          print('✅ Total books received: ${bookArray.length}');
        } else {
          print('⚠️ "data" is not a list or is null');
        }
      } else {
        print('❌ API success: false → ${json['message']}');
      }
    } catch (e) {
      print('❌ Exception in getAllBookArray: $e');
    }

    return bookArray; // Will be empty if something failed
  }

  static Future<BookModel?> getBookById(String bookId) async {
    String? token = await FirebaseAuth.instance.currentUser?.getIdToken();

    http.Response res = await http.post(
      Uri.parse('$baseUrl/book/get_by_id'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'bookId': bookId}),
    );

    print('📘 Get Book by ID response: ${res.body}');

    Map<String, dynamic> json = jsonDecode(res.body);

    if (json['success'] == true && json['data'] != null) {
      return BookModel.fromJson(json['data']);
    }

    return null;
  }

  static Future<ResponseModel> updateBook(
      String bookId, String title, List<String> author, String description, String thumbnail, int totalPages) async {
    String? token = await FirebaseAuth.instance.currentUser?.getIdToken();

    http.Response res = await http.post(
      Uri.parse('$baseUrl/book/update'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'bookId': bookId,
        'bookName': title,
        'authorName': author,
        'description': description,
        'thumbnail': thumbnail,
        'totalPages': totalPages,
      }),
    );

    Map<String, dynamic> json = jsonDecode(res.body);
    return ResponseModel.fromJson(json);
  }

  static Future<ResponseModel> deleteBook(String bookId) async {
    String? token = await FirebaseAuth.instance.currentUser?.getIdToken();

    http.Response res = await http.post(
      Uri.parse('$baseUrl/book/delete'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'bookId': bookId,
      }),
    );

    Map<String, dynamic> json = jsonDecode(res.body);
    return ResponseModel.fromJson(json);
  }

  static Future<ResponseModel> updateReadPages(String bookId, String userId, int completedPages) async {
    String? token = await FirebaseAuth.instance.currentUser?.getIdToken();

    http.Response res = await http.post(
      Uri.parse('$baseUrl/book/update_read'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'bookId': bookId,
        'userId': userId,
        'completedPages': completedPages,
      }),
    );

    Map<String, dynamic> data = jsonDecode(res.body);
    return ResponseModel(success: data['success'], message: data['message']);
  }

  //Activity
  static Future<ResponseModel> updateActivity(String bookId, String userId, int completedPages) async {
    String? token = await FirebaseAuth.instance.currentUser?.getIdToken();

    final now = DateTime.now().toUtc(); // always use UTC when storing server-side

    http.Response res = await http.post(
      Uri.parse('$baseUrl/activity/update'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'bookId': bookId,
        'userId': userId,
        'date': now.toIso8601String(),
        'completedPages': completedPages,
      }),
    );

    return ResponseModel.fromJson(jsonDecode(res.body));
  }

  static Future<List<ReadPageEntry>> getActivity(String userId, String bookId) async {
    try {
      String? token = await FirebaseAuth.instance.currentUser?.getIdToken();

      http.Response res = await http.post(
        Uri.parse('$baseUrl/activity/get'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'userId': userId,
          'bookId': bookId,
        }),
      );

      Map<String, dynamic> json = jsonDecode(res.body);
      // print('📘 Activity response: $json');

      if (json['success'] == true) {
        dynamic data = json['data'];

        if (data is List) {
          List<ReadPageEntry> activityList = data.map((entry) {
            return ReadPageEntry.fromJson(entry);
          }).toList();
          return activityList;
        }

        print('⚠️ Activity data is not a list or is null');
      }
    } catch (e) {
      print('❌ Exception in getActivity: $e');
    }

    return [];
  }

  static Future<List> getUserActivity(String userId) async {
    try {
      String? token = await FirebaseAuth.instance.currentUser?.getIdToken();

      http.Response res = await http.post(
        Uri.parse('$baseUrl/activity/user'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'userId': userId,
        }),
      );

      Map<String, dynamic> json = jsonDecode(res.body);
      // print('📘 User activities response: $json');

      if (json['success'] == true) {
        dynamic data = json['data'];

        if (data is List) {
          return data;
        }

        print('⚠️ User activities data is not a list or is null');
      }

      return [];
    } catch (e) {
      print('❌ Exception in getUserActivities: $e');
      return [];
    }
  }

  //Wishlist
  static Future<ResponseModel> addToWishlist(String bookId, String userId) async {
    String? token = await FirebaseAuth.instance.currentUser?.getIdToken();

    http.Response res = await http.post(
      Uri.parse('$baseUrl/wishlist/add'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'bookId': bookId,
        'userId': userId,
      }),
    );

    Map<String, dynamic> json = jsonDecode(res.body);
    return ResponseModel.fromJson(json);
  }

  static Future<ResponseModel> removeFromWishlist(String bookId) async {
    String? token = await FirebaseAuth.instance.currentUser?.getIdToken();
    String? userId = FirebaseAuth.instance.currentUser?.uid;

    http.Response res = await http.post(
      Uri.parse('$baseUrl/wishlist/remove'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'bookId': bookId,
        'userId': userId,
      }),
    );

    Map<String, dynamic> json = jsonDecode(res.body);
    return ResponseModel.fromJson(json);
  }

  static Future<List<BookModel>> getWishlistBook() async {
    String? token = await FirebaseAuth.instance.currentUser?.getIdToken();
    List<BookModel> bookList = [];
    String? userId = FirebaseAuth.instance.currentUser?.uid;

    try {
      http.Response res = await http.post(
        Uri.parse('$baseUrl/wishlist/get'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'userId': userId,
        }),
      );

      Map<String, dynamic> json = jsonDecode(res.body);

      if (json['success'] == true) {
        List<dynamic> dataArray = json['data'];

        for (int i = 0; i < dataArray.length; i++) {
          Map<String, dynamic> bookJson = Map<String, dynamic>.from(dataArray[i]);
          bookList.add(BookModel.fromJson(bookJson));
        }
      } else {
        print('❌ Wishlist fetch failed: ${json['message']}');
      }
    } catch (e) {
      print('❌ Exception in getWishlistBooks: $e');
    }

    return bookList;
  }
}
