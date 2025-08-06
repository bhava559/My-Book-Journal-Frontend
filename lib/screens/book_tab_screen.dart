import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:my_book_journal/screens/wishlist_screen.dart';
import '../models/response_model.dart';
import '../services/api_service.dart';
import '../models/book_model.dart';
import 'book_detail_screen.dart';

class BookTabScreen extends StatefulWidget {
  BookTabScreen({
    super.key,
    this.userId,
  });

  String? userId;

  @override
  State<BookTabScreen> createState() => _BookTabScreenState();
}

class _BookTabScreenState extends State<BookTabScreen> {
  TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  List<BookModel> allBooks = [];
  Set<String> wishedBookIds = {}; // To store wished book IDs

  late Future<List<BookModel>> bookFuture;
  Map<String, int> bookProgressMap = {};

  @override
  void initState() {
    super.initState();
    _searchQuery = '';
    bookFuture = loadBooksAndProgress();
  }

  Future<List<BookModel>> loadBooksAndProgress() async {
    // Fetch all books
    List<BookModel> books = await ApiService.getAllBookArray();
    // Fetch wishlist and populate wishedBookIds
    List<BookModel> wishedBooks = await ApiService.getWishlistBook();
    setState(() {
      wishedBookIds = wishedBooks.map((b) => b.bookId!).toSet();
    });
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
            }
          }),
        );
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
                  Text(
                    'Enter pages completed today',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: controller,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: 'Pages read today',
                      border: const OutlineInputBorder(),
                      hintStyle: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (errorText != '')
                    Container(
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        errorText,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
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

                            Navigator.pop(context);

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
                        child: Text(
                          'Submit',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSecondary,
                          ),
                        ),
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
          getSearchBar(),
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
        color: Theme.of(context).colorScheme.surface,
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
            prefixIcon: Icon(
              Icons.search,
              color: Theme.of(context).colorScheme.onSurface,
            ),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: Icon(
                      Icons.clear,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    onPressed: () {
                      _searchController.clear();
                      setState(() {
                        _searchQuery = '';
                        bookFuture = Future.value(filterBooks());
                      });
                    },
                  )
                : null,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(32)),
            hintStyle: TextStyle(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
            ),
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
          return Center(
            child: CircularProgressIndicator(
              color: Theme.of(context).colorScheme.secondary,
            ),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Error: ${snapshot.error}',
              style: TextStyle(
                fontSize: 16,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          );
        }

        List<BookModel>? bookArray = snapshot.data;
        if (bookArray == null || bookArray.isEmpty) {
          return Center(
            child: Text(
              'No books found.',
              style: TextStyle(
                fontSize: 16,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.only(top: 64),
          itemCount: bookArray.length,
          itemBuilder: (context, index) {
            BookModel book = bookArray[index];
            int completedPages = getUserCompletedPages(book);
            int totalPages = book.totalPages ?? 0;

            double progress = (totalPages > 0) ? (completedPages / totalPages) : 0.0;
            bool isWished = wishedBookIds.contains(book.bookId);

            return GestureDetector(
              onTap: () async {
                if (book.bookId != null && book.bookId!.isNotEmpty) {
                  bool? updated = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => BookDetailsScreen(
                        book: book,
                        completedPages: completedPages,
                        userId: widget.userId,
                      ),
                    ),
                  );

                  if (updated == true) {
                    List<BookModel> wishedBooks = await ApiService.getWishlistBook();
                    // print('++++++++++++++++++++++Book ${book.bookName}: isWished = $isWished');
                    setState(() {
                      wishedBookIds = wishedBooks.map((b) => b.bookId!).toSet();
                    });
                  }
                }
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
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                book.thumbnail ?? '',
                                width: 60,
                                height: 90,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => Container(
                                  width: 80,
                                  height: 80,
                                  color: Theme.of(context).colorScheme.surface,
                                ),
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
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: Theme.of(context).colorScheme.onSurface,
                                    ),
                                  ),
                                  if (book.authorName != null && book.authorName!.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 4.0),
                                      child: Text(
                                        'By ${book.authorName!.join(", ")}',
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                                        ),
                                      ),
                                    ),
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8.0),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(8),
                                          child: LinearProgressIndicator(
                                            value: progress,
                                            backgroundColor: Theme.of(context).colorScheme.surface,
                                            color: Theme.of(context).colorScheme.secondary,
                                            minHeight: 6,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '$completedPages of $totalPages pages read',
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: Theme.of(context).colorScheme.onSurface,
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
                      Column(
                        children: [
                          IconButton(
                            icon: Icon(
                              isWished ? Icons.favorite : Icons.favorite_border,
                              color: isWished
                                  ? Theme.of(context).colorScheme.secondary
                                  : Theme.of(context).colorScheme.primary,
                            ),
                            onPressed: () async {
                              User? user = FirebaseAuth.instance.currentUser;
                              if (user == null || book.bookId?.isEmpty != false) return;

                              ResponseModel response = ResponseModel(success: false, message: 'Unknown error');

                              if (isWished) {
                                response = await ApiService.removeFromWishlist(book.bookId!);
                              }

                              if (!isWished) {
                                response = await ApiService.addToWishlist(book.bookId!, user.uid);
                              }

                              if (response.success == false) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      response.message ?? 'Failed to update wishlist',
                                      style: TextStyle(
                                        color: Theme.of(context).colorScheme.onSurface,
                                      ),
                                    ),
                                    backgroundColor: Theme.of(context).colorScheme.surface,
                                  ),
                                );
                              }

                              setState(() {
                                if (isWished) {
                                  wishedBookIds.remove(book.bookId);
                                }

                                if (!isWished) {
                                  wishedBookIds.add(book.bookId!);
                                }
                              });
                            },
                          ),
                          IconButton(
                            icon: Icon(
                              Icons.menu_book,
                              size: 18,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            onPressed: () {
                              showUpdateReadDialog(book.bookId ?? '', totalPages, completedPages);
                            },
                          ),
                        ],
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
      title: Text(
        'Books',
        style: TextStyle(
          color: Theme.of(context).appBarTheme.foregroundColor,
          fontWeight: FontWeight.bold,
        ),
      ),
      backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
      actions: [
        IconButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => WishlistScreen(userId: widget.userId)),
            );
          },
          icon: Icon(
            // Icons.favorite_border,
            const IconData(0xe376, fontFamily: 'MaterialIcons'),
            color: Theme.of(context).appBarTheme.foregroundColor,
          ),
        ),
      ],
    );
  }
}
