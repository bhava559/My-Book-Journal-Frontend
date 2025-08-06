import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/book_model.dart';
import '../models/response_model.dart';
import '../services/api_service.dart';

class BookDetailsScreen extends StatefulWidget {
  BookDetailsScreen({
    super.key,
    required this.book,
    required this.completedPages,
    this.userId,
  });

  BookModel book;
  int completedPages;
  String? userId;

  @override
  State<BookDetailsScreen> createState() => _BookDetailsScreenState();
}

class _BookDetailsScreenState extends State<BookDetailsScreen> {
  late Future<BookModel?> bookFuture;
  bool isWished = false;
  List<FlSpot> dailySpots = [];

  @override
  void initState() {
    super.initState();
    _checkIfWished();
    bookFuture = ApiService.getBookById(widget.book.bookId ?? '');
    _fetchReadingProgress(); // fetch actual chart data
  }

  void _fetchReadingProgress() async {
    String? bookId = widget.book.bookId;
    if (bookId == null || bookId.isEmpty) return;

    // 1. Get entries (already List<ReadPageEntry> based on your model)
    List<ReadPageEntry> bookRecords = await ApiService.getActivity(bookId, widget.userId!);

    // 2. Debug print
    for (ReadPageEntry session in bookRecords) {
      print('📅 Date: ${session.date}, 📖 Pages: ${session.completedPages}');
    }

    // 3. Sort by date
    bookRecords.sort((a, b) {
      DateTime dateA = DateTime.parse(a.date ?? '');
      DateTime dateB = DateTime.parse(b.date ?? '');
      return dateA.compareTo(dateB);
    });

    // 4. Convert to FlSpot list
    dailySpots = getDailyReadingSpots(bookRecords);

    // 5. Update UI
    setState(() {});
  }

  List<FlSpot> getDailyReadingSpots(List<ReadPageEntry> bookRecords) {
    List<FlSpot> spots = [];

    for (int i = 0; i < bookRecords.length; i++) {
      ReadPageEntry record = bookRecords[i];
      List<dynamic> sessions = record.readingSessions;

      int totalPages = 0;

      for (var session in sessions) {
        num? pages = session['completedPages'];
        if (pages != null) {
          totalPages += pages.toInt();
        }
      }

      spots.add(FlSpot((i + 1).toDouble(), totalPages.toDouble()));
    }

    return spots;
  }

  void _checkIfWished() async {
    List<BookModel> wishedBooks = await ApiService.getWishlistBook();
    setState(() {
      isWished = wishedBooks.any((book) => book.bookId == widget.book.bookId);
    });
  }

