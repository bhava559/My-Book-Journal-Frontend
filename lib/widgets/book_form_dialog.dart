import 'package:flutter/material.dart';
import '../models/book_model.dart';

class BookFormDialog extends StatefulWidget {
  void Function(String title, List<String> author, String description, String thumbnail, int pages) onSubmit;
  BookModel? existingBook;

  BookFormDialog({super.key, required this.onSubmit, this.existingBook});

  @override
  State<BookFormDialog> createState() => _BookFormDialogState();
}

class _BookFormDialogState extends State<BookFormDialog> {
  GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late TextEditingController titleController;
  late TextEditingController authorController;
  late TextEditingController descriptionController;
  late TextEditingController thumbnailController;
  late TextEditingController pagesController;

  @override
  void initState() {
    super.initState();
    titleController = TextEditingController(text: widget.existingBook?.bookName ?? '');
    authorController = TextEditingController(
      text: widget.existingBook?.authorName?.join(', ') ?? '',
    );
    descriptionController = TextEditingController(text: widget.existingBook?.description ?? '');
    thumbnailController = TextEditingController(text: widget.existingBook?.thumbnail ?? '');
    pagesController = TextEditingController(text: widget.existingBook?.totalPages?.toString() ?? '');
  }

  @override
  void dispose() {
    titleController.dispose();
    authorController.dispose();
    descriptionController.dispose();
    thumbnailController.dispose();
    pagesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.existingBook == null ? 'Add Book' : 'Edit Book',
        style: TextStyle(
          fontSize: 20, // Preserve default AlertDialog title size
          fontWeight: FontWeight.w500, // Preserve default AlertDialog title style
          color: Theme.of(context).colorScheme.onSurface, // Use theme onSurface color
        ),
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: titleController,
                decoration: InputDecoration(
                  labelText: 'Title',
                  labelStyle: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6), // Use theme onSurface with opacity
                  ),
                  errorStyle: TextStyle(
                    color: Theme.of(context).colorScheme.error, // Use theme error color
                  ),
                ),
                validator: (v) => v == null || v.isEmpty ? 'Enter title' : null,
              ),
              TextFormField(
                controller: authorController,
                decoration: InputDecoration(
                  labelText: 'Author (comma-separated)',
                  labelStyle: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6), // Use theme onSurface with opacity
                  ),
                  errorStyle: TextStyle(
                    color: Theme.of(context).colorScheme.error, // Use theme error color
                  ),
                ),
              ),
              TextFormField(
                controller: descriptionController,
                decoration: InputDecoration(
                  labelText: 'Description',
                  labelStyle: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6), // Use theme onSurface with opacity
                  ),
                  errorStyle: TextStyle(
                    color: Theme.of(context).colorScheme.error, // Use theme error color
                  ),
                ),
              ),
              TextFormField(
                controller: thumbnailController,
                decoration: InputDecoration(
                  labelText: 'Thumbnail URL',
                  labelStyle: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6), // Use theme onSurface with opacity
                  ),
                  errorStyle: TextStyle(
                    color: Theme.of(context).colorScheme.error, // Use theme error color
                  ),
                ),
              ),
              TextFormField(
                controller: pagesController,
                decoration: InputDecoration(
                  labelText: 'Total Pages',
                  labelStyle: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6), // Use theme onSurface with opacity
                  ),
                  errorStyle: TextStyle(
                    color: Theme.of(context).colorScheme.error, // Use theme error color
                  ),
                ),
                keyboardType: TextInputType.number,
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Enter page count';
                  if (int.tryParse(v) == null) return 'Enter a valid number';
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            'Cancel',
            style: TextStyle(
              color: Theme.of(context).colorScheme.primary, // Use theme primary color
            ),
          ),
        ),
        ElevatedButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              widget.onSubmit(
                titleController.text,
                authorController.text.split(',').map((e) => e.trim()).toList(),
                descriptionController.text,
                thumbnailController.text,
                int.parse(pagesController.text),
              );
            }
          },
          child: Text(
            'Submit',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSecondary, // Use theme onSecondary color
            ),
          ),
        ),
      ],
    );
  }
}
