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
      title: const Text('Manage Books'),
      actions: [
        IconButton(
          icon: const Icon(Icons.add),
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
          return const Center(child: CircularProgressIndicator());
        }

        List<BookModel> books = snapshot.data ?? [];

        if (books.isEmpty) {
          return const Center(child: Text('No books available.'));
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
                        width: 80,
                        height: 80,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            Container(width: 80, height: 80, color: Colors.grey[300]),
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
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            (book.authorName != null && book.authorName!.isNotEmpty)
                                ? 'By ${book.authorName!.join(', ')}'
                                : '',
                            style: const TextStyle(fontSize: 14),
                          ),
                          Text(
                            '${book.totalPages ?? 0} pages',
                            style: const TextStyle(fontSize: 14),
                          ),
                        ],
                      ),
                    ),

                    // Action button
                    IconButton(
                      icon: const Icon(
                        Icons.more_vert,
                        color: Color(0xFF374151),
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
            leading: const Icon(
              Icons.edit,
              color: Color(0xFF374151),
            ),
            title: const Text("Edit"),
            onTap: () {
              Navigator.pop(context);
              showDialog(
                context: context,
                builder: (_) => BookFormDialog(
                  existingBook: book,
                  onSubmit: (title, author, description, thumbnail, pages) async {
                    await ApiService.updateBook(
                      book.bookId ?? '', // ✅ pass the bookId
                      title,
                      author,
                      description,
                      thumbnail,
                      pages,
                    );
                    Navigator.pop(context);
                    refreshBooks(); // ✅ reload list
                  },
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(
              Icons.delete,
              color: Color(0xFF374151),
            ),
            title: const Text("Delete"),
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