  Widget buildProgressBar(int completed, int total) {
    double percent = total > 0 ? completed / total : 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LinearProgressIndicator(
          value: percent,
          backgroundColor: Theme.of(context).colorScheme.surface, // Use theme surface variant
          color: Theme.of(context).colorScheme.secondary, // Use theme secondary color
          minHeight: 14,
          borderRadius: BorderRadius.circular(8),
        ),
        const SizedBox(height: 4),
        Text(
          'Completed: $completed / $total pages',
          style: TextStyle(
            fontSize: 14,
            color: Theme.of(context).colorScheme.onSurface, // Use theme onSurface color
          ),
        ),
      ],
    );
  }

  Widget buildLineChart(List<FlSpot> spots) {
    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: true,
          drawHorizontalLine: true,
          horizontalInterval: 10, // Adjusted for page counts (10, 20, 30, 40)
          verticalInterval: 1, // One per day
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.2), // Subtle grid lines
              strokeWidth: 1,
            );
          },
          getDrawingVerticalLine: (value) {
            return FlLine(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.2), // Subtle grid lines
              strokeWidth: 1,
            );
          },
        ),
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              interval: 1,
              getTitlesWidget: (value, meta) => Text(
                value.toInt().toString(),
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface, // Use theme onSurface color
                  fontSize: 12, // Preserve default chart title size
                ),
              ),
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 32,
              interval: 10, // Adjusted for page counts
              getTitlesWidget: (value, meta) => Text(
                value.toInt().toString(),
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface, // Use theme onSurface color
                  fontSize: 12, // Preserve default chart title size
                ),
              ),
            ),
          ),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(
          show: true,
          border: Border.all(
            color: Theme.of(context).colorScheme.onSurface, // Use theme onSurface color
            width: 1,
          ),
        ),
        minX: 0,
        maxX: 5, // Adjusted for 4 days + padding
        minY: 0,
        maxY: 40, // Adjusted for max pages (35) + padding
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true, // Smooth line
            gradient: LinearGradient(
              colors: [
                Theme.of(context).colorScheme.secondary, // 0xFF2DD4BF
                Theme.of(context).colorScheme.secondary.withOpacity(0.7),
              ],
            ),
            barWidth: 5,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: false), // Hide dots
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [
                  Theme.of(context).colorScheme.secondary.withOpacity(0.3),
                  Theme.of(context).colorScheme.secondary.withOpacity(0.1),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: getFutureBuilder(),
    );
  }

  FutureBuilder<BookModel?> getFutureBuilder() {
    return FutureBuilder<BookModel?>(
      future: bookFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: CircularProgressIndicator(
              color: Theme.of(context).colorScheme.secondary, // Use theme secondary color
            ),
          );
        }

        if (snapshot.hasError || snapshot.data == null) {
          return Center(
            child: Text(
              'Failed to load book details',
              style: TextStyle(
                fontSize: 16, // Preserve original size (default for Text)
                color: Theme.of(context).colorScheme.onSurface, // Use theme onSurface color
              ),
            ),
          );
        }

        BookModel book = snapshot.data!;
        int total = book.totalPages ?? 0;
        int completed = widget.completedPages;

        // Sample chart data
        // Use actual reading data
        List<FlSpot> chartSpots = dailySpots.isNotEmpty ? dailySpots : [const FlSpot(0, 0)];
        // print('=============== $chartSpots');

        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                alignment: Alignment.bottomLeft,
                children: [
                  if ((book.thumbnail ?? '').isNotEmpty)
                    Container(
                      height: 300,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        image: DecorationImage(
                          image: NetworkImage(book.thumbnail!),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  Container(
                    width: double.infinity,
                    height: 300,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Theme.of(context).colorScheme.onSurface.withOpacity(0.6), // Use theme onSurface color
                          Colors.transparent,
                          Theme.of(context).colorScheme.onSurface.withOpacity(0.6), // Use theme onSurface color
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 40,
                    left: 16,
                    child: IconButton(
                      icon: Icon(
                        Icons.arrow_back,
                        color: Theme.of(context).colorScheme.onPrimary, // Use theme onPrimary color
                        size: 28,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  Positioned(
                    top: 40,
                    right: 16,
                    child: StatefulBuilder(
                      builder: (context, setHeartState) {
                        return IconButton(
                          icon: Icon(
                            isWished ? Icons.favorite : Icons.favorite_border,
                            color: isWished
                                ? Theme.of(context).colorScheme.secondary // Use theme secondary color
                                : Theme.of(context).colorScheme.onPrimary, // Use theme onPrimary color
                          ),
                          onPressed: () async {
                            final user = FirebaseAuth.instance.currentUser;
                            if (user == null || widget.book.bookId?.isEmpty != false) return;

                            ResponseModel response = ResponseModel(success: false, message: 'Unknown error');

                            if (isWished) {
                              response = await ApiService.removeFromWishlist(widget.book.bookId!);
                            } else {
                              response = await ApiService.addToWishlist(widget.book.bookId!, user.uid);
                            }

                            if (response.success == false) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    response.message ?? 'Failed to update wishlist',
                                    style: TextStyle(
                                      color: Theme.of(context).colorScheme.onSurface, // Use theme onSurface color
                                    ),
                                  ),
                                  backgroundColor: Theme.of(context).colorScheme.surface, // Use theme surface color
                                ),
                              );
                            }

                            setHeartState(() {
                              isWished = !isWished;
                            });
                          },
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          book.bookName ?? 'Untitled',
                          style: TextStyle(
                            fontSize: 24,
                            color: Theme.of(context).colorScheme.onPrimary, // Use theme onPrimary color
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Author: ${book.authorName?.join(", ") ?? "Unknown"}',
                          style: TextStyle(
                            fontSize: 16,
                            color: Theme.of(context).colorScheme.onPrimary.withOpacity(0.7), // Match original opacity
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),
                    Text(
                      book.description ?? 'No description available',
                      style: TextStyle(
                        fontSize: 15,
                        color: Theme.of(context).colorScheme.onSurface, // Use theme onSurface color
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Reading Progress',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface, // Use theme onSurface color
                      ),
                    ),
                    const SizedBox(height: 12),
                    buildProgressBar(completed, total),
                    const SizedBox(height: 24),
                    Text(
                      'Daily Reading Chart',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface, // Use theme onSurface color
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 220,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: buildLineChart(chartSpots),
                      ),
                    ),
                  ],
                ),
              )
            ],
          ),
        );
      },
    );
  }
}
