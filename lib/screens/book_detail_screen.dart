import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/book_model.dart';
import '../services/api_service.dart';

class BookDetailsScreen extends StatefulWidget {
  BookDetailsScreen({
    super.key,
    required this.bookId,
    required this.completedPages,
  });

  String bookId;
  int completedPages;

  @override
  State<BookDetailsScreen> createState() => _BookDetailsScreenState();
}

class _BookDetailsScreenState extends State<BookDetailsScreen> {
  late Future<BookModel?> bookFuture;

  @override
  void initState() {
    super.initState();
    bookFuture = ApiService.getBookById(widget.bookId);
  }

  Widget buildProgressBar(int completed, int total) {
    double percent = total > 0 ? completed / total : 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LinearProgressIndicator(
          value: percent,
          backgroundColor: Colors.grey[300],
          color: Theme.of(context).primaryColor,
          minHeight: 14,
          borderRadius: BorderRadius.circular(8),
        ),
        const SizedBox(height: 4),
        Text('Completed: $completed / $total pages', style: const TextStyle(fontSize: 14)),
      ],
    );
  }

  Widget buildBarChart(List<FlSpot> spots) {
    return BarChart(
      BarChartData(
        borderData: FlBorderData(show: false),
        titlesData: const FlTitlesData(
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: true, reservedSize: 24),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: true, reservedSize: 32),
          ),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        barGroups: spots.map((spot) {
          return BarChartGroupData(
            x: spot.x.toInt(),
            barRods: [
              BarChartRodData(toY: spot.y, color: Theme.of(context).primaryColor, width: 16),
            ],
          );
        }).toList(),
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
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError || snapshot.data == null) {
          return const Center(child: Text('Failed to load book details'));
        }

        BookModel book = snapshot.data!;
        int total = book.totalPages ?? 0;
        int completed = widget.completedPages;

        // Mock daily data, replace this with real API data if needed
        List<FlSpot> dailySpots = [
          const FlSpot(1, 10),
          const FlSpot(2, 20),
          const FlSpot(3, 25),
          const FlSpot(4, 35),
        ];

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
                          Colors.black.withOpacity(0.6),
                          Colors.transparent,
                          Colors.black.withOpacity(0.6),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 40,
                    left: 16,
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white, size: 28),
                      onPressed: () {
                        Navigator.pop(context);
                      },
                    ),
                  ),
                  Positioned(
                    top: 40,
                    right: 16,
                    child: StatefulBuilder(
                      builder: (context, setHeartState) {
                        bool isWished = false;

                        return IconButton(
                          icon: Icon(
                            isWished ? Icons.favorite : Icons.favorite_border,
                            color: Colors.white,
                            size: 28,
                          ),
                          onPressed: () {
                            setHeartState(() {
                              isWished = !isWished;
                            });
                            // Optionally call ApiService to add/remove from wishlist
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
                          style: const TextStyle(
                            fontSize: 24,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Author: ${book.authorName?.join(", ") ?? "Unknown"}',
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.white70,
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
                      style: const TextStyle(fontSize: 15),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Reading Progress',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    buildProgressBar(completed, total),
                    const SizedBox(height: 24),
                    const Text(
                      'Daily Reading Chart',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 220,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: buildBarChart(dailySpots),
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
