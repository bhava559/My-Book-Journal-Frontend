import 'package:flutter/material.dart';
import '../models/response_model.dart';
import '../services/api_service.dart';
import '../models/book_model.dart';
import 'book_detail_screen.dart';

class BookTabScreen extends StatefulWidget {
  BookTabScreen({super.key, this.userId});

  String? userId;

  @override
  State<BookTabScreen> createState() => _BookTabScreenState();
}

class _BookTabScreenState extends State<BookTabScreen> {
  TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  List<BookModel> allBooks = [];

  late Future<List<BookModel>> bookFuture;
  Map<String, int> bookProgressMap = {};

  @override
  void initState() {
    super.initState();
    _searchQuery = '';
    bookFuture = loadBooksAndProgress();
  }

  Future<List<BookModel>> loadBooksAndProgress() async {
    // print('📘 Loading books from API...');

    List<BookModel> books = [];

    try {
      books = await ApiService.getAllBookArray();
      // print('📘 Total books received: ${books.length}');
    } catch (e) {
      print('❌ Error fetching books: $e');
    }

    allBooks = books;

    List<Future<void>> tasks = [];

    for (var book in books) {
      if (book.bookId != null) {
        tasks.add(
          ApiService.getActivity(widget.userId!, book.bookId!).then((readList) {
            if (readList is List<ReadPageEntry>) {
              int latestPages = 0;
              if (readList.isNotEmpty) {
                latestPages = readList.last.completedPages ?? 0;
              }
              bookProgressMap[book.bookId!] = latestPages;
              // print('📗 Book: ${book.bookName}, Progress: $latestPages pages');
            } else {
              print('⚠️ getActivity returned unexpected type for ${book.bookId}');
            }
          }).catchError((err) {
            print('❌ Error getting activity for ${book.bookId}: $err');
          }),
        );
      } else {
        print('⚠️ bookId is null for a book');
      }
    }

    await Future.wait(tasks);
    return filterBooks();
  }

  List<BookModel> filterBooks() {
    return allBooks.where((book) {
      String name = book.bookName?.toLowerCase() ?? '';
      String author = book.authorName?.join(', ').toLowerCase() ?? '';
      return name.contains(_searchQuery.toLowerCase()) || author.contains(_searchQuery.toLowerCase());
    }).toList();
  }

  Future<void> showUpdateReadDialog(String bookId, int totalPages, int completedPages) async {
    TextEditingController controller = TextEditingController();
    String errorText = '';

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 16,
                left: 16,
                right: 16,
                top: 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Enter pages completed today',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: controller,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      hintText: 'Pages read today',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (errorText != '')
                    Container(
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        errorText,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                      ElevatedButton(
                        onPressed: () async {
                          String value = controller.text;
                          int? pages = int.tryParse(value);

                          if (pages != null) {
                            int newTotal = completedPages + pages;

                            if (newTotal > totalPages) {
                              setModalState(() {
                                errorText =
                                    "Already read $completedPages pages.\nAdding $pages exceeds total $totalPages.";
                              });
                              return;
                            }

                            Navigator.pop(context); // close bottom sheet

                            ResponseModel response = await ApiService.updateActivity(
                              bookId,
                              widget.userId!,
                              pages,
                            );

                            if (response.success == true) {
                              setState(() {
                                bookFuture = loadBooksAndProgress();
                              });
                            }
                          } else {
                            setModalState(() {
                              errorText = "Please enter a valid number.";
                            });
                          }
                        },
                        child: const Text('Submit'),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  ReadPageEntry? getUserReadEntry(BookModel book) {
    String userId = widget.userId ?? '';

    try {
      return book.readPage?.firstWhere(
        (entry) => entry.userId == userId,
      );
    } catch (e) {
      return null;
    }
  }

  // int getUserCompletedPages(BookModel book) {
  //   ReadPageEntry? matching = getUserReadEntry(book);
  //
  //   int completed = 0;
  //   if (matching != null) {
  //     completed = matching.completedPages ?? 0;
  //   }
  //
  //   return completed;
  // }

  int getUserCompletedPages(BookModel book) {
    return bookProgressMap[book.bookId] ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: getAppBar(),
      body: Stack(
        children: [
          getFutureBuilder(),
          getSearchBar(), // ADD THIS LINE
        ],
      ),
    );
  }

  Widget getSearchBar() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        // color: Colors.white,
        color: Theme.of(context).scaffoldBackgroundColor,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: TextField(
          controller: _searchController,
          onChanged: (value) {
            setState(() {
              _searchQuery = value;
              bookFuture = Future.value(filterBooks());
            });
          },
          decoration: InputDecoration(
            hintText: 'Search books or authors',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _searchController.clear();
                      setState(() {
                        _searchQuery = '';
                        bookFuture = Future.value(filterBooks());
                      });
                    },
                  )
                : null,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
      ),
    );
  }

  FutureBuilder<List<BookModel>> getFutureBuilder() {
    return FutureBuilder<List<BookModel>>(
      future: bookFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          print('❌ Snapshot error: ${snapshot.error}');
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        List<BookModel>? bookArray = snapshot.data;
        // print('📦 Snapshot loaded. Books: ${bookArray?.length}');

        if (bookArray == null || bookArray.isEmpty) {
          print('⚠️ No books found in snapshot!');
          return const Center(child: Text('No books found.'));
        }

        return ListView.builder(
          padding: const EdgeInsets.only(top: 64), // adjust top padding to fit search bar
          itemCount: bookArray.length,
          itemBuilder: (context, index) {
            BookModel book = bookArray[index];
            int completedPages = getUserCompletedPages(book);
            int totalPages = book.totalPages ?? 0;

            double progress = (totalPages > 0) ? (completedPages / totalPages) : 0.0;

            return GestureDetector(
              onTap: () {
                // print('📤 Navigating with bookId: ${book.bookId}');
                if (book.bookId != null && book.bookId!.isNotEmpty) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => BookDetailsScreen(
                        bookId: book.bookId ?? '',
                        completedPages: getUserCompletedPages(book),
                      ),
                    ),
                  );
                }
                ;
              },
              child: Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Left section: Thumbnail + Details
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                book.thumbnail ?? '',
                                width: 80,
                                height: 80,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    Container(width: 80, height: 80, color: Colors.grey[300]),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    book.bookName ?? '',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  if (book.authorName != null && book.authorName!.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 4.0),
                                      child: Text(
                                        'By ${book.authorName!.join(", ")}',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          color: Colors.black54,
                                        ),
                                      ),
                                    ),
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8.0),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        //LinearProgressIndicator
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(8), // same as your Card or thumbnail
                                          child: LinearProgressIndicator(
                                            value: progress,
                                            backgroundColor: Colors.grey[300],
                                            color: const Color(0xFF374151),
                                            minHeight: 6,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '$completedPages / $totalPages pages',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: Colors.black54,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Right section: Icon button
                      IconButton(
                        icon: const Icon(
                          Icons.menu_book,
                          size: 18, // reduced icon size
                          color: Color(0xFF374151),
                        ),
                        onPressed: () {
                          showUpdateReadDialog(book.bookId ?? '', totalPages, completedPages);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  AppBar getAppBar() {
    return AppBar(
      title: const Text(
        'Books',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
      backgroundColor: const Color(0xFF374151),
      actions: [
        IconButton(
          onPressed: () {
            // Dummy wishlist action (can be updated later)
          },
          icon: const Icon(Icons.favorite_border),
        ),
      ],
    );
  }
}
