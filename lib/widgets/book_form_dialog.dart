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
      title: Text(widget.existingBook == null ? 'Add Book' : 'Edit Book'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: titleController,
                decoration: const InputDecoration(labelText: 'Title'),
                validator: (v) => v == null || v.isEmpty ? 'Enter title' : null,
              ),
              TextFormField(
                controller: authorController,
                decoration: const InputDecoration(labelText: 'Author (comma-separated)'),
              ),
              TextFormField(
                controller: descriptionController,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
              TextFormField(
                controller: thumbnailController,
                decoration: const InputDecoration(labelText: 'Thumbnail URL'),
              ),
              TextFormField(
                controller: pagesController,
                decoration: const InputDecoration(labelText: 'Total Pages'),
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
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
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
          child: const Text('Submit'),
        ),
      ],
    );
  }
}
