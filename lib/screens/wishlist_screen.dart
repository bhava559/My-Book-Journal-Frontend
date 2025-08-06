import 'package:flutter/material.dart';
import '../models/book_model.dart';
import '../services/api_service.dart';

class WishlistScreen extends StatefulWidget {
  final String? userId;
  const WishlistScreen({super.key, this.userId});

  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  late Future<List<BookModel>> wishlistFuture;
  Map<String, int> bookProgressMap = {};

  @override
  void initState() {
    super.initState();
    wishlistFuture = loadWishlistAndProgress();
  }

  Future<List<BookModel>> loadWishlistAndProgress() async {
    List<BookModel> books = await ApiService.getWishlistBook();
    List<Future<void>> tasks = [];

    for (var book in books) {
      if (book.bookId != null) {
        tasks.add(
          ApiService.getActivity(widget.userId!, book.bookId!).then((readList) {
            if (readList is List<ReadPageEntry>) {
              int latestPages = readList.isNotEmpty ? readList.last.completedPages ?? 0 : 0;
              bookProgressMap[book.bookId!] = latestPages;
            }
          }).catchError((err) {
            print('❌ Error getting activity for ${book.bookId}: $err');
          }),
        );
      }
    }

    await Future.wait(tasks);
    return books;
  }

  int getUserCompletedPages(BookModel book) {
    return bookProgressMap[book.bookId] ?? 0;
  }

  void removeBook(String bookId) async {
    await ApiService.removeFromWishlist(bookId);
    setState(() {
      bookProgressMap.remove(bookId); // Remove progress for deleted book
      wishlistFuture = loadWishlistAndProgress();
    });
  }

  @override
  Widget build(BuildContext context) {
    ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: getAppBar(context),
      body: getFutureBuilder(theme),
    );
  }

  AppBar getAppBar(BuildContext context) {
    return AppBar(
      title: Text(
        'Wishlist',
        style: TextStyle(
          fontSize: 20, // Preserve default AppBar title size
          fontWeight: FontWeight.bold, // Preserve default AppBar title style
          color: Theme.of(context).appBarTheme.foregroundColor, // Use theme foreground color
        ),
      ),
      backgroundColor: Theme.of(context).appBarTheme.backgroundColor, // Use theme appBar background color
    );
  }

  FutureBuilder<List<BookModel>> getFutureBuilder(ThemeData theme) {
    return FutureBuilder<List<BookModel>>(
      future: wishlistFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: CircularProgressIndicator(
              color: Theme.of(context).colorScheme.secondary, // Use theme secondary color
            ),
          );
        }

        if (!snapshot.hasData) {
          return Center(
            child: Text(
              'No data',
              style: TextStyle(
                fontSize: 16, // Preserve default Text size
                color: Theme.of(context).colorScheme.onSurface, // Use theme onSurface color
              ),
            ),
          );
        }

        List<BookModel> bookList = snapshot.data!;
        if (bookList.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.favorite_border,
                  size: 80,
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5), // Use theme onSurface with opacity
                ),
                const SizedBox(height: 12),
                Text(
                  'Your wishlist is empty',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface, // Use theme onSurface color
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Add books to track your favorites',
                  style: TextStyle(
                    fontSize: 14,
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5), // Use theme onSurface with opacity
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          itemCount: bookList.length,
          itemBuilder: (context, index) {
            BookModel book = bookList[index];
            int completedPages = getUserCompletedPages(book);
            int totalPages = book.totalPages ?? 0;

            double progress = (totalPages > 0) ? (completedPages / totalPages) : 0.0;

            return Card(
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
                                width: 60,
                                height: 90,
                                color: Theme.of(context).colorScheme.surface, // Use theme surfaceVariant color
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  book.bookName ?? 'Untitled',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Theme.of(context).colorScheme.onSurface, // Use theme onSurface color
                                  ),
                                ),
                                if (book.authorName != null && book.authorName!.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4.0),
                                    child: Text(
                                      'By ${book.authorName!.join(", ")}',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface
                                            .withOpacity(0.7), // Use theme onSurface with opacity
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
                                          minHeight: 6,
                                          backgroundColor: Theme.of(context)
                                              .colorScheme
                                              .surfaceContainerHighest, // Use theme surfaceVariant color
                                          color: Theme.of(context).colorScheme.secondary, // Use theme secondary color
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '$completedPages of $totalPages pages read',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: Theme.of(context).colorScheme.onSurface, // Use theme onSurface color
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
                    IconButton(
                      onPressed: () {
                        if (book.bookId != null) {
                          removeBook(book.bookId!);
                        }
                      },
                      icon: Icon(
                        Icons.delete,
                        color: Theme.of(context).colorScheme.error, // Use theme error color
                      ),
                      tooltip: 'Remove from Wishlist',
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
