import 'package:flutter/material.dart';
import '../models/book_model.dart';
import '../services/api_service.dart';
import '../widgets/book_form_dialog.dart';

class AdminBookCrudScreen extends StatefulWidget {
  const AdminBookCrudScreen({super.key});

  @override
  State<AdminBookCrudScreen> createState() => _AdminBookCrudScreenState();
}

class _AdminBookCrudScreenState extends State<AdminBookCrudScreen> {
  late Future<List<BookModel>> bookFuture;

  @override
  void initState() {
    super.initState();
    bookFuture = ApiService.getAllBookArray();
  }

  Future<void> refreshBooks() async {
    setState(() {
      bookFuture = ApiService.getAllBookArray();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: getAppBar(),
      body: getFutureBuilder(),
    );
  }

  AppBar getAppBar() {
    return AppBar(
      title: Text(
        'Manage Books',
        style: TextStyle(
          fontSize: 20, // Preserve default AppBar title size
          fontWeight: FontWeight.bold, // Preserve default AppBar title style
          color: Theme.of(context).appBarTheme.foregroundColor, // Use theme foreground color
        ),
      ),
      actions: [
        IconButton(
          icon: Icon(
            Icons.add,
            color: Theme.of(context).appBarTheme.foregroundColor, // Use theme foreground color
          ),
          onPressed: showAddBookDialog,
          tooltip: 'Add Book',
        ),
      ],
    );
  }

  FutureBuilder<List<BookModel>> getFutureBuilder() {
    return FutureBuilder<List<BookModel>>(
      future: bookFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Center(
            child: CircularProgressIndicator(
              color: Theme.of(context).colorScheme.secondary, // Use theme secondary color
            ),
          );
        }

        List<BookModel> books = snapshot.data ?? [];

        if (books.isEmpty) {
          return Center(
            child: Text(
              'No books available.',
              style: TextStyle(
                fontSize: 16, // Preserve original size (default for Text)
                color: Theme.of(context).colorScheme.onSurface, // Use theme onSurface color
              ),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: books.length,
          itemBuilder: (context, index) {
            BookModel book = books[index];
            return Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              margin: const EdgeInsets.symmetric(vertical: 8),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Thumbnail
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
                          color: Theme.of(context).colorScheme.surfaceVariant, // Use theme surface variant
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),

                    // Book details
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            book.bookName ?? '',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: Theme.of(context).colorScheme.onSurface, // Use theme onSurface color
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            (book.authorName != null && book.authorName!.isNotEmpty)
                                ? 'By ${book.authorName!.join(', ')}'
                                : '',
                            style: TextStyle(
                              fontSize: 14,
                              color: Theme.of(context).colorScheme.onSurface, // Use theme onSurface color
                            ),
                          ),
                          Text(
                            '${book.totalPages ?? 0} pages',
                            style: TextStyle(
                              fontSize: 14,
                              color: Theme.of(context).colorScheme.onSurface, // Use theme onSurface color
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Action button
                    IconButton(
                      icon: Icon(
                        Icons.more_vert,
                        color: Theme.of(context).colorScheme.primary, // Use theme primary color
                      ),
                      onPressed: () => showEditDeleteMenu(book),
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

  void showAddBookDialog() {
    showDialog(
      context: context,
      builder: (context) => BookFormDialog(
        onSubmit: (title, author, description, thumbnail, pages) async {
          await ApiService.createBook(title, author, description, thumbnail, pages);
          Navigator.pop(context);
          refreshBooks();
        },
      ),
    );
  }

  void showEditDeleteMenu(BookModel book) {
    showModalBottomSheet(
      context: context,
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: Icon(
              Icons.edit,
              color: Theme.of(context).colorScheme.primary, // Use theme primary color
            ),
            title: Text(
              "Edit",
              style: TextStyle(
                fontSize: 16, // Preserve default ListTile title size
                color: Theme.of(context).colorScheme.onSurface, // Use theme onSurface color
              ),
            ),
            onTap: () {
              Navigator.pop(context);
              showDialog(
                context: context,
                builder: (_) => BookFormDialog(
                  existingBook: book,
                  onSubmit: (title, author, description, thumbnail, pages) async {
                    await ApiService.updateBook(
                      book.bookId ?? '',
                      title,
                      author,
                      description,
                      thumbnail,
                      pages,
                    );
                    Navigator.pop(context);
                    refreshBooks();
                  },
                ),
              );
            },
          ),
          ListTile(
            leading: Icon(
              Icons.delete,
              color: Theme.of(context).colorScheme.error, // Use theme error color
            ),
            title: Text(
              "Delete",
              style: TextStyle(
                fontSize: 16, // Preserve default ListTile title size
                color: Theme.of(context).colorScheme.onSurface, // Use theme onSurface color
              ),
            ),
            onTap: () async {
              Navigator.pop(context);
              await ApiService.deleteBook(book.bookId ?? '');
              refreshBooks();
            },
          ),
        ],
      ),
    );
  }
}
